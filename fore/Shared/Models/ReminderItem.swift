//
//  ReminderItem.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import EventKit
import Foundation

/// 단일 미리알림을 나타내는 값 타입
struct ReminderItem: Identifiable, Hashable {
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
    }

    // 미리보기 전용 초기화
    init(id: String, title: String, notes: String? = nil, isCompleted: Bool = false,
         completionDate: Date? = nil, dueDate: Date? = nil,
         hasDueDate: Bool = true, hasDueTime: Bool = true,
         priority: Int = 0, listID: String) {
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
    }
}

#if DEBUG
extension ReminderItem {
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
