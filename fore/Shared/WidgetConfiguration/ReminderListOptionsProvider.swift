//
//  ReminderListOptionsProvider.swift
//  fore
//
//  위젯 편집 화면의 목록 후보 — 스마트 목록 다음에 계정별 목록 (메뉴바·앱 설정과 같은 순서)
//
//  저장 값은 화면에 보이는 목록 이름이다. 위젯 편집 화면이 저장 값을 그대로 보여주기 때문에
//  목록 ID를 저장하면 "list:2A2F…"처럼 보인다. 그래서 이름으로 저장하고, 읽을 때 이름으로 목록을 찾는다.
//  (AppEntity를 쓰면 ID를 숨길 수 있지만, 위젯 설정이 앱 쪽 메타데이터로 해석되면서
//   위젯 확장의 엔티티를 찾지 못하는 문제가 있어 쓰지 않는다)
//

#if os(iOS)
import AppIntents
import Foundation

nonisolated struct ReminderListOptionsProvider: DynamicOptionsProvider {
    /// 위젯 편집 화면에 보이는 이름과 실제 목록
    struct Option {
        let label: String
        let selection: ListSelection
        let sourceTitle: String?
    }

    func results() async throws -> ItemCollection<String> {
        let lists = await EventKitService().fetchAllLists()
        let options = Self.options(lists: lists)
        let smartItems = options.filter { $0.sourceTitle == nil }.map { IntentItem($0.label) }

        var sections = [ItemSection(items: smartItems)]
        var accountOrder: [String] = []
        for option in options {
            guard let account = option.sourceTitle, !accountOrder.contains(account) else { continue }
            accountOrder.append(account)
        }
        for account in accountOrder {
            let items = options.filter { $0.sourceTitle == account }.map { IntentItem($0.label) }
            sections.append(ItemSection(LocalizedStringResource(stringLiteral: account), items: items))
        }
        return ItemCollection(sections: sections)
    }

    func defaultResult() async -> String? {
        SmartList.today.title
    }

    /// 저장된 이름에 해당하는 목록. 고르지 않았으면 '오늘', 이름이 바뀌었거나 삭제돼 찾을 수 없으면 nil
    static func selection(for label: String?, lists: [ReminderList]) -> ListSelection? {
        guard let label else { return .default }
        return options(lists: lists).first { $0.label == label }?.selection
    }

    /// 스마트 목록 → 사용자 스마트 목록 → 계정별 목록 순서. 이름이 겹치면 계정 이름(또는 '포어')을 붙여 구분한다
    /// 이미 읽은 목록을 받아, 위젯을 그릴 때 목록을 두 번 읽지 않게 한다
    static func options(
        lists unsorted: [ReminderList],
        customLists: [CustomSmartList] = CustomSmartListStore.load()
    ) -> [Option] {
        let smartOptions = SmartList.allCases.map {
            Option(label: $0.title, selection: .smart($0), sourceTitle: nil)
        }
        let lists = unsorted.sorted(by: ReminderList.isOrderedForDisplay)

        var titleCounts: [String: Int] = [:]
        for title in lists.map(\.title) + SmartList.allCases.map(\.title) + customLists.map(\.name) {
            titleCounts[title, default: 0] += 1
        }
        let customOptions = customLists.map { custom in
            let isDuplicate = (titleCounts[custom.name] ?? 0) > 1
            return Option(
                label: isDuplicate ? "\(custom.name) · 포어" : custom.name,
                selection: .custom(id: custom.id),
                sourceTitle: nil
            )
        }
        let listOptions = lists.map { list in
            let isDuplicate = (titleCounts[list.title] ?? 0) > 1
            return Option(
                label: isDuplicate ? "\(list.title) · \(list.sourceTitle)" : list.title,
                selection: .list(id: list.id),
                sourceTitle: list.sourceTitle
            )
        }
        return smartOptions + customOptions + listOptions
    }
}
#endif
