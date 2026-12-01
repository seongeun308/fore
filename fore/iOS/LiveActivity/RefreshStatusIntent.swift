//
//  RefreshStatusIntent.swift
//  fore
//
//  단축어 동작 '포어 현황 새로고침' — 잠금화면 실시간 현황과 홈 화면 위젯을 미리알림에서 다시 읽는다.
//  포어가 잠든 동안엔 iOS가 미리알림 변경을 알려주지 않으므로, 단축어 자동화
//  ("미리 알림 앱을 닫으면 → 포어 현황 새로고침")로 다시 읽을 계기를 만든다
//

#if os(iOS)
import AppIntents

struct RefreshStatusIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "포어 현황 새로고침"
    static let description = IntentDescription("미리 알림에서 바뀐 내용을 잠금화면 실시간 현황과 위젯에 바로 반영해요.")
    /// 앱을 열지 않고 뒤에서 실행한다 — 자동화가 돌 때 화면이 바뀌지 않게
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        // 실시간 현황은 앱이 직접 다시 그리고, 위젯은 다시 읽도록 요청한다
        await TodayActivityController.shared.refresh()
        WidgetRefresher.shared.reload()
        return .result()
    }
}
#endif
