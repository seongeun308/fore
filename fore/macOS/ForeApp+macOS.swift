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
            // 헤더에서 고른 목록의 남은 할 일 수 — 목록을 바꾸면 아이콘 옆 개수도 함께 바뀐다
            MenuBarLabel(count: viewModel.remainingCount, listTitle: viewModel.selectionTitle)
        }
        .menuBarExtraStyle(.window)
    }
}
#endif
