//
//  TodayActivityController.swift
//  fore
//
//  미리알림 현황 Live Activity의 시작·갱신·종료를 맡는다. 표시할 목록은 앱에서 고른다 (기본: 오늘).
//  화면(뷰모델)과 독립적으로 EventKit에서 직접 읽어, 앱이 백그라운드에서
//  인텐트로 깨어났을 때도 같은 방식으로 갱신할 수 있게 한다
//

#if os(iOS)
import ActivityKit
import CoreGraphics
import EventKit
import Foundation
import Observation
import os
import UIKit

@Observable
final class TodayActivityController {
    static let shared = TodayActivityController()

    /// 사용자가 잠금화면 표시를 켰는지 (기본: 켬)
    var isEnabled: Bool = TodayActivityController.loadIsEnabled() {
        didSet {
            guard isEnabled != oldValue else { return }
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            Task { await refresh() }
        }
    }

    /// 잠금화면에 띄울 목록 (기본: 오늘). 다음 실행 때도 유지되도록 저장한다
    var selection: ListSelection = TodayActivityController.loadSelection() {
        didSet {
            guard selection != oldValue else { return }
            UserDefaults.standard.set(selection.storageValue, forKey: Self.selectionKey)
            Task { await refresh() }
        }
    }

    /// 시스템 설정에서 Live Activity를 허용했는지
    private(set) var areActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled

    private let service = EventKitService()
    private let logger = Logger(subsystem: "com.kim.fore", category: "LiveActivity")
    private var observationTasks: [Task<Void, Never>] = []
    private var pendingRefreshTask: Task<Void, Never>?

    private static let enabledKey = "liveActivityEnabled"
    private static let selectionKey = "liveActivitySelection"
    private static let refreshDebounce: Duration = .milliseconds(150)

    private init() {}

    private static func loadIsEnabled() -> Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    private static func loadSelection() -> ListSelection {
        UserDefaults.standard.string(forKey: selectionKey)
            .flatMap(ListSelection.init(storageValue:)) ?? .default
    }

    // MARK: - 관찰

