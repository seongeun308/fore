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
    let listColor: Color
    let onToggle: () async -> Void
    let onDelete: () async -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                Task { await onToggle() }
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isCompleted ? listColor : listColor.opacity(0.6))
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .padding(.top, 1)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.callout)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                if let due = item.dueDate {
                    HStack(spacing: 3) {
                        Image(systemName: "calendar")
                        Text(due, style: .relative)
                    }
                    .font(.caption2)
                    .foregroundStyle(due < Date() && !item.isCompleted ? Color.red : Color.secondary)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(isHovered ? Color.primary.opacity(0.06) : Color.clear)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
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
            listColor: .blue,
            onToggle: {},
            onDelete: {}
        )
        Divider().padding(.leading, 40)
        ReminderRowView(
            item: .previewCompleted,
            listColor: .blue,
            onToggle: {},
            onDelete: {}
        )
    }
    .frame(width: 320)
}
#endif
