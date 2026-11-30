//
//  ReminderListWidgetView.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// 홈 화면 중간 크기 위젯 — 잠금화면 실시간 현황과 같은 카드(최대 6개, 2열)
struct ReminderListWidgetView: View {
    let entry: ReminderListEntry

    var body: some View {
        switch entry.content {
        case .ready(let state) where state.totalCount > 0:
            TodayLockScreenView(state: state, isStale: false, fillsHeight: true)
        case .ready(let state):
            message(
                title: state.title,
                accent: TodayActivityStyle.accent(for: state),
                text: "할 일이 없어요",
                systemImage: "checkmark.circle"
            )
        case .listMissing(let label):
            message(
                title: label,
                accent: .secondary,
                text: "목록을 찾을 수 없어요\n위젯 편집에서 다시 골라 주세요",
                systemImage: "questionmark.circle"
            )
        case .noAccess:
            message(
                title: "포어",
                accent: .accentColor,
                text: "포어를 열어 미리알림 접근을 허용해 주세요",
                systemImage: "lock.circle"
            )
        case .failed:
            message(
                title: "포어",
                accent: .accentColor,
                text: "미리알림을 불러오지 못했어요",
                systemImage: "exclamationmark.circle"
            )
        }
    }

    /// 항목이 없을 때 — 머리글은 카드와 같은 자리에 두고 안내 문구를 가운데에
    private func message(title: String, accent: Color, text: LocalizedStringKey, systemImage: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(TodayActivityStyle.headerFont)
                .foregroundStyle(accent)
                .lineLimit(1)
            Spacer(minLength: 0)
            Label(text, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }
}

// 미리보기 데이터는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview("위젯", as: .systemMedium) {
    ReminderListWidget()
} timeline: {
    ReminderListEntry(date: .now, content: .ready(.placeholder))
    ReminderListEntry(date: .now, content: .ready(.previewCustomList))
    ReminderListEntry(date: .now, content: .ready(.previewAllDone))
    ReminderListEntry(date: .now, content: .listMissing("장보기"))
    ReminderListEntry(date: .now, content: .noAccess)
}
#endif
