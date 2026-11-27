//
//  ListSelection.swift
//  fore
//

import Foundation

/// 헤더 메뉴에서 고른 대상 — 스마트 목록 또는 실제 미리알림 목록
nonisolated enum ListSelection: Hashable {
    case smart(SmartList)
    case list(id: String)

    static let `default`: ListSelection = .smart(.today)

    /// UserDefaults 저장용 문자열 ("smart:today", "list:<calendarIdentifier>")
    var storageValue: String {
        switch self {
        case .smart(let smartList): return "smart:\(smartList.rawValue)"
        case .list(let id): return "list:\(id)"
        }
    }

    init?(storageValue: String) {
        let parts = storageValue.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        switch parts[0] {
        case "smart":
            guard let smartList = SmartList(rawValue: parts[1]) else { return nil }
            self = .smart(smartList)
        case "list":
            self = .list(id: parts[1])
        default:
            return nil
        }
    }
}
