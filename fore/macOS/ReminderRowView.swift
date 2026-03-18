//
//  ReminderRowView.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

#if os(macOS)
import SwiftUI

/// 단일 미리알림 행 뷰
struct ReminderRowView: View {
    let item: ReminderItem
    let onToggle: () async -> Void
    let onDelete: () async -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button {
                Task { await onToggle() }
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isCompleted ? Color.secondary : Color.primary)
                    .font(.system(size: 16))
            }
            .buttonStyle(.plain)

            Text(item.title)
                .strikethrough(item.isCompleted)
                .foregroundStyle(item.isCompleted ? .secondary : .primary)
                .lineLimit(2)

            Spacer()

            if let due = item.dueDate {
                Text(due, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(due < Date() ? .red : .secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .contextMenu {
            Button("삭제", role: .destructive) {
                Task { await onDelete() }
            }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        ReminderRowView(
            item: .preview,
            onToggle: {},
            onDelete: {}
        )
        Divider().padding(.leading, 36)
        ReminderRowView(
            item: .previewCompleted,
            onToggle: {},
            onDelete: {}
        )
    }
    .frame(width: 320)
}
#endif
