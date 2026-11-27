//
//  ReminderListWidget.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// 홈 화면 위젯 — 고른 목록을 6개까지 보여준다 (기본 미리알림 위젯보다 많이)
struct ReminderListWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: ForeWidgetKind.reminderList,
            intent: SelectReminderListIntent.self,
            provider: ReminderListProvider()
        ) { entry in
            ReminderListWidgetView(entry: entry)
                .widgetURL(URL(string: "x-apple-reminderkit://"))
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("미리알림 목록")
        .description("고른 목록의 할 일을 6개까지 보여주고, 바로 완료할 수 있어요.")
        .supportedFamilies([.systemMedium])
        // 카드가 자체 여백을 가지고 있어 시스템 여백은 끈다 — 잠금화면 카드와 같은 모양을 유지
        .contentMarginsDisabled()
    }
}
