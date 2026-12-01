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
nonisolated struct ReminderList: Identifiable, Hashable {
    let id: String
    var title: String
    var color: CGColor
    /// 소속 계정 이름 (예: iCloud, 나의 Mac) — 메뉴에서 계정별로 묶는 데 쓴다
    var sourceTitle: String

    nonisolated init(from calendar: EKCalendar) {
        self.id = calendar.calendarIdentifier
        self.title = calendar.title
        self.color = calendar.cgColor
        self.sourceTitle = calendar.source?.title ?? ""
    }

    // 미리보기 전용 초기화
    init(id: String, title: String, color: CGColor, sourceTitle: String = "iCloud") {
        self.id = id
        self.title = title
        self.color = color
        self.sourceTitle = sourceTitle
    }

    /// 메뉴·'전체' 화면의 목록 순서: iCloud 계정 먼저, 나머지 계정은 이름순, 계정 안에서는 목록 이름순
    /// (미리알림 앱에서 직접 정한 순서는 EventKit이 제공하지 않는다)
    static func isOrderedForDisplay(_ lhs: ReminderList, _ rhs: ReminderList) -> Bool {
        if lhs.sourceTitle != rhs.sourceTitle {
            let lhsIsICloud = lhs.sourceTitle == "iCloud"
            let rhsIsICloud = rhs.sourceTitle == "iCloud"
            if lhsIsICloud != rhsIsICloud { return lhsIsICloud }
            return lhs.sourceTitle.localizedStandardCompare(rhs.sourceTitle) == .orderedAscending
        }
        switch lhs.title.localizedStandardCompare(rhs.title) {
        case .orderedAscending: return true
        case .orderedDescending: return false
        case .orderedSame: return lhs.id < rhs.id
        }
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
nonisolated extension ReminderList {
    static let preview = ReminderList(
        id: "preview-list",
        title: "미리알림",
        color: CGColor(srgbRed: 1, green: 0.23, blue: 0.19, alpha: 1) // 빨강
    )
}
#endif
