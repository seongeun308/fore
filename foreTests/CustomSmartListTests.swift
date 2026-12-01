//
//  CustomSmartListTests.swift
//  foreTests
//
//  사용자 스마트 목록의 조건 판정 — 메뉴바·실시간 현황·위젯이 모두 이 판정을 쓴다
//

import Foundation
import Testing
@testable import fore

struct CustomSmartListTests {
    private let calendar = Calendar.current
    private var todayStart: Date { calendar.startOfDay(for: Date()) }

    private func item(
        days: Int? = nil,
        hour: Int? = nil,
        priority: Int = 0,
        listID: String = "home",
        title: String = "할 일",
        notes: String? = nil,
        location: Bool = false
    ) -> ReminderItem {
        var due: Date?
        if let days {
            due = calendar.date(byAdding: .day, value: days, to: todayStart)!
            if let hour { due = calendar.date(byAdding: .hour, value: hour, to: due!)! }
        }
        return ReminderItem(
            id: UUID().uuidString,
            title: title,
            notes: notes,
            dueDate: due,
            hasDueDate: days != nil,
            hasDueTime: hour != nil,
            priority: priority,
            listID: listID,
            hasLocationAlarm: location
        )
    }

    private func includes(_ list: CustomSmartList, _ item: ReminderItem) -> Bool {
        list.includes(item, todayStart: todayStart, calendar: calendar)
    }

    @Test func 조건이_없으면_모든_항목() {
        let list = CustomSmartList(name: "모두")
        #expect(list.hasNoConditions)
        #expect(includes(list, item()))
        #expect(includes(list, item(days: 3)))
    }

    @Test func 날짜_조건() {
        var list = CustomSmartList(name: "날짜")
        list.date = .today
        #expect(includes(list, item(days: 0)))
        #expect(!includes(list, item(days: -1)))
        #expect(!includes(list, item()))

        list.date = .overdue
        #expect(includes(list, item(days: -1)))
        #expect(!includes(list, item(days: 0)))

        list.date = .withinDays(3)
        #expect(includes(list, item(days: 0)))
        #expect(includes(list, item(days: 2)))
        #expect(!includes(list, item(days: 3)))
        #expect(!includes(list, item(days: -1)))

        list.date = .noDate
        #expect(includes(list, item()))
        #expect(!includes(list, item(days: 1)))
    }

    @Test func 시간_조건은_시간이_있는_항목만() {
        var list = CustomSmartList(name: "시간")
        list.time = .morning
        #expect(includes(list, item(days: 0, hour: 9)))
        #expect(!includes(list, item(days: 0, hour: 14)))
        #expect(!includes(list, item(days: 0)))

        list.time = .evening
        #expect(includes(list, item(days: 1, hour: 20)))
    }

    @Test func 우선순위_조건() {
        var list = CustomSmartList(name: "우선순위")
        list.priority = .high
        #expect(includes(list, item(priority: 1)))
        #expect(!includes(list, item(priority: 5)))
        list.priority = .any
        #expect(includes(list, item(priority: 9)))
        #expect(!includes(list, item(priority: 0)))
    }

    @Test func 목록_키워드_위치_조건() {
        var list = CustomSmartList(name: "기타")
        list.listIDs = ["work"]
        #expect(includes(list, item(listID: "work")))
        #expect(!includes(list, item(listID: "home")))

        list = CustomSmartList(name: "키워드", keyword: " 운동 ")
        #expect(includes(list, item(title: "아침 운동")))
        #expect(includes(list, item(notes: "저녁에 운동하기")))
        #expect(!includes(list, item(title: "장보기")))

        list = CustomSmartList(name: "위치", requiresLocation: true)
        #expect(includes(list, item(location: true)))
        #expect(!includes(list, item()))
    }

    @Test func 모두_만족과_하나라도_만족() {
        var list = CustomSmartList(name: "조합")
        list.date = .today
        list.priority = .high
        let todayHigh = item(days: 0, priority: 1)
        let todayOnly = item(days: 0)
        let nothing = item()

        list.matchesAll = true
        #expect(includes(list, todayHigh))
        #expect(!includes(list, todayOnly))

        list.matchesAll = false
        #expect(includes(list, todayOnly))
        #expect(!includes(list, nothing))
    }

    @Test func 저장_형식이_바뀌지_않는다() throws {
        var list = CustomSmartList(name: "운동", color: .preset(.green), matchesAll: false)
        list.date = .withinDays(7)
        list.listIDs = ["a"]
        let data = try JSONEncoder().encode(list)
        #expect(try JSONDecoder().decode(CustomSmartList.self, from: data) == list)

        // 직접 고른 색도 그대로 저장된다
        list.color = .custom(red: 0.1, green: 0.2, blue: 0.3)
        let customData = try JSONEncoder().encode(list)
        #expect(try JSONDecoder().decode(CustomSmartList.self, from: customData) == list)
    }

    @Test func 처음_버전의_색_이름도_읽는다() throws {
        let json = #"{"id":"a","name":"예전","color":"purple","matchesAll":true,"requiresLocation":false}"#
        let list = try JSONDecoder().decode(CustomSmartList.self, from: Data(json.utf8))
        #expect(list.color == .preset(.purple))
    }

    @Test func 없어진_예전_색은_같은_색으로_읽는다() throws {
        let json = #"{"id":"a","name":"예전","color":"mint","matchesAll":true,"requiresLocation":false}"#
        let list = try JSONDecoder().decode(CustomSmartList.self, from: Data(json.utf8))
        #expect(list.color == .custom(red: 0.0, green: 0.78, blue: 0.75))
    }
}
