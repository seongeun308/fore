//
//  TodayActivityController.swift
//  fore
//
//  미리알림 현황 Live Activity의 시작·갱신·종료와 홈 화면 위젯 갱신 요청을 맡는다. 표시할 목록은 앱에서 고른다 (기본: 오늘).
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
import WidgetKit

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
    private static let refreshDebounce: Duration = .milliseconds(300)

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

    // MARK: - 완료 처리 (Live Activity 버튼)

    func setCompletion(ofReminderWithID id: String, to isCompleted: Bool) async throws {
        try await service.setCompletion(ofReminderWithID: id, to: isCompleted)
        // 앱이 백그라운드에서 깨어난 경우 변경 알림을 기다리지 않고 바로 반영한다
        await refresh()
    }

    // MARK: - 갱신

    /// 고른 목록을 다시 읽어 Live Activity를 시작·갱신·종료한다
    func refresh() async {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else { return }
        // 홈 화면 위젯도 같은 미리알림을 보여주므로 함께 다시 그리게 한다 (위젯은 각자 고른 목록으로 다시 읽는다)
        WidgetCenter.shared.reloadTimelines(ofKind: ForeWidgetKind.reminderList)

        let state: TodayActivityAttributes.ContentState
        do {
            state = try await makeState()
        } catch {
            logger.error("미리알림을 불러오지 못했습니다: \(error.localizedDescription)")
            return
        }

        guard isEnabled, areActivitiesAllowed, state.totalCount > 0 else {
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
        let result = try await ReminderSnapshotBuilder.load(selection: selection, using: service)
        // 고른 목록이 삭제됐으면 저장된 선택도 기본값(오늘)으로 돌린다
        if result.resolvedSelection != selection {
            selection = result.resolvedSelection
        }
        return result.state
    }

    private static func tomorrowStart() -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))!
    }
}
#endif
