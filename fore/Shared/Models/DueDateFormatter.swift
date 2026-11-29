//
//  DueDateFormatter.swift
//  fore
//

import Foundation

/// 미리알림 마감일 표기 — DateFormatter는 생성 비용이 커서 한 번만 만들어 재사용한다
enum DueDateFormatter {
    /// 9:00, 13:00 — 기기 설정과 상관없이 24시간제
    private static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "H:mm"
        return formatter
    }()
    /// 2026.11.26 — 기기 언어와 상관없이 같은 모양 (언어 설정을 따르면 "Nov 27"처럼 보일 수 있다)
    private static let fullDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter
    }()

    /// 시간만 (예: 9:00)
    static func timeString(from date: Date) -> String {
        time.string(from: date)
    }

    /// 날짜(+시간) 표기 — 미리알림 앱처럼 그저께~모레는 말로, 그 밖은 2026.11.26처럼
    static func string(from date: Date, includesTime: Bool, now: Date = Date()) -> String {
        let day = dayString(from: date, now: now)
        return includesTime ? "\(day) \(time.string(from: date))" : day
    }

    private static func dayString(from date: Date, now: Date) -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let target = calendar.startOfDay(for: date)
        let offset = calendar.dateComponents([.day], from: today, to: target).day ?? 0

        switch offset {
        case -2: return "그저께"
        case -1: return "어제"
        case 0: return "오늘"
        case 1: return "내일"
        case 2: return "모레"
        default: return fullDate.string(from: date)
        }
    }
}
