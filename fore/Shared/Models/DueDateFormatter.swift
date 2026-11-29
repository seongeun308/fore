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
    /// 11월 23일
    private static let monthDay: DateFormatter = make(template: "MMMd")
    /// 2025년 11월 23일
    private static let yearMonthDay: DateFormatter = make(template: "yMMMd")

    private static func make(template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    /// 시간만 (예: 09:00)
    static func timeString(from date: Date) -> String {
        time.string(from: date)
    }

    /// 날짜(+시간) 표기 — 가까운 날은 어제/오늘/내일/모레, 올해는 연도 생략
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
        case -1: return "어제"
        case 0: return "오늘"
        case 1: return "내일"
        case 2: return "모레"
        default:
            let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
            return (sameYear ? monthDay : yearMonthDay).string(from: date)
        }
    }
}
