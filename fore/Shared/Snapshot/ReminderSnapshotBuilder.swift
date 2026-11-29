//
//  ReminderSnapshotBuilder.swift
//  fore
//
//  고른 목록의 미리알림을 읽어 화면에 그릴 상태로 만든다.
//  실시간 현황(앱)과 홈 화면 위젯(위젯 확장)이 같은 결과를 내도록 함께 쓴다
//

#if os(iOS)
import CoreGraphics
import Foundation

enum ReminderSnapshotBuilder {
    /// 만든 상태와, 실제로 사용한 목록 (고른 목록이 삭제됐으면 기본값 '오늘')
    struct Result {
        let state: TodayActivityAttributes.ContentState
        let resolvedSelection: ListSelection
    }

    static func load(selection: ListSelection, using service: EventKitService) async throws -> Result {
        let lists = await service.fetchAllLists()
        return try await load(selection: selection, lists: lists, using: service)
    }

    /// 이미 읽은 목록으로 만든다. 일반 목록을 골랐으면 그 목록의 미리알림만 읽는다
    static func load(selection: ListSelection, lists: [ReminderList], using service: EventKitService) async throws -> Result {
        let todayStart = Calendar.current.startOfDay(for: Date())
        var targets = lists
        if case .list(let id) = selection {
            let selected = lists.filter { $0.id == id }
            // 목록이 삭제됐으면 전체를 읽어 기본값('오늘')으로 넘어간다
            if !selected.isEmpty { targets = selected }
        }
        let reminders = try await service.fetchReminders(in: targets, completedSince: todayStart)
        return make(selection: selection, lists: lists, reminders: reminders, now: Date())
    }

    static func make(selection: ListSelection, lists: [ReminderList], reminders: [ReminderItem], now: Date) -> Result {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        // 고른 목록이 삭제됐으면 기본값(오늘)으로 돌아간다
        var target = selection
        if case .list(let id) = selection, !lists.isEmpty, !lists.contains(where: { $0.id == id }) {
            target = .default
        }

        let colors = Dictionary(lists.map { ($0.id, $0.color) }, uniquingKeysWith: { first, _ in first })

        // 메뉴바와 같은 기준: 완료 항목은 오늘 완료한 것만 남긴다
        let visible = reminders.filter { item in
            guard item.isCompleted else { return true }
            return (item.completionDate ?? .distantPast) >= todayStart
        }

        let items: [ReminderItem]
        let title: String
        let accent: CGColor?
        switch target {
        case .smart(let smartList):
            // 시간에 관한 스마트 목록은 시간순, '전체'는 메뉴바처럼 생성일 순
            let filtered = visible.filter { smartList.includes($0, todayStart: todayStart, tomorrowStart: tomorrowStart) }
            items = smartList == .all
                ? filtered.sorted(by: ReminderOrdering.isOrderedByCreation)
                : filtered.sorted { ReminderOrdering.isOrderedByTime($0, $1, calendar: calendar) }
            title = smartList.title
            accent = smartList.color
        case .list(let id):
            items = visible.filter { $0.listID == id }.sorted(by: ReminderOrdering.isOrderedByCreation)
            title = lists.first { $0.id == id }?.title ?? ""
            accent = colors[id]
        }

        // 미완료가 앞에 오도록 정렬돼 있어, 자를 때 남은 할 일이 먼저 남는다
        let shown = items.prefix(TodayActivityAttributes.maxVisibleItems).map { item in
            TodayActivityAttributes.Item(
                id: item.id,
                title: String(item.title.prefix(TodayActivityAttributes.maxTitleLength)),
                isCompleted: item.isCompleted,
                dueTime: item.hasDueTime ? item.dueDate : nil,
                color: rgb(from: colors[item.listID])
            )
        }

        let state = TodayActivityAttributes.ContentState(
            title: title,
            accent: rgb(from: accent),
            isToday: target == .smart(.today),
            items: shown,
            totalCount: items.count,
            completedCount: items.lazy.filter(\.isCompleted).count
        )
        return Result(state: state, resolvedSelection: target)
    }

    /// 목록 색을 sRGB 값으로 — 변환할 수 없으면 회색
    private static func rgb(from color: CGColor?) -> TodayActivityAttributes.RGBColor {
        let fallback = TodayActivityAttributes.RGBColor(red: 0.56, green: 0.56, blue: 0.58)
        guard let color,
              let srgb = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.converted(to: srgb, intent: .defaultIntent, options: nil),
              let components = converted.components, components.count >= 3 else {
            return fallback
        }
        return .init(red: Double(components[0]), green: Double(components[1]), blue: Double(components[2]))
    }
}
#endif
