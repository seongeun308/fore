//
//  ContentView.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

#if !os(macOS)
import SwiftUI

/// iOS 루트 화면 — 잠금화면 실시간 현황 설정만 둔다.
/// 미리알림을 보고 고치는 일은 잠금화면과 기본 미리알림 앱에서 한다
struct ContentView: View {
    @Environment(RemindersViewModel.self) private var viewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("포어")
        }
        .task {
            await viewModel.initialize()
            #if os(iOS)
            TodayActivityController.shared.startObserving()
            WidgetRefresher.shared.startObserving()
            await TodayActivityController.shared.refresh()
            #endif
        }
        // Live Activity를 누르면 시스템이 주소를 포어에 먼저 넘긴다. 받은 미리알림 앱 주소를 그대로 열어 준다
        .onOpenURL { url in
            guard url.scheme == "x-apple-reminderkit" else { return }
            openURL(url)
        }
        .onChange(of: scenePhase) { _, phase in
            // Live Activity는 앱이 앞에 있을 때만 새로 시작할 수 있어, 앱을 열 때마다 확인한다
            guard phase == .active else { return }
            Task {
                await viewModel.initialize()
                #if os(iOS)
                await TodayActivityController.shared.refresh()
                #endif
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.authorizationStatus {
        case .notDetermined:
            ProgressView()
        case .denied:
            ContentUnavailableView {
                Label("미리알림 접근 권한이 필요해요", systemImage: "lock.circle")
            } description: {
                Text("설정에서 포어의 미리알림 접근을 '전체 접근'으로 바꿔 주세요.")
            } actions: {
                Button("설정 열기") { openSettings() }
            }
        case .authorized:
            settingsList
        }
    }

    private var settingsList: some View {
        List {
            #if os(iOS)
            LiveActivitySettingSection(openSettings: openSettings)
            #endif

            if let error = viewModel.error {
                Section {
                    Label(error.localizedDescription, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .onTapGesture { viewModel.dismissError() }
                }
            }
        }
    }

    private func openSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
        #endif
    }
}

#Preview {
    ContentView()
        .environment(RemindersViewModel())
}
#endif
