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
        HStack(alignment: .center, spacing: MenuBarLayout.iconSpacing) {
            // 체크 원을 목록 색으로 칠해 '전체 보기'에서도 어느 목록인지 알 수 있게 한다
            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 15))
                .foregroundStyle(listColor.opacity(item.isCompleted ? 0.6 : 1))
                .frame(width: MenuBarLayout.iconWidth)

            titleText
                .font(.callout)
                .strikethrough(item.isCompleted)
                .foregroundStyle(item.isCompleted ? .secondary : .primary)
                .lineLimit(2)

            Spacer(minLength: 8)

            if let label = dueLabel, let due = item.dueDate {
                Text(label)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(isOverdue(due) ? Color.red : Color.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, MenuBarLayout.horizontalPadding)
        .padding(.vertical, 8)
        .background(isHovered ? Color.primary.opacity(0.06) : Color.clear)
        .contentShape(Rectangle())
    }

    /// 기한 지남(빨간색) — 시간이 있으면 그 시각이 지났을 때, 날짜만 있으면 그 날짜가 지났을 때
    /// (날짜만 있는 항목은 그날 0시로 저장돼, 시각으로 비교하면 오늘 항목도 늘 지난 것으로 보인다)
    private func isOverdue(_ due: Date) -> Bool {
        guard !item.isCompleted else { return false }
        let now = Date()
        if item.hasDueTime {
            return due < now
        }
        let calendar = Calendar.current
        return calendar.startOfDay(for: due) < calendar.startOfDay(for: now)
    }

    /// 제목 — 우선순위가 있으면 미리알림 앱처럼 앞에 !!! / !! / ! 를 붙인다
    private var titleText: Text {
        guard let mark = item.priorityMark else { return Text(item.title) }
        let markText = Text(mark)
            .fontWeight(.semibold)
            .foregroundStyle(item.isCompleted ? Color.secondary : listColor)
        return Text("\(markText) \(item.title)")
    }

    /// 오른쪽 마감일 표기. 시간이 있으면 날짜와 함께 "오늘 9:00"처럼, 없으면 날짜만
    /// 오늘 구역에서 시간 없는 항목은 '오늘'이 중복이라 표시하지 않는다
    private var dueLabel: String? {
        guard let due = item.dueDate else { return nil }
        if isInTodaySection && !item.hasDueTime {
            return nil
        }
        if item.hasDueTime && !item.hasDueDate {
            return DueDateFormatter.timeString(from: due)
        }
        return DueDateFormatter.string(from: due, includesTime: item.hasDueTime)
    }
}

// 미리보기 데이터(.preview)는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview {
    VStack(spacing: 0) {
        ReminderRowView(
            item: .preview,
            listColor: .blue,
            isInTodaySection: false,
            onToggle: {}
        )
        Divider().padding(.leading, MenuBarLayout.textLeading)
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
#endif
