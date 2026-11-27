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
            TodayLockScreenView(state: state, isStale: false)
        case .ready(let state):
            message(
                title: state.title,
                accent: TodayActivityStyle.accent(for: state),
                text: "할 일이 없어요",
                systemImage: "checkmark.circle"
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
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(accent)
                .lineLimit(1)
            Spacer(minLength: 0)
            Label(text, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }
}

#Preview("위젯", as: .systemMedium) {
    ReminderListWidget()
} timeline: {
    ReminderListEntry(date: .now, content: .ready(.placeholder))
    ReminderListEntry(date: .now, content: .ready(.previewCustomList))
    ReminderListEntry(date: .now, content: .ready(.previewAllDone))
    ReminderListEntry(date: .now, content: .noAccess)
}
