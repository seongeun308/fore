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

    static func load(
        selection: ListSelection,
        heldCompletion: [String: Bool] = [:],
        using service: EventKitService
    ) async throws -> Result {
        let lists = await service.fetchAllLists()
        return try await load(selection: selection, lists: lists, heldCompletion: heldCompletion, using: service)
    }

    /// 이미 읽은 목록으로 만든다. 일반 목록을 골랐으면 그 목록의 미리알림만 읽는다
    /// `heldCompletion`: 방금 체크·해제해 잠깐 제자리에 둘 항목 → 체크하기 전 완료 상태 (메뉴바와 같은 동작)
    static func load(
        selection: ListSelection,
        lists: [ReminderList],
        heldCompletion: [String: Bool] = [:],
        using service: EventKitService
    ) async throws -> Result {
        let reminders = try await fetchReminders(selection: selection, lists: lists, using: service)
        return make(selection: selection, lists: lists, reminders: reminders, heldCompletion: heldCompletion, now: Date())
    }

    /// 한 번 읽어 '붙잡은 자리'와 '풀린 뒤' 두 상태를 만든다 — 위젯 타임라인에서 붙잡기가 풀리는 때 자리를 옮기는 데 쓴다
    static func loadHeldAndSettled(
        selection: ListSelection,
        lists: [ReminderList],
        heldCompletion: [String: Bool],
        using service: EventKitService
    ) async throws -> (held: Result, settled: Result) {
        let reminders = try await fetchReminders(selection: selection, lists: lists, using: service)
        let now = Date()
        return (
            make(selection: selection, lists: lists, reminders: reminders, heldCompletion: heldCompletion, now: now),
            make(selection: selection, lists: lists, reminders: reminders, now: now)
        )
    }

    private static func fetchReminders(
        selection: ListSelection,
        lists: [ReminderList],
        using service: EventKitService
    ) async throws -> [ReminderItem] {
        let todayStart = Calendar.current.startOfDay(for: Date())
        var targets = lists
        if case .list(let id) = selection {
            let selected = lists.filter { $0.id == id }
            // 목록이 삭제됐으면 전체를 읽어 기본값('오늘')으로 넘어간다
            if !selected.isEmpty { targets = selected }
        }
        return try await service.fetchReminders(in: targets, completedSince: todayStart)
    }

    static func make(
        selection: ListSelection,
        lists: [ReminderList],
        reminders: [ReminderItem],
        heldCompletion: [String: Bool] = [:],
        customLists: [CustomSmartList] = CustomSmartListStore.load(),
        now: Date
    ) -> Result {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        // 고른 목록이 삭제됐으면 기본값(오늘)으로 돌아간다
        var target = selection
        if case .list(let id) = selection, !lists.isEmpty, !lists.contains(where: { $0.id == id }) {
            target = .default
        }
        // 사용자 스마트 목록이 삭제됐어도 기본값으로
        if case .custom(let id) = selection, !customLists.contains(where: { $0.id == id }) {
            target = .default
        }

        let colors = Dictionary(lists.map { ($0.id, $0.color) }, uniquingKeysWith: { first, _ in first })

        // 메뉴바와 같은 기준: 완료 항목은 오늘 완료한 것만 남긴다
        let visible = reminders.filter { item in
            guard item.isCompleted else { return true }
            return (item.completionDate ?? .distantPast) >= todayStart
        }

        // 정렬에만 쓰는 항목 — 자리를 붙잡아 둔 항목은 체크하기 전 상태로 자리를 잡는다
        let sortingKey: (ReminderItem) -> ReminderItem = { item in
            guard let held = heldCompletion[item.id] else { return item }
            var copy = item
            copy.isCompleted = held
            return copy
        }

        let items: [ReminderItem]
        let title: String
        let accent: CGColor?
        /// 항목 체크 원 색 — 스마트 목록(오늘·예정·중요, 사용자 스마트 목록)은 그 목록 색 하나로 칠한다.
        /// nil이면 항목이 속한 목록 색 ('전체'와 일반 목록 — 메뉴바와 같은 규칙)
        var itemColor: CGColor?
        switch target {
        case .smart(let smartList):
            // 시간에 관한 스마트 목록은 시간순, '전체'는 메뉴바처럼 생성일 순
            let filtered = visible.filter { smartList.includes($0, todayStart: todayStart, tomorrowStart: tomorrowStart) }
            items = smartList == .all
                ? filtered.sorted { ReminderOrdering.isOrderedByCreation(sortingKey($0), sortingKey($1)) }
                : filtered.sorted { ReminderOrdering.isOrderedByTime(sortingKey($0), sortingKey($1), calendar: calendar) }
            title = smartList.title
            accent = smartList.color
            if smartList != .all {
                itemColor = accent
            }
        case .custom(let id):
            // 위에서 없는 목록은 기본값으로 바꿨으므로 여기서는 항상 있다
            let custom = customLists.first { $0.id == id } ?? CustomSmartList(name: "")
            items = visible.filter { custom.includes($0, todayStart: todayStart, calendar: calendar) }
                .sorted { ReminderOrdering.isOrderedByTime(sortingKey($0), sortingKey($1), calendar: calendar) }
            title = custom.name
            accent = custom.color.cgColor
            itemColor = accent
        case .list(let id):
            items = visible.filter { $0.listID == id }
                .sorted { ReminderOrdering.isOrderedByCreation(sortingKey($0), sortingKey($1)) }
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
                color: rgb(from: itemColor ?? colors[item.listID])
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
