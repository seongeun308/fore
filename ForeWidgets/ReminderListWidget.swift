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
            // 누르면 포어가 열린다 — 위젯은 다른 앱을 바로 열 수 없어, 미리알림으로 보내면 포어를 거쳐 화면이 한 번 번쩍인다
            ReminderListWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    TodayActivityStyle.widgetBackground
                }
        }
        .configurationDisplayName("미리알림 목록")
        .description("고른 목록의 할 일을 6개까지 보여주고, 바로 완료할 수 있어요.")
        .supportedFamilies([.systemMedium])
        // 카드가 자체 여백을 가지고 있어 시스템 여백은 끈다 — 잠금화면 카드와 같은 모양을 유지
        .contentMarginsDisabled()
    }
}
