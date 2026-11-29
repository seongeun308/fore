//
//  DueDateFormatterTests.swift
//  foreTests
//
//  마감일 표기 — 시간이 있으면 "오늘 9:00"처럼 날짜와 24시간제 시간을 함께 보여준다
//

import Foundation
import Testing
@testable import fore

struct DueDateFormatterTests {
    private let calendar = Calendar.current
    private var todayStart: Date { calendar.startOfDay(for: Date()) }

    private func date(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
        let day = calendar.date(byAdding: .day, value: dayOffset, to: todayStart)!
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
    }

    @Test func 오전_시간은_앞자리_0_없이_24시간제() {
        #expect(DueDateFormatter.string(from: date(dayOffset: 0, hour: 9), includesTime: true) == "오늘 9:00")
    }

    @Test func 오후_시간은_24시간제() {
        #expect(DueDateFormatter.string(from: date(dayOffset: 1, hour: 13, minute: 5), includesTime: true) == "내일 13:05")
        #expect(DueDateFormatter.string(from: date(dayOffset: -1, hour: 21), includesTime: true) == "어제 21:00")
    }

    @Test func 그저께까지는_말로_표시() {
        #expect(DueDateFormatter.string(from: date(dayOffset: -2, hour: 0), includesTime: false) == "그저께")
        #expect(DueDateFormatter.string(from: date(dayOffset: 2, hour: 0), includesTime: false) == "모레")
    }

    @Test func 그보다_먼_날은_연월일_숫자로() {
        let past = date(dayOffset: -3, hour: 0)
        let future = date(dayOffset: 3, hour: 14, minute: 30)
        #expect(DueDateFormatter.string(from: past, includesTime: false) == numeric(past))
        #expect(DueDateFormatter.string(from: future, includesTime: true) == "\(numeric(future)) 14:30")
    }

    private func numeric(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d.%02d.%02d", c.year!, c.month!, c.day!)
    }

    @Test func 시간이_없으면_날짜만() {
        #expect(DueDateFormatter.string(from: date(dayOffset: 0, hour: 0), includesTime: false) == "오늘")
    }
}
