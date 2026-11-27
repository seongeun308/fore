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

    init() {}

    init(reminderID: String, markCompleted: Bool) {
        self.reminderID = reminderID
        self.markCompleted = markCompleted
    }

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        try await TodayActivityController.shared.setCompletion(
            ofReminderWithID: reminderID,
            to: markCompleted
        )
        #endif
        return .result()
    }
}
#endif
