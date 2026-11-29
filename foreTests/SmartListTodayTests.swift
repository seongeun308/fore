//
//  SmartListTodayTests.swift
//  foreTests
//
//  '오늘' 스마트 목록 판정 — 메뉴바 '오늘' 목록·아이콘 개수, 실시간 현황, 위젯이 모두 이 판정을 쓴다
//

import Foundation
import Testing
@testable import fore

struct SmartListTodayTests {
    private let calendar = Calendar.current
    private var todayStart: Date { calendar.startOfDay(for: Date()) }
    private var tomorrowStart: Date { calendar.date(byAdding: .day, value: 1, to: todayStart)! }

    private func item(dueDaysFromToday days: Int, hour: Int? = nil, hasDueDate: Bool = true) -> ReminderItem {
        var due = calendar.date(byAdding: .day, value: days, to: todayStart)!
        if let hour {
            due = calendar.date(byAdding: .hour, value: hour, to: due)!
        }
        return ReminderItem(
            id: UUID().uuidString,
            title: "테스트",
            dueDate: hasDueDate ? due : nil,
            hasDueDate: hasDueDate,
            hasDueTime: hour != nil,
            listID: "list"
        )
    }

    private func isToday(_ item: ReminderItem) -> Bool {
        SmartList.today.includes(item, todayStart: todayStart, tomorrowStart: tomorrowStart)
    }

    @Test func 오늘_마감인_항목은_포함한다() {
        #expect(isToday(item(dueDaysFromToday: 0)))
        #expect(isToday(item(dueDaysFromToday: 0, hour: 0)))
        #expect(isToday(item(dueDaysFromToday: 0, hour: 23)))
    }

    @Test func 기한이_지난_항목은_넣지_않는다() {
        #expect(!isToday(item(dueDaysFromToday: -1)))
        #expect(!isToday(item(dueDaysFromToday: -2, hour: 9)))
        #expect(!isToday(item(dueDaysFromToday: -30)))
    }

    @Test func 내일_이후_항목은_넣지_않는다() {
        #expect(!isToday(item(dueDaysFromToday: 1)))
        #expect(!isToday(item(dueDaysFromToday: 1, hour: 0)))
    }

    @Test func 날짜가_없는_항목은_넣지_않는다() {
        #expect(!isToday(item(dueDaysFromToday: 0, hasDueDate: false)))
    }

    @Test func 기한_지난_항목은_예정에는_남는다() {
        let overdue = item(dueDaysFromToday: -1)
        #expect(SmartList.scheduled.includes(overdue, todayStart: todayStart, tomorrowStart: tomorrowStart))
    }
}
