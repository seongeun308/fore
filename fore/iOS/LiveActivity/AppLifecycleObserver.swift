//
//  AppLifecycleObserver.swift
//  fore
//
//  앱이 백그라운드로 가거나 종료될 때 실시간 현황·위젯을 정리한다.
//  - 백그라운드: 조금 더 깨어 있으면서 미리알림 변경을 반영하고, 다음 백그라운드 새로고침을 예약한다
//  - 종료: 앱이 꺼지면 현황을 더 갱신할 수 없으므로 잠금화면에서 내린다
//

#if os(iOS)
import ActivityKit
import BackgroundTasks
import os
import UIKit

final class AppLifecycleObserver {
    static let shared = AppLifecycleObserver()

    /// 백그라운드 새로고침 작업 이름 — Info.plist의 BGTaskSchedulerPermittedIdentifiers와 같아야 한다
    static let refreshTaskIdentifier = "com.kim.fore.refresh"
    /// 백그라운드 새로고침을 요청하는 간격 (실제 실행 시점은 iOS가 정한다)
    private static let refreshInterval: TimeInterval = 15 * 60

    private let logger = Logger(subsystem: "com.kim.fore", category: "Lifecycle")
    private var observers: [NSObjectProtocol] = []
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid

    private init() {}

    /// 여러 번 불러도 한 번만 등록한다
    func start() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { AppLifecycleObserver.shared.didEnterBackground() }
            },
            center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { AppLifecycleObserver.shared.willEnterForeground() }
            },
            // 종료 알림은 돌아온 뒤 곧 프로세스가 끝나므로 이 안에서 끝까지 처리한다
            center.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { AppLifecycleObserver.shared.willTerminate() }
            },
        ]
    }

    // MARK: - 백그라운드

    private func didEnterBackground() {
        // iOS가 허락하는 동안(보통 30초 안팎) 깨어 있어, 그 사이 미리알림 앱에서 바꾼 내용도 바로 반영한다.
        // 이때 앱을 쓸어 올려 종료하면 종료 알림을 받아 현황을 내릴 수 있다
        if backgroundTaskID == .invalid {
            backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "포어 현황 유지") {
                AppLifecycleObserver.shared.endBackgroundTask()
            }
        }
        Self.scheduleAppRefresh()
    }

    private func willEnterForeground() {
        endBackgroundTask()
        WidgetRefresher.shared.reload()
    }

    private func endBackgroundTask() {
        guard backgroundTaskID != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTaskID)
        backgroundTaskID = .invalid
    }

    /// 다음 백그라운드 새로고침을 예약한다 — 앱이 잠든 동안 미리알림 앱에서 바뀐 내용을 가끔이라도 반영한다
    static func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: refreshInterval)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // 시뮬레이터나 백그라운드 앱 새로고침이 꺼진 기기에서는 예약할 수 없다
            Logger(subsystem: "com.kim.fore", category: "Lifecycle")
                .notice("백그라운드 새로고침을 예약하지 못했습니다: \(error.localizedDescription)")
        }
    }

    // MARK: - 종료

    private func willTerminate() {
        // 현황 내리기는 비동기라, 프로세스가 끝나기 전에 마치도록 최대 2초 기다린다.
        // 메인 스레드를 막고 기다리므로 실제 작업은 메인이 아닌 곳에서 한다
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            for activity in Activity<TodayActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            done.signal()
        }
        if done.wait(timeout: .now() + 2) == .timedOut {
            logger.notice("종료 전에 실시간 현황을 내리지 못했습니다")
        }
    }
}
#endif
