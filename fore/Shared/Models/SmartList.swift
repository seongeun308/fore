//
//  SmartList.swift
//  fore
//

import CoreGraphics
import Foundation

/// 포어가 직접 계산하는 스마트 목록
/// EventKit은 미리알림 앱의 스마트 목록·깃발·태그를 제공하지 않으므로,
/// 받을 수 있는 정보(마감일·완료 여부·우선순위)만으로 비슷한 목록을 만든다
nonisolated enum SmartList: String, CaseIterable, Identifiable {
    /// 오늘 마감인 항목만 (기한이 지난 항목은 넣지 않는다)
    case today
    /// 마감일이 있는 항목
    case scheduled
    /// 모든 목록의 항목
    case all
    /// 우선순위가 지정된 항목 (미리알림 앱의 '깃발'과는 다르다 — 깃발 정보는 받을 수 없음)
    case priority

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "오늘"
        case .scheduled: return "예정"
        case .all: return "전체"
        case .priority: return "중요"
        }
    }

    /// SF Symbol 이름 — 원 안에 글리프가 시각적으로 가운데 오도록 설계된 `.circle.fill` 계열을 쓴다
    /// (팔레트 렌더링: 첫 번째 색 = 글리프, 두 번째 색 = 원)
    var symbolName: String {
        switch self {
        case .today: return "calendar.circle.fill"
        case .scheduled: return "clock.circle.fill"
        case .all: return "tray.circle.fill"
        case .priority: return "exclamationmark.circle.fill"
        }
    }

    /// 미리알림 앱의 스마트 목록 색과 맞춘 시스템 색
    var color: CGColor {
        switch self {
        case .today: return CGColor(srgbRed: 0.0, green: 0.48, blue: 1.0, alpha: 1)      // blue
        case .scheduled: return CGColor(srgbRed: 1.0, green: 0.23, blue: 0.19, alpha: 1)  // red
        case .all: return CGColor(srgbRed: 0.39, green: 0.39, blue: 0.40, alpha: 1)       // gray
        case .priority: return CGColor(srgbRed: 1.0, green: 0.58, blue: 0.0, alpha: 1)    // orange
        }
    }

    /// 이 스마트 목록에 들어가는 항목인지
    /// - Parameters:
    ///   - todayStart: 오늘 0시
    ///   - tomorrowStart: 내일 0시 — '오늘'은 이 둘 사이에 마감인 항목이다
    func includes(_ item: ReminderItem, todayStart: Date, tomorrowStart: Date) -> Bool {
        switch self {
        case .today:
            guard item.hasDueDate, let due = item.dueDate else { return false }
            return due >= todayStart && due < tomorrowStart
        case .scheduled:
            return item.hasDueDate
        case .all:
            return true
        case .priority:
            // EventKit 우선순위: 0 = 없음, 1~9 = 높음~낮음
            return item.priority > 0
        }
    }
}