    /// 미리알림 변경·날짜 변경·Live Activity 허용 변경을 지켜보며 현황을 갱신한다. 여러 번 불러도 한 번만 시작한다
    func startObserving() {
        guard observationTasks.isEmpty else { return }
        observationTasks = [
            Task { [weak self] in
                guard let changes = self?.service.changesStream() else { return }
                for await _ in changes {
                    self?.scheduleRefresh()
                }
            },
            Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    self?.scheduleRefresh()
                }
            },
            // 사용자 스마트 목록을 고치면 그 목록을 보여주는 현황·위젯을 다시 그린다
            Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: CustomSmartListStore.didChangeNotification) {
                    self?.scheduleRefresh()
                    WidgetRefresher.shared.reload()
                }
            },
            Task { [weak self] in
                for await allowed in ActivityAuthorizationInfo().activityEnablementUpdates {
                    self?.areActivitiesAllowed = allowed
                    self?.scheduleRefresh()
                }
            },
        ]
    }

    /// 짧은 시간에 몰린 변경 알림은 마지막 한 번만 반영한다
    private func scheduleRefresh() {
        pendingRefreshTask?.cancel()
        pendingRefreshTask = Task {
            do {
                try await Task.sleep(for: Self.refreshDebounce)
            } catch {
                return // 새 알림이 와서 취소됨
            }
            await refresh()
        }
    }

    // MARK: - 완료 처리 (Live Activity·위젯 버튼)
    //
    // 체크 표시는 바로 바뀌고, 잠시(CompletionHoldStore.duration) 뒤 완료 항목은 아래로·해제한 항목은 원래 자리로 옮겨진다.
    // 바로 옮기면 누른 자리에 다른 항목이 올라와 체크가 안 된 것처럼 보이고, 연달아 체크하기도 어렵다.
    // 붙잡아 둔 항목은 App Group 저장소에 적어 두어 홈 화면 위젯도 같은 자리를 지킨다

    func setCompletion(ofReminderWithID id: String, to isCompleted: Bool, waitsForReorder: Bool) async throws {
        CompletionHoldStore.hold(id: id, previousState: !isCompleted)

        // 1. 저장을 기다리지 않고 화면부터 바꾼다 (같은 자리에서 체크 표시만)
        await showCompletion(ofReminderWithID: id, as: isCompleted)

        // 2. 저장 — 실패하면 붙잡아 둔 자리를 풀고 실제 상태로 되돌린다
        do {
            try await service.setCompletion(ofReminderWithID: id, to: isCompleted)
        } catch {
            CompletionHoldStore.release(id: id)
            await refresh()
            WidgetRefresher.shared.reload()
            throw error
        }

        // 3. 기다리는 시간은 저장이 끝난 지금부터 잰다 (앱이 깨어나는 데 걸린 시간을 빼지 않도록)
        let until = CompletionHoldStore.restartTimer()
        // 홈 화면 위젯도 다시 그리게 한다 (위젯은 붙잡기가 풀리는 때 스스로 자리를 옮긴다)
        WidgetRefresher.shared.reload()

        if waitsForReorder {
            // 실시간 현황에서 눌렀을 때 — 인텐트가 실행 중이어야 잠금화면이 갱신을 바로 그리므로, 자리를 옮길 때까지 기다린다
            holdReleaseTask?.cancel()
            await releaseHold(at: until)
        } else {
            // 위젯에서 눌렀을 때 — 위젯은 인텐트가 끝나야 다시 그려지므로 바로 끝내고, 현황은 뒤에서 옮긴다
            scheduleHoldRelease(at: until)
        }
    }

    /// 붙잡기가 풀리는 때까지 기다렸다가 자리를 옮긴다.
    /// 그 사이 다른 항목을 체크해 붙잡기가 늘어났으면, 그 체크가 끝날 때 한꺼번에 옮긴다
    private func releaseHold(at until: Date) async {
        try? await Task.sleep(for: .seconds(max(until.timeIntervalSinceNow, 0) + 0.05))
        guard !Task.isCancelled, CompletionHoldStore.current() == nil else { return }
        await refresh()
    }

    private var holdReleaseTask: Task<Void, Never>?

    /// 위젯 확장이 체크를 저장한 뒤 — 실시간 현황을 지금 상태(붙잡은 자리 그대로)로 맞추고, 붙잡기가 풀리면 옮긴다
    func syncAfterWidgetToggle() async {
        await refresh()
        if let until = CompletionHoldStore.current()?.until {
            scheduleHoldRelease(at: until)
        }
    }

    /// 붙잡기가 풀리면 실시간 현황의 자리를 옮긴다. 인텐트가 끝난 뒤에도 앱이 그때까지 깨어 있도록 백그라운드 시간을 얻는다
    private func scheduleHoldRelease(at until: Date) {
        holdReleaseTask?.cancel()
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "포어 자리 옮기기", expirationHandler: nil)
        holdReleaseTask = Task {
            defer { UIApplication.shared.endBackgroundTask(backgroundTask) }
            await releaseHold(at: until)
        }
    }

    /// 떠 있는 현황에서 그 항목의 체크 표시와 진행 개수만 바꾼다 — 다시 읽지 않아 바로 반영된다
    private func showCompletion(ofReminderWithID id: String, as isCompleted: Bool) async {
        guard let activity = Activity<TodayActivityAttributes>.activities.first else { return }
        var state = activity.content.state
        guard let index = state.items.firstIndex(where: { $0.id == id }),
              state.items[index].isCompleted != isCompleted else { return }
        state.items[index].isCompleted = isCompleted
        state.completedCount += isCompleted ? 1 : -1
        await activity.update(ActivityContent(state: state, staleDate: activity.content.staleDate))
    }

    // MARK: - 갱신

    /// 고른 목록을 다시 읽어 Live Activity를 시작·갱신·종료한다
    func refresh() async {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else { return }

        let state: TodayActivityAttributes.ContentState
        do {
            state = try await makeState()
        } catch {
            logger.error("미리알림을 불러오지 못했습니다: \(error.localizedDescription)")
            return
        }

        // 할 일이 없어도 내리지 않고 '할 일이 없어요'로 띄워 둔다 — 사라지면 고장 난 것처럼 보이고,
        // 잠든 앱은 새로 띄울 수 없어 나중에 할 일이 생겨도 다시 나타나지 못한다
        guard isEnabled, areActivitiesAllowed else {
            await endAll()
            return
        }

        let content = ActivityContent(state: state, staleDate: Self.tomorrowStart())
        let activities = Activity<TodayActivityAttributes>.activities

        if let current = activities.first {
            // 여러 개가 떠 있으면 하나만 남긴다
            for extra in activities.dropFirst() {
                await extra.end(nil, dismissalPolicy: .immediate)
            }
            // 같은 내용이면 갱신하지 않는다 — Live Activity 갱신 횟수에는 제한이 있다
            guard current.content.state != state || current.content.staleDate != content.staleDate else { return }
            await current.update(content)
        } else {
            do {
                _ = try Activity.request(attributes: TodayActivityAttributes(), content: content)
            } catch {
                // 백그라운드에서는 새로 시작할 수 없다. 다음에 앱을 열 때 다시 시도한다
                logger.notice("Live Activity를 시작하지 못했습니다: \(error.localizedDescription)")
            }
        }
    }

    private func endAll() async {
        for activity in Activity<TodayActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    // MARK: - 상태 만들기

    private func makeState() async throws -> TodayActivityAttributes.ContentState {
        let result = try await ReminderSnapshotBuilder.load(
            selection: selection,
            heldCompletion: CompletionHoldStore.current()?.items ?? [:],
            using: service
        )
        // 고른 목록이 삭제됐으면 저장된 선택도 기본값(오늘)으로 돌린다
        if result.resolvedSelection != selection {
            selection = result.resolvedSelection
        }
        var state = result.state
        state.isDarkAppearance = isDarkAppearance()
        return state
    }

    /// 앱 화면이 알려준 라이트·다크 모드 — 화면이 떠 있으면 SwiftUI가 아는 값이 가장 정확하다
    private var reportedDarkAppearance: Bool?

    /// 앱 화면에서 라이트·다크 모드가 정해지거나 바뀌었을 때 부른다. 바뀌었으면 현황을 바로 다시 그린다
    func updateAppearance(isDark: Bool) async {
        guard reportedDarkAppearance != isDark else { return }
        reportedDarkAppearance = isDark
        await refresh()
    }

    /// 지금 기기가 다크 모드인지 — 화면이 알려준 값을 먼저 쓰고, 화면 없이 깨어났으면 기기 특성을 본다
    private func isDarkAppearance() -> Bool {
        if let reportedDarkAppearance { return reportedDarkAppearance }
        let scene = UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first
        let traits = scene?.screen.traitCollection ?? UITraitCollection.current
        return traits.userInterfaceStyle == .dark
    }

    private static func tomorrowStart() -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))!
    }
}
#endif
