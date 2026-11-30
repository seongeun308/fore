//
//  CompletionHoldStore.swift
//  fore
//
//  체크·해제 직후 항목을 잠깐 제자리에 두기 위한 저장소.
//  체크는 앱(인텐트)에서 저장하지만 위젯은 위젯 확장이 따로 그리므로, App Group 저장소로 함께 본다
//

#if os(iOS)
import Foundation

nonisolated enum CompletionHoldStore {
    /// 체크 표시가 바뀐 뒤 자리를 옮기기까지 기다리는 시간 — 여러 개를 연달아 누르면 마지막 체크 기준
    static let duration: TimeInterval = 1
    /// 위젯이 이보다 늦게 다시 그려지면 붙잡기를 쓰지 않는다 (오래된 붙잡기가 남지 않도록)
    private static let widgetGracePeriod: TimeInterval = 10

    /// 지금 붙잡아 둔 항목들과 풀리는 시각
    struct Hold: Equatable {
        /// 항목 ID → 체크하기 전 완료 상태 (정렬에 이 상태를 쓴다)
        let items: [String: Bool]
        let until: Date
    }

    private static let suiteName = "group.com.kim.fore"
    private static let itemsKey = "completionHold.items"
    private static let untilKey = "completionHold.until"
    private static let toggledAtKey = "completionHold.toggledAt"
    private static let widgetUntilKey = "completionHold.widgetUntil"

    private static var defaults: UserDefaults? { UserDefaults(suiteName: suiteName) }

    // MARK: - 앱 (실시간 현황)

    /// 아직 풀리지 않은 붙잡기 — 없거나 시간이 지났으면 nil
    static func current(now: Date = Date()) -> Hold? {
        guard let defaults,
              let until = defaults.object(forKey: untilKey) as? Date, until > now,
              let items = storedItems(), !items.isEmpty
        else { return nil }
        return Hold(items: items, until: until)
    }

    /// 항목을 붙잡는다.
    /// 이미 붙잡은 항목은 처음 상태를 유지하고(빠르게 두 번 누르면 원래 자리로), 풀리는 시각은 이번 체크 기준으로 미룬다
    static func hold(id: String, previousState: Bool, now: Date = Date()) {
        var items = current(now: now)?.items ?? [:]
        if items[id] == nil {
            items[id] = previousState
        }
        defaults?.set(items, forKey: itemsKey)
        defaults?.set(now.addingTimeInterval(duration), forKey: untilKey)
        defaults?.set(now, forKey: toggledAtKey)
        // 위젯은 새 체크를 처음 그리는 때부터 다시 잰다
        defaults?.removeObject(forKey: widgetUntilKey)
    }

    /// 풀리는 시각을 지금부터 다시 잰다 — 저장이 끝나 화면이 실제로 바뀐 때부터 기다리게 한다
    @discardableResult
    static func restartTimer(now: Date = Date()) -> Date {
        let until = now.addingTimeInterval(duration)
        defaults?.set(until, forKey: untilKey)
        return until
    }

    /// 저장에 실패했을 때 — 그 항목만 놓아준다
    static func release(id: String) {
        guard var items = storedItems() else { return }
        items.removeValue(forKey: id)
        defaults?.set(items, forKey: itemsKey)
    }

    // MARK: - 위젯

    /// 위젯이 쓸 붙잡기. 위젯은 인텐트가 끝난 뒤 시스템이 다시 그려 주므로 그리는 시점이 늦을 수 있다.
    /// 그래서 체크를 처음 그리는 때부터 `duration` 동안 제자리에 두고, 그 시각을 적어 두어 다른 위젯·재요청도 같은 때 옮긴다
    static func widgetHold(now: Date = Date()) -> Hold? {
        guard let defaults,
              let items = storedItems(), !items.isEmpty,
              let toggledAt = defaults.object(forKey: toggledAtKey) as? Date,
              now.timeIntervalSince(toggledAt) < widgetGracePeriod
        else { return nil }

        if let widgetUntil = defaults.object(forKey: widgetUntilKey) as? Date {
            return widgetUntil > now ? Hold(items: items, until: widgetUntil) : nil
        }
        let until = now.addingTimeInterval(duration)
        defaults.set(until, forKey: widgetUntilKey)
        return Hold(items: items, until: until)
    }

    private static func storedItems() -> [String: Bool]? {
        defaults?.dictionary(forKey: itemsKey) as? [String: Bool]
    }
}
#endif
