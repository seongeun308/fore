//
//  TodayActivityItemRow.swift
//  ForeWidgets
//

import AppIntents
import SwiftUI
import WidgetKit

/// Live Activity 안의 미리알림 한 줄 — 체크 원을 누르면 앱을 열지 않고 완료/완료 취소한다
struct TodayActivityItemRow: View {
    let item: TodayActivityAttributes.Item
    var font: Font = .subheadline

    var body: some View {
        Button(intent: ToggleReminderIntent(reminderID: item.id, markCompleted: !item.isCompleted)) {
            HStack(spacing: 7) {
                // 메뉴바와 같이 체크 원을 목록 색으로 칠해 어느 목록인지 알 수 있게 한다
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(font)
                    .foregroundStyle(listColor.opacity(item.isCompleted ? 0.7 : 1))

                Text(item.title)
                    .font(font)
                    .fontWeight(.medium)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(item.isCompleted ? .isSelected : [])
        .accessibilityHint(item.isCompleted ? "완료 취소" : "완료로 표시")
    }

    /// 빈 칸 — 항목 줄과 같은 높이를 차지하지만 보이지 않는다
    static var emptySlot: some View {
        HStack(spacing: 7) {
            Image(systemName: "circle")
            Text(verbatim: " ").fontWeight(.medium)
        }
        .font(.subheadline)
        .hidden()
        .accessibilityHidden(true)
    }

    private var listColor: Color {
        Color(item.color)
    }
}

// 미리보기 데이터는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview("항목", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
}
#endif
