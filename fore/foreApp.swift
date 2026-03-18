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
    @State private var viewModel = RemindersViewModel()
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
