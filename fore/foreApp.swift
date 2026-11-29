//
//  foreApp.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import SwiftUI

@main
struct foreApp: App {
    @State var viewModel: RemindersViewModel

    init() {
        let viewModel = RemindersViewModel()
        _viewModel = State(initialValue: viewModel)
        #if os(macOS)
        // 메뉴바 아이콘에 개수를 바로 보여주기 위해 팝오버를 열기 전에 미리 불러온다
        Task { await viewModel.initialize() }
        // 메뉴바 아이콘 우클릭 시 '포어 종료' 메뉴
        MenuBarContextMenu.shared.install()
        #endif
    }

    var body: some Scene {
        #if os(macOS)
        macOSScene
        #else
        iOSScene
        #endif
    }
}
