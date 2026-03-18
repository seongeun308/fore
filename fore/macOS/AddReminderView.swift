//
//  AddReminderView.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

#if os(macOS)
import SwiftUI

/// 새 미리알림 빠른 추가 뷰
struct AddReminderView: View {
    @Environment(RemindersViewModel.self) private var viewModel
    var onDismiss: () -> Void = {}

    @State private var title = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "plus.circle")
                .foregroundStyle(Color.accentColor)
                .font(.system(size: 15))

            TextField("새 미리알림", text: $title)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit { submit() }

            Button(action: { title = ""; onDismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 13))
            }
            .buttonStyle(.plain)

            if !title.isEmpty {
                Button(action: submit) {
                    Image(systemName: "return")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .onAppear { isFocused = true }
        .onKeyPress(.escape) { title = ""; onDismiss(); return .handled }
    }

    private func submit() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let list = viewModel.targetList else { onDismiss(); return }
        title = ""
        onDismiss()
        Task { await viewModel.addReminder(title: trimmed, to: list) }
    }
}

#Preview {
    AddReminderView()
        .environment(RemindersViewModel())
        .frame(width: 320)
}
#endif
