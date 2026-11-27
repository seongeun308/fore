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
    }
}
#endif
