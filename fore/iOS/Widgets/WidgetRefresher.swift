//
//  WidgetRefresher.swift
//  fore
//
//  미리알림이 바뀌면 홈 화면 위젯을 다시 그리게 한다.
//  Live Activity 설정(표시 켜기/끄기, 목록 선택)과는 상관없이 미리알림 변경에만 반응한다
//

#if os(iOS)
import EventKit
import Foundation
import WidgetKit

final class WidgetRefresher {
    static let shared = WidgetRefresher()

    private var observationTask: Task<Void, Never>?
    private var pendingReloadTask: Task<Void, Never>?

    /// 연속된 변경 알림을 하나로 묶는 대기 시간
    private static let reloadDebounce: Duration = .milliseconds(150)

    private init() {}

    /// 미리알림 변경을 지켜보며 위젯을 다시 그린다. 여러 번 불러도 한 번만 시작한다
    func startObserving() {
        guard observationTask == nil else { return }
        observationTask = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .EKEventStoreChanged) {
                self?.scheduleReload()
            }
        }
    }

    /// 위젯을 바로 다시 그린다 — 위젯은 각자 고른 목록으로 다시 읽는다
    func reload() {
        WidgetCenter.shared.reloadTimelines(ofKind: ForeWidgetKind.reminderList)
    }

    private func scheduleReload() {
        pendingReloadTask?.cancel()
        pendingReloadTask = Task {
            do {
                try await Task.sleep(for: Self.reloadDebounce)
            } catch {
                return // 새 알림이 와서 취소됨
            }
            reload()
        }
    }
}
#endif
