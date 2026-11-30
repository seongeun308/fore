//
//  ReminderItem.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import EventKit
import Foundation

/// 단일 미리알림을 나타내는 값 타입
nonisolated struct ReminderItem: Identifiable, Hashable {
    let id: String
    var title: String
    var notes: String?
    var isCompleted: Bool
    var completionDate: Date?
    var dueDate: Date?
    var hasDueDate: Bool  // 연/월/일 설정 여부
    var hasDueTime: Bool  // 시/분 설정 여부
    var priority: Int
    var listID: String
    /// 생성 시각 — 다른 기준이 모두 같을 때의 마지막 정렬 기준 (미리알림 앱에서 새 항목이 아래에 붙는 순서와 비슷)
    var creationDate: Date?
    /// 위치 알림이 있는지 (도착·출발 시 알림) — 사용자 스마트 목록의 '위치' 조건에 쓴다
    var hasLocationAlarm: Bool = false

    nonisolated init(from reminder: EKReminder) {
        self.id = reminder.calendarItemIdentifier
        self.title = reminder.title ?? ""
        self.notes = reminder.notes
        self.isCompleted = reminder.isCompleted
        self.completionDate = reminder.completionDate
        let components = reminder.dueDateComponents
        self.dueDate = components?.date
        self.hasDueDate = components != nil && components?.year != nil
        self.hasDueTime = components != nil && components?.hour != nil
        self.priority = reminder.priority
        self.listID = reminder.calendar.calendarIdentifier
        self.creationDate = reminder.creationDate
        self.hasLocationAlarm = reminder.alarms?.contains { $0.structuredLocation != nil } ?? false
    }

    // 미리보기 전용 초기화
    init(id: String, title: String, notes: String? = nil, isCompleted: Bool = false,
         completionDate: Date? = nil, dueDate: Date? = nil,
         hasDueDate: Bool = true, hasDueTime: Bool = true,
         priority: Int = 0, listID: String, creationDate: Date? = nil,
         hasLocationAlarm: Bool = false) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.completionDate = completionDate
        self.dueDate = dueDate
        self.hasDueDate = hasDueDate
        self.hasDueTime = hasDueTime
        self.priority = priority
        self.listID = listID
        self.creationDate = creationDate
        self.hasLocationAlarm = hasLocationAlarm
    }
}

#if DEBUG
nonisolated extension ReminderItem {
    static let preview = ReminderItem(
        id: "preview-1",
        title: "마트 장보기",
        isCompleted: false,
        dueDate: Date().addingTimeInterval(3600),
        priority: 5,
        listID: "preview-list"
    )

    static let previewCompleted = ReminderItem(
        id: "preview-2",
        title: "독서 30분",
        isCompleted: true,
        listID: "preview-list"
    )
}
#endif

nonisolated extension ReminderItem {
    /// 정렬용 우선순위 순위 — 작을수록 먼저. EventKit: 1~4 높음, 5 보통, 6~9 낮음, 0 없음
    var priorityRank: Int {
        priority == 0 ? 10 : priority
    }

    /// 제목 앞에 붙일 우선순위 표시 (미리알림 앱과 같은 !!! / !! / !)
    var priorityMark: String? {
        switch priority {
        case 1...4: return "!!!"
        case 5: return "!!"
        case 6...9: return "!"
        default: return nil
        }
    }
}
