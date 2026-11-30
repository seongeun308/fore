//
//  CustomSmartListListPicker.swift
//  fore
//

#if os(iOS)
import SwiftUI

/// 사용자 스마트 목록의 '목록' 조건 — 들어갈 목록을 여러 개 고른다 (계정별로 묶어 보여준다)
struct CustomSmartListListPicker: View {
    @Binding var selectedIDs: Set<String>

    @Environment(RemindersViewModel.self) private var viewModel

    var body: some View {
        List {
            ForEach(viewModel.listGroups) { group in
                Section(group.sourceTitle) {
                    ForEach(group.lists) { list in
                        Button {
                            toggle(list.id)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(Color(cgColor: list.color))
                                    .frame(width: 12, height: 12)
                                Text(list.title)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selectedIDs.contains(list.id) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.tint)
                                }
                            }
                        }
                        .accessibilityAddTraits(selectedIDs.contains(list.id) ? .isSelected : [])
                    }
                }
            }
        }
        .navigationTitle("목록")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggle(_ id: String) {
        if selectedIDs.contains(id) {
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
    }
}

#Preview {
    NavigationStack {
        CustomSmartListListPicker(selectedIDs: .constant([]))
    }
    .environment(RemindersViewModel())
}
#endif
