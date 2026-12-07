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
    /// 홈 화면 위젯처럼 높이가 정해진 곳에 그릴 때 — 바깥 여백을 줄이고 남는 높이를 머리글·항목·진행 막대 사이에 나눈다.
    /// 잠금화면 현황은 내용 높이에 맞춰 커지므로 촘촘하게 둔다
    var fillsHeight = false

    var body: some View {
        VStack(alignment: .leading, spacing: fillsHeight ? 0 : 10) {
            header
            if fillsHeight { Spacer(minLength: 8) }
            itemGrid
            if fillsHeight { Spacer(minLength: 8) }
            progressBar
        }
        .padding(.horizontal, fillsHeight ? 16 : 18)
        .padding(.vertical, fillsHeight ? 16 : 14)
        .frame(maxHeight: fillsHeight ? .infinity : nil, alignment: .top)
    }

    // MARK: - 헤더

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            // 미리알림 앱처럼 목록 이름을 목록 색으로 칠해 어떤 목록인지 보여준다
            Text(headerTitle)
                .font(TodayActivityStyle.headerFont)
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

            // 할 일이 없으면 "0/0" 대신 비워 둔다
            if !state.isEmpty {
                TodayProgressCountText(state: state)
            }
        }
    }

    /// 자정이 지나 갱신되지 못한 '오늘'은 어제 목록임을 알린다
    private var headerTitle: String {
        isStale && state.isToday ? "어제" : state.title
    }

    // MARK: - 항목

    /// 항목 수와 상관없이 6칸(2열 × 3줄) 자리를 고정한다 — 항목이 적어도 머리글·항목·진행 막대 위치가 그대로다
    /// 왼쪽 열부터 위에서 아래로 채운다. 미완료 항목이 앞에 오므로 왼쪽엔 할 일, 오른쪽엔 끝낸 일이 모이기 쉽다
    private var itemGrid: some View {
        slotGrid
            // 할 일이 없을 때 — 빈 칸으로 같은 높이를 지키고 가운데에 안내를 둔다 (카드 크기가 바뀌지 않게)
            .overlay {
                if state.isEmpty {
                    Label("할 일이 없어요", systemImage: "checkmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
    }

    private var slotGrid: some View {
        let rowsPerColumn = TodayActivityAttributes.maxVisibleItems / 2
        return HStack(alignment: .top, spacing: fillsHeight ? 16 : 12) {
            ForEach(0..<2, id: \.self) { column in
                VStack(alignment: .leading, spacing: fillsHeight ? 8 : 5) {
                    ForEach(0..<rowsPerColumn, id: \.self) { row in
                        slot(at: column * rowsPerColumn + row)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// 항목이 없는 칸은 같은 높이의 빈 줄로 자리만 차지한다
    @ViewBuilder
    private func slot(at index: Int) -> some View {
        if state.items.indices.contains(index) {
            TodayActivityItemRow(item: state.items[index], waitsForReorder: !fillsHeight)
                // 토글을 누른 직후 시스템이 먼저 그려 주는 체크 상태가 자리(칸)가 아니라 항목을 따라가도록 항목 ID로 구분한다
                // (없으면 자리가 바뀐 뒤 다른 항목에 체크가 붙어 보인다)
                .id(state.items[index].id)
        } else {
            TodayActivityItemRow.emptySlot
        }
    }

    // MARK: - 진행 막대

    /// 시스템 진행 막대는 잠금화면 다크 배경에서 트랙이 거의 보이지 않아, 트랙 색을 직접 정해 그린다
    private var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.18))
                Capsule()
                    .fill(TodayActivityStyle.progressTint(for: state))
                    .frame(width: proxy.size.width * state.progress)
                    .widgetAccentable()
            }
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel("진행")
        .accessibilityValue("\(state.totalCount)개 중 \(state.completedCount)개 완료")
    }
}

// 미리보기 데이터는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview("잠금화면", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState.previewInProgress
    TodayActivityAttributes.ContentState.previewFew
    TodayActivityAttributes.ContentState.previewOverflow
    TodayActivityAttributes.ContentState.previewAllDone
    TodayActivityAttributes.ContentState.previewCustomList
    TodayActivityAttributes.ContentState.previewEmpty
}
#endif
