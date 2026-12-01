//
//  EventKitService.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import EventKit
import Foundation

/// EventKit 래퍼 — 미리알림 조회, 완료 상태 변경 및 권한 관리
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

        // 두 조회는 서로 독립적이므로 동시에 요청한다
        async let incomplete = fetchReminders(matching: incompletePredicate)
        async let completed = fetchReminders(matching: completedPredicate)
        return try await incomplete + completed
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

    // MARK: - 완료 상태 변경

    /// 완료 상태를 지정한 값으로 바꾼다 — 이미 그 상태면 저장하지 않는다
    func setCompletion(ofReminderWithID id: String, to isCompleted: Bool) async throws {
        guard let reminder = store.calendarItem(withIdentifier: id) as? EKReminder else {
            throw EventKitError.reminderNotFound
        }
        // 다른 기기·미리알림 앱에서 바뀐 뒤 캐시가 남아 있을 수 있어 최신 값으로 맞춘 뒤 비교한다
        // (오래된 값으로 '이미 그 상태'라고 판단해 저장을 건너뛰면 다시 불러올 때 체크가 되돌아간다)
        _ = reminder.refresh()
        guard reminder.isCompleted != isCompleted else { return }
        // 반복 항목을 완료하면 미리알림은 완료된 복사본을 새로 만들고 원래 항목을 다음 날짜로 넘긴다.
        // 그 복사본을 그냥 해제하면 반복 없는 항목이 하나 더 남아(미리알림 앱도 같다), 해제할 때마다 늘어난다.
        // 그래서 복사본을 해제하면 원래 반복 항목을 복사본 날짜로 되돌리고 복사본은 지운다 — 항목은 하나로 유지된다
        if !isCompleted, let series = try await recurringSeries(completedFrom: reminder) {
            try restore(series, toOccurrenceOf: reminder)
            return
        }
        reminder.isCompleted = isCompleted
        try store.save(reminder, commit: true)
    }

    // MARK: - 반복 항목 완료 되돌리기

    /// 완료된 반복 복사본이면, 그 복사본을 만들며 다음 날짜로 넘어간 원래 반복 항목을 찾는다.
    /// 복사본은 반복 규칙이 없고, 원래 항목은 같은 목록·같은 제목에 반복 규칙이 있으며 마감이 더 늦다
    private func recurringSeries(completedFrom copy: EKReminder) async throws -> EKReminder? {
        guard copy.isCompleted, !copy.hasRecurrenceRules,
              let copyDue = Self.date(of: copy.dueDateComponents)
        else { return nil }
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: [copy.calendar]
        )
        let candidates: [EKReminder] = await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: reminders ?? [])
            }
        }
        // 같은 이름의 반복 항목이 여럿이면, 복사본 바로 다음 날짜에 있는 항목이 그 복사본을 만든 항목이다
        return candidates
            .filter { $0.hasRecurrenceRules && $0.title == copy.title }
            .compactMap { reminder in Self.date(of: reminder.dueDateComponents).map { (reminder, $0) } }
            .filter { $0.1 > copyDue }
            .min { $0.1 < $1.1 }?
            .0
    }

    /// 원래 반복 항목을 복사본의 날짜로 되돌리고 복사본을 지운다 (한 번에 저장)
    private func restore(_ series: EKReminder, toOccurrenceOf copy: EKReminder) throws {
        let oldDue = Self.date(of: series.dueDateComponents)
        let newDue = Self.date(of: copy.dueDateComponents)
        series.dueDateComponents = copy.dueDateComponents
        if series.startDateComponents != nil {
            series.startDateComponents = copy.startDateComponents ?? copy.dueDateComponents
        }
        // 특정 시각에 울리는 알림도 같은 만큼 앞당긴다 (마감 기준 알림은 그대로 따라온다)
        if let oldDue, let newDue, let alarms = series.alarms {
            let shift = newDue.timeIntervalSince(oldDue)
            for alarm in alarms {
                if let absoluteDate = alarm.absoluteDate {
                    alarm.absoluteDate = absoluteDate.addingTimeInterval(shift)
                }
            }
        }
        try store.save(series, commit: false)
        try store.remove(copy, commit: false)
        try store.commit()
    }

    private static func date(of components: DateComponents?) -> Date? {
        guard let components else { return nil }
        return Calendar.current.date(from: components)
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
    case reminderNotFound

    var errorDescription: String? {
        switch self {
        case .reminderNotFound: return "미리알림을 찾을 수 없습니다."
        }
    }
}
