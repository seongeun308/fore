//
//  ToggleReminderIntent.swift
//  fore
//
//  Live Activity의 체크 원을 눌렀을 때 실행되는 인텐트.
//  위젯 확장과 앱 양쪽에 포함되지만, LiveActivityIntent는 항상 앱 프로세스에서 실행된다
//

#if os(iOS)
import AppIntents
import Foundation

struct ToggleReminderIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "미리알림 완료 전환"
    static let isDiscoverable = false

    @Parameter(title: "미리알림 ID")
    var reminderID: String

    /// 바꿀 완료 상태 — 화면에 보이던 상태의 반대로 정해, 두 번 눌려도 의도와 다르게 뒤집히지 않게 한다
    @Parameter(title: "완료 여부")
    var markCompleted: Bool

    /// 자리 이동이 끝날 때까지 인텐트를 붙잡아 둘지 — 실시간 현황은 켜고, 홈 화면 위젯은 끈다.
    /// 실기기 잠금화면은 인텐트가 실행 중일 때 현황 갱신을 바로 그려, 체크 표시가 먼저 보이게 하려면 기다려야 한다.
    /// 위젯은 반대로 인텐트가 끝나야 다시 그려지므로 저장하자마자 끝낸다
    @Parameter(title: "자리 이동까지 기다림")
    var waitsForReorder: Bool

    init() {}

    init(reminderID: String, markCompleted: Bool, waitsForReorder: Bool) {
        self.reminderID = reminderID
        self.markCompleted = markCompleted
        self.waitsForReorder = waitsForReorder
    }

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        try await TodayActivityController.shared.setCompletion(
            ofReminderWithID: reminderID,
            to: markCompleted,
            waitsForReorder: waitsForReorder
        )
        #endif
        return .result()
    }
}
#endif
