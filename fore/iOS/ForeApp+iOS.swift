//
//  ForeApp+iOS.swift
//  fore
//

#if !os(macOS)
import SwiftUI

extension foreApp {
    /// iOS 앱 씬 — 잠금화면 실시간 현황 설정
    var iOSScene: some Scene {
        WindowGroup {
            ContentView()
                .environment(viewModel)
        }
        #if os(iOS)
        // 앱이 잠든 동안 미리알림 앱에서 바뀐 내용을 가끔 반영한다 (실행 시점은 iOS가 정한다)
        .backgroundTask(.appRefresh(AppLifecycleObserver.refreshTaskIdentifier)) {
            await MainActor.run { AppLifecycleObserver.scheduleAppRefresh() }
            await TodayActivityController.shared.refresh()
            await MainActor.run { WidgetRefresher.shared.reload() }
        }
        #endif
    }
}
#endif
