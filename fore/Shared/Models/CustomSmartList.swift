//
//  CustomSmartList.swift
//  fore
//
//  사용자가 포어에서 만드는 스마트 목록 — 미리알림 앱의 '스마트 목록 만들기'를 본뜬다.
//  EventKit이 주는 정보(마감일·시간·우선순위·목록·제목·메모·위치 알림)로만 조건을 만든다.
//  태그와 깃발은 EventKit에 없어 조건으로 쓸 수 없다
//

import CoreGraphics
import Foundation

nonisolated struct CustomSmartList: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var color: ColorChoice = .blue
    /// true: 켠 조건을 모두 만족 / false: 하나라도 만족 (미리알림 앱과 같은 선택)
    var matchesAll: Bool = true

    // 조건 — nil이면 쓰지 않는 조건
    var date: DateCondition?
    var time: TimeCondition?
    var priority: PriorityCondition?
    /// 이 목록들에 속한 항목 (비어 있으면 조건을 쓰지 않는 것과 같다)
    var listIDs: [String]?
    /// 제목이나 메모에 들어간 말 (대소문자 구분 없음)
    var keyword: String?
    /// 위치 알림이 있는 항목
    var requiresLocation: Bool = false

    // MARK: - 조건 종류

    enum DateCondition: Codable, Hashable {
        /// 오늘 마감
        case today
        /// 기한 지남 (오늘 0시 이전 마감)
        case overdue
        /// 오늘부터 N일 안 (오늘 포함)
        case withinDays(Int)
        /// 날짜가 있는 항목
        case hasDate
        /// 날짜가 없는 항목 (`.none`이라 하면 Optional.none과 헷갈려 조건이 꺼진다)
        case noDate
    }

    enum TimeCondition: String, Codable, Hashable, CaseIterable {
        /// 시간이 지정된 항목
        case any
        /// 오전 (0~12시)
        case morning
        /// 오후 (12~18시)
        case afternoon
        /// 저녁 (18시 이후)
        case evening

        var title: String {
            switch self {
            case .any: return "시간 있음"
            case .morning: return "오전 (12시 전)"
            case .afternoon: return "오후 (12~18시)"
            case .evening: return "저녁 (18시 이후)"
            }
        }
    }

    enum PriorityCondition: String, Codable, Hashable, CaseIterable {
        /// 우선순위가 지정된 항목
        case any
        /// 높음 (!!!)
        case high
        /// 보통 (!!)
        case medium
        /// 낮음 (!)
        case low

        var title: String {
            switch self {
            case .any: return "우선순위 있음"
            case .high: return "높음 (!!!)"
            case .medium: return "보통 (!!)"
            case .low: return "낮음 (!)"
            }
        }
    }

    /// 미리알림 앱의 목록 색과 비슷한 고정 색
    enum ColorChoice: String, Codable, CaseIterable {
        case red, orange, yellow, green, blue, purple, brown, gray

        /// 손쉬운 사용 설명
        var title: String {
            switch self {
            case .red: return "빨간색"
            case .orange: return "주황색"
            case .yellow: return "노란색"
            case .green: return "초록색"
            case .blue: return "파란색"
            case .purple: return "보라색"
            case .brown: return "갈색"
            case .gray: return "회색"
            }
        }

        var cgColor: CGColor {
            switch self {
            case .red: return CGColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1)
            case .orange: return CGColor(red: 1.0, green: 0.58, blue: 0.0, alpha: 1)
            case .yellow: return CGColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 1)
            case .green: return CGColor(red: 0.2, green: 0.78, blue: 0.35, alpha: 1)
            case .blue: return CGColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1)
            case .purple: return CGColor(red: 0.69, green: 0.32, blue: 0.87, alpha: 1)
            case .brown: return CGColor(red: 0.64, green: 0.52, blue: 0.37, alpha: 1)
            case .gray: return CGColor(red: 0.56, green: 0.56, blue: 0.58, alpha: 1)
            }
        }
    }

    static let symbolName = "list.bullet.circle.fill"

    /// 켠 조건이 하나도 없는지 — 그러면 모든 항목이 들어간다
    var hasNoConditions: Bool {
        date == nil && time == nil && priority == nil
            && (listIDs ?? []).isEmpty && (trimmedKeyword ?? "").isEmpty && !requiresLocation
    }

    private var trimmedKeyword: String? {
        keyword?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - 판정

    /// 이 스마트 목록에 들어가는 항목인지
    func includes(_ item: ReminderItem, todayStart: Date, calendar: Calendar = .current) -> Bool {
        var results: [Bool] = []

        if let date {
            results.append(Self.matches(date, item: item, todayStart: todayStart, calendar: calendar))
        }
        if let time {
            results.append(Self.matches(time, item: item, calendar: calendar))
        }
        if let priority {
            results.append(Self.matches(priority, item: item))
        }
        if let listIDs, !listIDs.isEmpty {
            results.append(listIDs.contains(item.listID))
        }
        if let keyword = trimmedKeyword, !keyword.isEmpty {
            let inTitle = item.title.localizedCaseInsensitiveContains(keyword)
            let inNotes = item.notes?.localizedCaseInsensitiveContains(keyword) ?? false
            results.append(inTitle || inNotes)
        }
        if requiresLocation {
            results.append(item.hasLocationAlarm)
        }

        // 조건이 없으면 모든 항목
        guard !results.isEmpty else { return true }
        return matchesAll ? results.allSatisfy { $0 } : results.contains(true)
    }

    private static func matches(_ condition: DateCondition, item: ReminderItem, todayStart: Date, calendar: Calendar) -> Bool {
        let due = item.hasDueDate ? item.dueDate : nil
        switch condition {
        case .noDate:
            return due == nil
        case .hasDate:
            return due != nil
        case .today:
            guard let due else { return false }
            let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart)!
            return due >= todayStart && due < tomorrowStart
        case .overdue:
            guard let due else { return false }
            return due < todayStart
        case .withinDays(let days):
            guard let due else { return false }
            let end = calendar.date(byAdding: .day, value: max(days, 1), to: todayStart)!
            return due >= todayStart && due < end
        }
    }

    private static func matches(_ condition: TimeCondition, item: ReminderItem, calendar: Calendar) -> Bool {
        guard item.hasDueTime, let due = item.dueDate else { return false }
        let hour = calendar.component(.hour, from: due)
        switch condition {
        case .any: return true
        case .morning: return hour < 12
        case .afternoon: return hour >= 12 && hour < 18
        case .evening: return hour >= 18
        }
    }

    /// EventKit 우선순위: 1~4 높음, 5 보통, 6~9 낮음, 0 없음
    private static func matches(_ condition: PriorityCondition, item: ReminderItem) -> Bool {
        switch condition {
        case .any: return item.priority > 0
        case .high: return (1...4).contains(item.priority)
        case .medium: return item.priority == 5
        case .low: return (6...9).contains(item.priority)
        }
    }
}
