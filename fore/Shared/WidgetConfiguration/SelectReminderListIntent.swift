//
//  SelectReminderListIntent.swift
//  fore
//
//  위젯마다 보여줄 목록을 고르는 설정 (위젯을 길게 눌러 '위젯 편집')
//  시스템이 앱 쪽 메타데이터로 설정을 해석하므로 앱과 위젯 확장 양쪽에 포함한다
//

#if os(iOS)
import AppIntents
import WidgetKit

struct SelectReminderListIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "목록 선택"
    static let description = IntentDescription("위젯에 보여줄 미리알림 목록을 골라요.")

    /// 목록 이름 (같은 이름이 있으면 "이름 · 계정") — `ReminderListOptionsProvider` 참고
    @Parameter(title: "목록", optionsProvider: ReminderListOptionsProvider())
    var list: String?

    init() {}

    /// 고른 목록 — 고르지 않았거나 찾을 수 없으면 '오늘'
    func selection() async -> ListSelection {
        await ReminderListOptionsProvider.selection(for: list)
    }
}
#endif
