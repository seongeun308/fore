//
//  TodayLiveActivity.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// 미리알림 현황 Live Activity — 잠금화면에는 항목 카드, 다이내믹 아일랜드에는 진행 개수만 간단히
struct TodayLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TodayActivityAttributes.self) { context in
            TodayLockScreenView(state: context.state, isStale: context.isStale)
                .widgetURL(context.state.remindersURL)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                // 길게 눌러 펼쳤을 때: 목록 이름과 진행 개수, 진행 막대
                DynamicIslandExpandedRegion(.leading) {
                    Text(state.title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(TodayActivityStyle.accent(for: state))
                        .lineLimit(1)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TodayProgressCountText(state: state)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(state.isAllDone ? "모두 끝냈어요" : "\(state.remainingCount)개 남았어요")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ProgressView(value: state.progress)
                            .tint(TodayActivityStyle.progressTint(for: state))
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                // 아일랜드는 계속 떠 있으므로 최소 정보만, 폭이 바뀌지 않게 한다.
                // 진행 중엔 목록 색 체크리스트 아이콘, 다 끝내면 초록 체크
                Image(systemName: state.isAllDone ? "checkmark.circle.fill" : "checklist")
                    .foregroundStyle(TodayActivityStyle.progressTint(for: state))
                    .contentTransition(.symbolEffect(.replace))
            } compactTrailing: {
                // "완료"는 "5/6"과 폭이 비슷해 상태가 바뀌어도 아일랜드 너비가 거의 그대로다
                if state.isAllDone {
                    Text("완료")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(TodayActivityStyle.done)
                } else {
                    TodayProgressCountText(state: state, font: .caption)
                }
            } minimal: {
                if state.isAllDone {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(TodayActivityStyle.done)
                } else {
                    Gauge(value: state.progress) {
                        Text("\(state.completedCount)")
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                    .tint(TodayActivityStyle.progressTint(for: state))
                }
            }
            .keylineTint(TodayActivityStyle.accent(for: state))
            .widgetURL(state.remindersURL)
        }
    }
}

#Preview("잠금화면", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
}

#Preview("다이내믹 아일랜드 축소", as: .dynamicIsland(.compact), using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewAllDone
}

#Preview("다이내믹 아일랜드 펼침", as: .dynamicIsland(.expanded), using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewAllDone
}

#Preview("다이내믹 아일랜드 최소", as: .dynamicIsland(.minimal), using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewAllDone
}
