//
//  CustomSmartListStore.swift
//  fore
//
//  사용자 스마트 목록 저장소.
//  아이폰에서는 위젯 확장도 읽도록 App Group 저장소에, 맥에서는 앱 설정에 둔다.
//  (기기 간 동기화는 iCloud가 필요해 아직 하지 않는다 — 기기마다 따로 저장된다)
//

import Foundation

nonisolated enum CustomSmartListStore {
    /// 저장된 목록이 바뀌면 같은 앱 안에 알린다 (화면·실시간 현황·위젯 갱신용)
    static let didChangeNotification = Notification.Name("CustomSmartListStoreDidChange")

    private static let key = "customSmartLists"

    private static var defaults: UserDefaults {
        #if os(iOS)
        UserDefaults(suiteName: "group.com.kim.fore") ?? .standard
        #else
        .standard
        #endif
    }

    /// 저장된 사용자 스마트 목록 (만든 순서)
    static func load() -> [CustomSmartList] {
        guard let data = defaults.data(forKey: key) else { return [] }
        do {
            return try JSONDecoder().decode([CustomSmartList].self, from: data)
        } catch {
            // 형식이 바뀌어 읽을 수 없으면 비어 있는 것으로 본다 (저장된 값은 다음 저장 때 덮어쓴다)
            return []
        }
    }

    /// 같은 ID가 있으면 바꾸고, 없으면 끝에 더한다
    static func save(_ list: CustomSmartList) {
        var lists = load()
        if let index = lists.firstIndex(where: { $0.id == list.id }) {
            lists[index] = list
        } else {
            lists.append(list)
        }
        write(lists)
    }

    static func delete(id: String) {
        write(load().filter { $0.id != id })
    }

    static func list(id: String) -> CustomSmartList? {
        load().first { $0.id == id }
    }

    private static func write(_ lists: [CustomSmartList]) {
        do {
            defaults.set(try JSONEncoder().encode(lists), forKey: key)
        } catch {
            // 인코딩은 값 타입만 쓰므로 실패하지 않는다 — 실패하면 저장하지 않고 넘어간다
            assertionFailure("사용자 스마트 목록을 저장하지 못했습니다: \(error)")
            return
        }
        NotificationCenter.default.post(name: didChangeNotification, object: nil)
    }
}
