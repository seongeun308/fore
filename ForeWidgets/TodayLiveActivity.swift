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
            // 누르면 포어가 열린다 (위젯과 같은 이유로 미리알림으로 바로 보내지 않는다)
            TodayLockScreenActivityView(state: context.state, isStale: context.isStale)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                // 길게 눌러 펼쳤을 때: 목록 이름과 진행 개수, 진행 막대
                DynamicIslandExpandedRegion(.leading) {
                    Text(state.title)
                        .font(TodayActivityStyle.headerFont)
                        .foregroundStyle(TodayActivityStyle.accent(for: state))
                        .lineLimit(1)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if !state.isEmpty {
                        TodayProgressCountText(state: state)
                            .padding(.trailing, 4)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(state.isEmpty ? "할 일이 없어요" : state.isAllDone ? "모두 끝냈어요" : "\(state.remainingCount)개 남았어요")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ProgressView(value: state.progress)
                            .tint(TodayActivityStyle.progressTint(for: state))
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                // 아일랜드는 계속 떠 있으므로 최소 정보만, 폭이 바뀌지 않게 한다.
                // 진행 중엔 체크리스트 아이콘, 다 끝내면 체크 — 둘 다 목록 색
                Image(systemName: state.isAllDone ? "checkmark.circle.fill" : "checklist")
                    .foregroundStyle(TodayActivityStyle.progressTint(for: state))
                    .contentTransition(.symbolEffect(.replace))
            } compactTrailing: {
                // "완료"는 "5/6"과 폭이 비슷해 상태가 바뀌어도 아일랜드 너비가 거의 그대로다
                if state.isEmpty {
                    Text("없음")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                } else if state.isAllDone {
                    Text("완료")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(TodayActivityStyle.accent(for: state))
                } else {
                    TodayProgressCountText(state: state, font: .caption)
                }
            } minimal: {
                if state.isEmpty {
                    Image(systemName: "checklist")
                        .foregroundStyle(TodayActivityStyle.accent(for: state))
                } else if state.isAllDone {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(TodayActivityStyle.accent(for: state))
                } else {
                    Gauge(value: state.progress) {
                        Text("\(state.completedCount)")
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                    .tint(TodayActivityStyle.progressTint(for: state))
                }
            }
            .keylineTint(TodayActivityStyle.accent(for: state))
        }
    }
}

// 미리보기 데이터는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview("잠금화면", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewEmpty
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
#endif
