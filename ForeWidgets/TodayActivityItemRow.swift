//
//  TodayActivityItemRow.swift
//  ForeWidgets
//

import AppIntents
import SwiftUI
import WidgetKit

/// Live Activity·위젯 안의 미리알림 한 줄 — 체크 원을 누르면 앱을 열지 않고 완료/완료 취소한다
/// 기본 미리알림 위젯과 같은 모양: 13pt 보통 굵기 제목, 회색 테두리 원(21pt) — ReminderCheckToggleStyle 참고
struct TodayActivityItemRow: View {
    let item: TodayActivityAttributes.Item
    /// 실시간 현황이면 true, 홈 화면 위젯이면 false — 인텐트를 자리 이동까지 붙잡아 둘지 (ToggleReminderIntent 참고)
    var waitsForReorder = true

    /// 기본 미리알림 위젯 항목 글꼴 (13pt, 보통 굵기) — 글자 크기 설정을 따른다
    static let titleFont: Font = .footnote

    var body: some View {
        // 버튼 대신 토글 — 누르는 순간 시스템이 체크 표시를 먼저 바꿔 그려, 앱이 깨어나 저장하기를 기다리지 않는다
        Group {
            if waitsForReorder {
                // 실시간 현황 — 포어 앱이 처리해 현황을 바로 바꾼다
                Toggle(
                    isOn: item.isCompleted,
                    intent: ToggleReminderIntent(reminderID: item.id, markCompleted: !item.isCompleted, waitsForReorder: true)
                ) { title }
            } else {
                // 홈 화면 위젯 — 위젯 확장이 바로 저장해 위젯이 빨리 다시 그려지고, 실시간 현황은 이어서 포어가 맞춘다
                Toggle(
                    isOn: item.isCompleted,
                    intent: WidgetToggleReminderIntent(reminderID: item.id, markCompleted: !item.isCompleted)
                ) { title }
            }
        }
        .toggleStyle(ReminderCheckToggleStyle(checkedColor: Color(item.color)))
        .accessibilityHint(item.isCompleted ? "완료 취소" : "완료로 표시")
    }

    private var title: some View {
        Text(item.title)
            .font(Self.titleFont)
            .lineLimit(1)
    }

    /// 빈 칸 — 항목 줄과 같은 높이를 차지하지만 보이지 않는다
    static var emptySlot: some View {
        Color.clear
            .frame(height: ReminderCheckToggleStyle.circleSize)
            .accessibilityHidden(true)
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
