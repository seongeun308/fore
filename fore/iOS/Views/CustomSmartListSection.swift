//
//  CustomSmartListSection.swift
//  fore
//

#if os(iOS)
import SwiftUI

/// 설정 화면의 '내 스마트 목록' — 만든 목록을 보여주고, 누르면 편집, 아래 버튼으로 새로 만든다
struct CustomSmartListSection: View {
    @Environment(RemindersViewModel.self) private var viewModel

    /// 편집 화면에 띄울 목록 — 새로 만들 때는 이름 없는 초안
    @State private var editing: EditorTarget?

    private struct EditorTarget: Identifiable {
        let list: CustomSmartList?
        var id: String { list?.id ?? "new" }
    }

    var body: some View {
        Section {
            ForEach(viewModel.customSmartLists) { custom in
                Button {
                    editing = EditorTarget(list: custom)
                } label: {
                    HStack {
                        Label {
                            Text(custom.name)
                                .foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: CustomSmartList.symbolName)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color(cgColor: custom.color.cgColor))
                        }
                        Spacer()
                        Text("\(viewModel.remainingCountByCustomList[custom.id] ?? 0)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                // 목록 이름은 버튼 강조색(파랑) 대신 일반 글자색으로
                .tint(.primary)
            }
            Button {
                editing = EditorTarget(list: nil)
            } label: {
                Label("새 스마트 목록", systemImage: "plus.circle")
            }
        } header: {
            Text("내 스마트 목록")
        } footer: {
            Text("날짜·시간·우선순위·목록·키워드·위치로 나만의 목록을 만들어 잠금화면과 위젯에 띄울 수 있어요.")
        }
        .sheet(item: $editing) { target in
            CustomSmartListEditor(original: target.list)
        }
    }
}

#Preview {
    List {
        CustomSmartListSection()
    }
    .environment(RemindersViewModel())
}
#endif
