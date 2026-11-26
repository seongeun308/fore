//
//  EventKitService.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import EventKit
import Foundation

/// EventKit 래퍼 — 미리알림 CRUD 및 권한 관리
/// actor로 선언하여 EKEventStore 동시 접근 보호
actor EventKitService {
    private let store = EKEventStore()

    // MARK: - 권한 요청

    func requestAccess() async throws -> Bool {
        return try await store.requestFullAccessToReminders()
    }

    // MARK: - 조회

    func fetchAllLists() -> [ReminderList] {
        store.calendars(for: .reminder).map(ReminderList.init)
    }

    /// 미완료 항목 전체와 `cutoff` 이후 완료된 항목만 조회
    /// 오래전에 완료된 항목까지 전부 불러오지 않도록 두 개의 predicate로 나눠 조회한다
    func fetchReminders(in lists: [ReminderList], completedSince cutoff: Date) async throws -> [ReminderItem] {
        let calendars = lists.compactMap { store.calendar(withIdentifier: $0.id) }
        guard !calendars.isEmpty else { return [] }

        let incompletePredicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: calendars
        )
        let completedPredicate = store.predicateForCompletedReminders(
            withCompletionDateStarting: cutoff,
            ending: nil,
            calendars: calendars
        )

        let incomplete = try await fetchReminders(matching: incompletePredicate)
        let completed = try await fetchReminders(matching: completedPredicate)
        return incomplete + completed
    }

    private func fetchReminders(matching predicate: NSPredicate) async throws -> [ReminderItem] {
        let ekReminders = try await withCheckedThrowingContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: reminders ?? [])
            }
        }
        // actor 격리 컨텍스트에서 ReminderItem으로 변환
        return ekReminders.map(ReminderItem.init)
    }

    // MARK: - 생성

    func createReminder(title: String, in list: ReminderList, dueDate: Date?) async throws -> ReminderItem {
        guard let calendar = store.calendar(withIdentifier: list.id) else {
            throw EventKitError.calendarNotFound
        }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = calendar
        if let dueDate {
            reminder.dueDateComponents = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: dueDate
            )
        }
        try store.save(reminder, commit: true)
        return ReminderItem(from: reminder)
    }

    // MARK: - 수정

    func toggleCompletion(of item: ReminderItem) async throws {
        guard let reminder = store.calendarItem(withIdentifier: item.id) as? EKReminder else {
            throw EventKitError.reminderNotFound
        }
        reminder.isCompleted = !reminder.isCompleted
        try store.save(reminder, commit: true)
    }

    // MARK: - 삭제

    func deleteReminder(_ item: ReminderItem) async throws {
        guard let reminder = store.calendarItem(withIdentifier: item.id) as? EKReminder else {
            throw EventKitError.reminderNotFound
        }
        try store.remove(reminder, commit: true)
    }

    // MARK: - 변경 감지 스트림

    /// EKEventStoreChangedNotification을 AsyncStream으로 래핑
    /// nonisolated: actor 격리 상태에 접근하지 않으므로 호출자가 await 불필요
    nonisolated func changesStream() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                for await _ in NotificationCenter.default.notifications(named: .EKEventStoreChanged) {
                    continuation.yield()
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

// MARK: - 에러 정의

private enum EventKitError: LocalizedError {
    case calendarNotFound
    case reminderNotFound

    var errorDescription: String? {
        switch self {
        case .calendarNotFound: return "미리알림 목록을 찾을 수 없습니다."
        case .reminderNotFound: return "미리알림을 찾을 수 없습니다."
        }
    }
}
