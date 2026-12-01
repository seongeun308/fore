//
//  SyncLiveActivityIntent.swift
//  fore
//
//  포어 앱에서 실시간 현황을 미리알림에 맞춘다 — 홈 화면 위젯 체크(WidgetToggleReminderIntent) 뒤에 이어 실행된다.
//  위젯 확장은 실시간 현황을 바꿀 수 없어, 앱 프로세스에서 도는 LiveActivityIntent로 넘긴다
//

#if os(iOS)
import AppIntents

struct SyncLiveActivityIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "실시간 현황 맞추기"
    static let isDiscoverable = false

    init() {}

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await TodayActivityController.shared.syncAfterWidgetToggle()
        #endif
        return .result()
    }
}
#endif
