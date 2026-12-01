//
//  LiveActivitySettingSection.swift
//  fore
//

#if os(iOS)
import SwiftUI

/// 잠금화면 실시간 현황(Live Activity) 켜기/끄기와 표시할 목록 고르기
struct LiveActivitySettingSection: View {
    let openSettings: () -> Void

    @Environment(RemindersViewModel.self) private var viewModel
    @State private var controller = TodayActivityController.shared

    var body: some View {
        Section {
            Toggle(isOn: $controller.isEnabled) {
                Label("잠금화면에 표시", systemImage: "rectangle.inset.topleft.filled")
            }
            .disabled(!controller.areActivitiesAllowed)

            if controller.isEnabled && controller.areActivitiesAllowed {
                listPicker
            }
        } footer: {
            if controller.areActivitiesAllowed {
                VStack(alignment: .leading, spacing: 6) {
                    Text("고른 목록의 할 일과 진행 상황을 잠금화면에 띄우고, 다이내믹 아일랜드에는 진행 개수를 보여줘요. 체크 원을 누르면 바로 완료돼요.")
                    // iOS는 포어가 닫혀 있을 때 바뀐 라이트·다크 모드를 알려주지 않는다 (잠금화면은 늘 어두운 모드로 그린다)
                    Text("포어를 열지 않은 채 라이트·다크 모드를 바꾸면, iOS 제한으로 포어를 한 번 열어야 잠금화면 색이 맞춰져요.")
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("설정에서 포어의 '실시간 현황'을 허용해야 잠금화면에 표시할 수 있어요.")
                    Button("설정 열기", action: openSettings)
                        .font(.footnote)
                }
            }
        }
    }

    /// 스마트 목록 → 계정별 목록 순서 (메뉴바 헤더 메뉴와 같은 구성)
    private var listPicker: some View {
        Picker(selection: $controller.selection) {
            Section {
                ForEach(SmartList.allCases) { smartList in
                    Label(smartList.title, systemImage: smartList.symbolName)
                        .tag(ListSelection.smart(smartList))
                }
            }
            if !viewModel.customSmartLists.isEmpty {
                Section("내 스마트 목록") {
                    ForEach(viewModel.customSmartLists) { custom in
                        Label(custom.name, systemImage: CustomSmartList.symbolName)
                            .tag(ListSelection.custom(id: custom.id))
                    }
                }
            }
            ForEach(viewModel.listGroups) { group in
                Section(group.sourceTitle) {
                    ForEach(group.lists) { list in
                        Text(list.title)
                            .tag(ListSelection.list(id: list.id))
                    }
                }
            }
        } label: {
            Label("표시할 목록", systemImage: "list.bullet")
        }
        .pickerStyle(.menu)
    }
}

#Preview {
    List {
        LiveActivitySettingSection(openSettings: {})
    }
    .environment(RemindersViewModel())
}
#endif
