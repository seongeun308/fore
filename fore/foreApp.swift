//
//  foreApp.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import SwiftUI

@main
struct foreApp: App {
    #if os(macOS)
    @State var viewModel: RemindersViewModel

    init() {
        let viewModel = RemindersViewModel()
        _viewModel = State(initialValue: viewModel)
        // 메뉴바 아이콘에 개수를 바로 보여주기 위해 팝오버를 열기 전에 미리 불러온다
        Task { await viewModel.initialize() }
    }
    #endif

    var body: some Scene {
        #if os(macOS)
        macOSScene
        #else
        WindowGroup {
            ContentView()
        }
        #endif
    }
}
