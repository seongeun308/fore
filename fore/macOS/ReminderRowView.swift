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
    let isInTodaySection: Bool
    let onToggle: () async -> Void

    @State private var isHovered = false

    private func formatDueDate(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()

        // 시간만 있는 경우
        if item.hasDueTime && !item.hasDueDate {
            let f = DateFormatter()
            f.dateFormat = "HH:mm"
            return f.string(from: date)
        }

        // 날짜만 있는 경우
        if item.hasDueDate && !item.hasDueTime {
            if calendar.isDateInToday(date) { return "오늘" }
            if calendar.isDateInTomorrow(date) { return "내일" }
            if let morae = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)),
               calendar.isDate(date, inSameDayAs: morae) { return "모레" }
            let f = DateFormatter()
            f.dateFormat = "yy.M.d"
            return f.string(from: date)
        }

        // 날짜 + 시간
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        let timeStr = timeFormatter.string(from: date)

        if calendar.isDateInToday(date) { return "오늘 \(timeStr)" }
        if calendar.isDateInTomorrow(date) { return "내일 \(timeStr)" }
        if let morae = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)),
           calendar.isDate(date, inSameDayAs: morae) { return "모레 \(timeStr)" }
        let f = DateFormatter()
        f.dateFormat = "yy.M.d HH:mm"
        return f.string(from: date)
    }

    /// 행 전체가 완료 토글 버튼 — 호버 하이라이트가 가리키는 영역과 실제 클릭 영역을 일치시킨다
    var body: some View {
        Button {
            Task { await onToggle() }
        } label: {
            rowContent
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(item.isCompleted ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(item.isCompleted ? "완료 취소" : "완료로 표시")
    }

    private var rowContent: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(Color.secondary)
                .font(.system(size: 14))

            Text(item.title)
                .font(.callout)
                .strikethrough(item.isCompleted)
                .foregroundStyle(item.isCompleted ? .secondary : .primary)
                .lineLimit(2)

            Spacer()

            if let due = item.dueDate {
                if isInTodaySection && !item.hasDueTime {
                    // 오늘 섹션 + 시간 없음: 날짜 숨김
                } else {
                    let label = isInTodaySection
                        ? { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: due) }()
                        : formatDueDate(due)
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(due < Date() && !item.isCompleted ? Color.red : Color.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(isHovered ? Color.primary.opacity(0.06) : Color.clear)
        .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 0) {
        ReminderRowView(
            item: .preview,
            listColor: .blue,
            isInTodaySection: false,
            onToggle: {}
        )
        Divider().padding(.leading, 40)
        ReminderRowView(
            item: .previewCompleted,
            listColor: .blue,
            isInTodaySection: false,
            onToggle: {}
        )
    }
    .frame(width: 320)
}
#endif
