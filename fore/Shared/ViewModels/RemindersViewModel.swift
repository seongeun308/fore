//
//  RemindersViewModel.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import Foundation
import Observation

// MARK: - ViewModel

/// 미리알림 목록 상태 관리
/// SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor 설정으로 암묵적 @MainActor 적용
@Observable
final class RemindersViewModel {
    private(set) var lists: [ReminderList] = []
    private(set) var remindersByList: [String: [ReminderItem]] = [:]
    private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    private(set) var error: AppError?

    /// 현재 선택된 목록 ID (nil = 전체 보기)
    var selectedListID: String?

    /// 선택된 목록으로 필터링된 목록 배열
    var filteredLists: [ReminderList] {
        guard let id = selectedListID else { return lists }
        return lists.filter { $0.id == id }
    }

    /// 선택된 목록으로 필터링된 미리알림 딕셔너리
    /// 완료된 항목 중 하루가 지난 것은 제외
    var filteredRemindersByList: [String: [ReminderItem]] {
        let base = selectedListID == nil ? remindersByList : remindersByList.filter { $0.key == selectedListID }
        let cutoff = Self.completedVisibilityCutoff()
        return base.mapValues { items in
            items.filter { item in
                guard item.isCompleted else { return true }
                guard let completionDate = item.completionDate else { return false }
                return completionDate > cutoff
            }
        }
    }

    /// 완료 항목을 표시하는 기간 (24시간)
    private static let completedVisibleInterval: TimeInterval = 86400

    /// 이 시각 이후에 완료된 항목만 표시·조회
    private static func completedVisibilityCutoff() -> Date {
        Date().addingTimeInterval(-completedVisibleInterval)
    }

    /// 현재 표시 중인 미리알림 총 개수
    var totalFilteredCount: Int {
        filteredRemindersByList.values.reduce(0) { $0 + $1.count }
    }

    /// 특정 목록의 표시 중인 미리알림 개수
    func count(for list: ReminderList) -> Int {
        filteredRemindersByList[list.id]?.count ?? 0
    }

    /// 날짜 기반 섹션
    enum ReminderDateSection: String, CaseIterable {
        case past = "이전"
        case today = "오늘"
        case upcoming = "예정"
        case undated = "미정"

        static let displayOrder: [Self] = [.past, .today, .upcoming, .undated]
    }

    /// 날짜 섹션별로 정렬된 미리알림
    var sectionedReminders: [(section: ReminderDateSection, items: [ReminderItem])] {
        let allItems = filteredRemindersByList.values.flatMap { $0 }
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        var past: [ReminderItem] = []
        var today: [ReminderItem] = []
        var upcoming: [ReminderItem] = []
        var undated: [ReminderItem] = []

        for item in allItems {
            if !item.hasDueDate {
                undated.append(item)
            } else if let due = item.dueDate {
                if due < todayStart {
                    past.append(item)
                } else if due < tomorrowStart {
                    today.append(item)
                } else {
                    upcoming.append(item)
                }
            } else {
                undated.append(item)
            }
        }

        past.sort { ($0.dueDate ?? .distantPast) < ($1.dueDate ?? .distantPast) }
        today.sort {
            if $0.hasDueTime != $1.hasDueTime { return $0.hasDueTime }
            return ($0.dueDate ?? .distantPast) < ($1.dueDate ?? .distantPast)
        }
        upcoming.sort { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        return ReminderDateSection.displayOrder.compactMap { section in
            let items: [ReminderItem]
            switch section {
            case .past: items = past
            case .today: items = today
            case .upcoming: items = upcoming
            case .undated: items = undated
            }
            return items.isEmpty ? nil : (section, items)
        }
    }

    /// 현재 선택된 목록 (nil이면 첫 번째 목록)
    var targetList: ReminderList? {
        if let id = selectedListID {
            return lists.first { $0.id == id }
        }
        return lists.first
    }

    private let service = EventKitService()
    private var changeObservationTask: Task<Void, Never>?

    enum AuthorizationStatus {
        case notDetermined, authorized, denied
    }

    // MARK: - 초기화

    func initialize() async {
        do {
            let granted = try await service.requestAccess()
            authorizationStatus = granted ? .authorized : .denied
            if granted {
                await loadReminders()
                startObservingChanges()
            }
        } catch {
            authorizationStatus = .denied
            self.error = .accessDenied
        }
    }

    // MARK: - 데이터 로드

    func loadReminders() async {
        do {
            let fetchedLists = await service.fetchAllLists()
            lists = fetchedLists
            let items = try await service.fetchReminders(
                in: fetchedLists,
                completedSince: Self.completedVisibilityCutoff()
            )
            remindersByList = Dictionary(grouping: items, by: \.listID)
        } catch {
            self.error = .fetchFailed(underlying: error)
        }
    }

    // MARK: - 실시간 변경 감지

    private func startObservingChanges() {
        changeObservationTask?.cancel()
        changeObservationTask = Task {
            for await _ in service.changesStream() {
                await loadReminders()
            }
        }
    }

    // MARK: - CRUD

    func addReminder(title: String, to list: ReminderList, dueDate: Date? = nil) async {
        do {
            let item = try await service.createReminder(title: title, in: list, dueDate: dueDate)
            remindersByList[list.id, default: []].append(item)
        } catch {
            self.error = .saveFailed(underlying: error)
        }
    }

    func toggleCompletion(of item: ReminderItem) async {
        do {
            try await service.toggleCompletion(of: item)
            await loadReminders()
        } catch {
            self.error = .saveFailed(underlying: error)
        }
    }

    func deleteReminder(_ item: ReminderItem) async {
        do {
            try await service.deleteReminder(item)
            remindersByList[item.listID]?.removeAll { $0.id == item.id }
        } catch {
            self.error = .saveFailed(underlying: error)
        }
    }

    // MARK: - 오류 처리

    /// 사용자가 오류 알림을 닫았을 때 호출
    func dismissError() {
        error = nil
    }

    deinit { changeObservationTask?.cancel() }
}

// MARK: - 에러 정의

enum AppError: LocalizedError {
    case accessDenied
    case fetchFailed(underlying: Error)
    case saveFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "미리알림 접근 권한이 필요합니다."
        case .fetchFailed(let e):
            return "불러오기 실패: \(e.localizedDescription)"
        case .saveFailed(let e):
            return "저장 실패: \(e.localizedDescription)"
        }
    }
}
