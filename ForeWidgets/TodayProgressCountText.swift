//
//  TodayProgressCountText.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// "3/6" 진행 개수 — 완료 수는 강조색, 전체 수는 흐리게
struct TodayProgressCountText: View {
    let state: TodayActivityAttributes.ContentState
    var font: Font = TodayActivityStyle.headerFont

    var body: some View {
        let completed = Text("\(state.completedCount)")
            .foregroundStyle(TodayActivityStyle.progressTint(for: state))
        let total = Text("/\(state.totalCount)")
            .foregroundStyle(.secondary)

        Text("\(completed)\(total)")
            .font(font)
            .fontWeight(.semibold)
            .fontDesign(.rounded)
            .monospacedDigit()
            .contentTransition(.numericText())
            .widgetAccentable()
            .accessibilityLabel("\(state.totalCount)개 중 \(state.completedCount)개 완료")
    }
}

#Preview("진행 개수", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewAllDone
}
