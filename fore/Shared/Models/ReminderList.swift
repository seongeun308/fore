//
//  ReminderList.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import CoreGraphics
import EventKit
import Foundation

/// 미리알림 목록(캘린더)을 나타내는 값 타입
struct ReminderList: Identifiable, Hashable {
    let id: String
    var title: String
    var color: CGColor

    nonisolated init(from calendar: EKCalendar) {
        self.id = calendar.calendarIdentifier
        self.title = calendar.title
        self.color = calendar.cgColor
    }

    // 미리보기 전용 초기화
    init(id: String, title: String, color: CGColor) {
        self.id = id
        self.title = title
        self.color = color
    }

    // CGColor는 Equatable이 아니므로 Hashable 수동 구현
    static func == (lhs: ReminderList, rhs: ReminderList) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

#if DEBUG
extension ReminderList {
    static let preview = ReminderList(
        id: "preview-list",
        title: "미리알림",
        color: CGColor(red: 1, green: 0.23, blue: 0.19, alpha: 1) // 빨강
    )
}
#endif
