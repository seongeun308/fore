//
//  TodayLockScreenView.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// 잠금화면(및 알림 배너)에 표시되는 미리알림 현황
///
/// ```
///  오늘  외 2개                      3/6
///  ○ 비타민 섭취        ✓ 유산균 섭취
///  ○ 코딩테스트 1문제    ✓ 속옷 빨래
///  ○ claude 공부        ✓ 방 청소
///  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
/// ```
struct TodayLockScreenView: View {
    let state: TodayActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            itemGrid
            progressBar
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }

    // MARK: - 헤더

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            // 미리알림 앱처럼 목록 이름을 목록 색으로 칠해 어떤 목록인지 보여준다
            Text(headerTitle)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(TodayActivityStyle.accent(for: state))
                .lineLimit(1)
                // 홈 화면 틴트·투명 모드에서 강조색으로 남긴다
                .widgetAccentable()

            if state.hiddenCount > 0 {
                Text("외 \(state.hiddenCount)개")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            TodayProgressCountText(state: state, font: .title3)
        }
    }

    /// 자정이 지나 갱신되지 못한 '오늘'은 어제 목록임을 알린다
    private var headerTitle: String {
        isStale && state.isToday ? "어제" : state.title
    }

    // MARK: - 항목

    /// 왼쪽 열을 먼저 채운다 — 미완료 항목이 앞에 오므로 왼쪽엔 할 일, 오른쪽엔 끝낸 일이 모이기 쉽다
    private var itemGrid: some View {
        let rowCount = state.items.count <= 3 ? state.items.count : (state.items.count + 1) / 2
        let leading = Array(state.items.prefix(rowCount))
        let trailing = Array(state.items.dropFirst(rowCount))

        return HStack(alignment: .top, spacing: 12) {
            column(leading)
            if !trailing.isEmpty {
                column(trailing)
            }
        }
    }

    private func column(_ items: [TodayActivityAttributes.Item]) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(items) { item in
                TodayActivityItemRow(item: item)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 진행 막대

    private var progressBar: some View {
        ProgressView(value: state.progress)
            .progressViewStyle(.linear)
            .tint(TodayActivityStyle.progressTint(for: state))
            .widgetAccentable()
    }
}

#Preview("잠금화면", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewFew
    TodayActivityAttributes.ContentState.previewOverflow
    TodayActivityAttributes.ContentState.previewAllDone
    TodayActivityAttributes.ContentState.previewCustomList
}
