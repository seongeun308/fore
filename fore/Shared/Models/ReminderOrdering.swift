//
//  ReminderOrdering.swift
//  fore
//

import Foundation

/// 미리알림 정렬 규칙 — 메뉴바·실시간 현황·위젯이 같은 순서를 쓰도록 한 곳에 둔다
///
/// 시간에 관한 스마트 목록(오늘·예정·중요): 시간 기준 정렬
/// 목록 단위 화면(전체·일반 목록): 미리알림 앱처럼 생성일 순
/// 어느 쪽이든 완료한 항목은 맨 아래로 내린다
nonisolated enum ReminderOrdering {
    /// 시간 기준 정렬: 날짜 → (같은 날) 시간 지정 먼저·시간순 → 우선순위 → 생성일
    /// 우선순위는 날짜·시간이 같을 때만 순서를 바꾼다 — 하루의 흐름(09:00 → 17:00)을 깨지 않기 위해
    nonisolated static func isOrderedByTime(_ lhs: ReminderItem, _ rhs: ReminderItem, calendar: Calendar) -> Bool {
        if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }

        // 1. 날짜 (날짜 없는 항목은 뒤로)
        let lhsDay = lhs.hasDueDate ? lhs.dueDate.map(calendar.startOfDay(for:)) : nil
        let rhsDay = rhs.hasDueDate ? rhs.dueDate.map(calendar.startOfDay(for:)) : nil
        switch (lhsDay, rhsDay) {
        case let (l?, r?) where l != r: return l < r
        case (.some, nil): return true
        case (nil, .some): return false
        default: break
        }

        // 2. 같은 날이면 시간 지정 항목 먼저, 시간순
        if lhs.hasDueTime != rhs.hasDueTime { return lhs.hasDueTime }
        if lhs.hasDueTime, let l = lhs.dueDate, let r = rhs.dueDate, l != r { return l < r }

        // 3. 우선순위
        if lhs.priorityRank != rhs.priorityRank { return lhs.priorityRank < rhs.priorityRank }

        // 4. 생성일
        return isOrderedByCreation(lhs, rhs)
    }

    /// 생성일 순 정렬 (완료 항목은 뒤로, 같으면 id) — 항상 같은 결과를 내는 안정적인 기준
    nonisolated static func isOrderedByCreation(_ lhs: ReminderItem, _ rhs: ReminderItem) -> Bool {
        if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
        let l = lhs.creationDate ?? .distantFuture
        let r = rhs.creationDate ?? .distantFuture
        if l != r { return l < r }
        return lhs.id < rhs.id
    }
}
