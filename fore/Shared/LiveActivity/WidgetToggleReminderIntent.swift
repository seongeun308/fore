//
//  WidgetToggleReminderIntent.swift
//  fore
//
//  홈 화면 위젯의 체크 원 — 위젯 확장에서 바로 저장하고 끝낸다.
//  위젯은 인텐트가 끝나야 다시 그려지므로, 포어 앱을 깨우는 시간 없이 개수·진행 막대가 빨리 따라온다.
//  끝나면서 '실시간 현황 맞추기'(SyncLiveActivityIntent)를 이어 실행해, 포어가 잠금화면 현황도 맞추게 한다
//

#if os(iOS)
import AppIntents

struct WidgetToggleReminderIntent: AppIntent {
    static let title: LocalizedStringResource = "위젯에서 미리알림 완료 전환"
    static let isDiscoverable = false

    @Parameter(title: "미리알림 ID")
    var reminderID: String

    /// 바꿀 완료 상태 — 화면에 보이던 상태의 반대로 정한다 (ToggleReminderIntent와 같은 이유)
    @Parameter(title: "완료 여부")
    var markCompleted: Bool

    init() {}

    init(reminderID: String, markCompleted: Bool) {
        self.reminderID = reminderID
        self.markCompleted = markCompleted
    }

    func perform() async throws -> some IntentResult & OpensIntent {
        // 1초간 제자리에 둘 항목 — 위젯과 실시간 현황이 App Group 저장소로 함께 본다
        CompletionHoldStore.hold(id: reminderID, previousState: !markCompleted)
        try await EventKitService().setCompletion(ofReminderWithID: reminderID, to: markCompleted)
        CompletionHoldStore.restartTimer()
        // 위젯 확장은 실시간 현황을 바꿀 수 없어, 포어 앱에서 도는 인텐트로 넘긴다
        return .result(opensIntent: SyncLiveActivityIntent())
    }
}
#endif
