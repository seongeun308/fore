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
                Text("고른 목록의 할 일과 진행 상황을 잠금화면에 띄우고, 다이내믹 아일랜드에는 진행 개수를 보여줘요. 체크 원을 누르면 바로 완료되고, 카드를 누르면 미리알림 앱이 열려요.")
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
