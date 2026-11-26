//
//  ForeApp+macOS.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

#if os(macOS)
import SwiftUI

extension foreApp {
    /// macOS MenuBarExtra 씬 — Dock 아이콘 없이 메뉴바에만 표시
    var macOSScene: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environment(viewModel)
        } label: {
            MenuBarLabel(count: viewModel.dueTodayRemainingCount)
        }
        .menuBarExtraStyle(.window)
    }
}
#endif
