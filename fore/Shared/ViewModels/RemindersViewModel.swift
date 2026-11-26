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
    /// 완료된 항목은 오늘 완료한 것만 목록에 유지 (자정이 지나면 숨김)
    var filteredRemindersByList: [String: [ReminderItem]] {
        let base = selectedListID == nil ? remindersByList : remindersByList.filter { $0.key == selectedListID }
        let cutoff = Self.completedVisibilityCutoff()
        return base.mapValues { items in
            items.filter { item in
                guard item.isCompleted else { return true }
                guard let completionDate = item.completionDate else { return false }
                return completionDate >= cutoff
            }
        }
    }

    /// 이 시각(오늘 자정) 이후에 완료된 항목만 표시·조회
    private static func completedVisibilityCutoff() -> Date {
        Calendar.current.startOfDay(for: Date())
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

        past.sort { Self.isOrderedByDueDate($0, $1) }
        today.sort {
            if $0.hasDueTime != $1.hasDueTime { return $0.hasDueTime }
            return Self.isOrderedByDueDate($0, $1)
        }
        upcoming.sort { Self.isOrderedByDueDate($0, $1) }
        undated.sort { Self.isOrderedByTitle($0, $1) }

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

    /// 마감일 순 정렬. 마감일이 같으면 제목·id로 정렬해 다시 불러와도 순서가 바뀌지 않게 한다
    private static func isOrderedByDueDate(_ lhs: ReminderItem, _ rhs: ReminderItem) -> Bool {
        let l = lhs.dueDate ?? .distantFuture
        let r = rhs.dueDate ?? .distantFuture
        if l != r { return l < r }
        return isOrderedByTitle(lhs, rhs)
    }

    /// 제목 순 정렬 (같으면 id) — 항상 같은 결과를 내는 안정적인 기준
    private static func isOrderedByTitle(_ lhs: ReminderItem, _ rhs: ReminderItem) -> Bool {
        switch lhs.title.localizedStandardCompare(rhs.title) {
        case .orderedAscending: return true
        case .orderedDescending: return false
        case .orderedSame: return lhs.id < rhs.id
        }
    }

    private let service = EventKitService()
    private var changeObservationTask: Task<Void, Never>?
    private var pendingReloadTask: Task<Void, Never>?

    /// 연속된 변경 알림을 하나로 묶는 대기 시간
    private static let reloadDebounce: Duration = .milliseconds(200)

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
                scheduleReload()
            }
        }
    }

    /// 짧은 시간에 몰린 변경 알림은 마지막 한 번만 다시 불러온다
    private func scheduleReload() {
        pendingReloadTask?.cancel()
        pendingReloadTask = Task {
            do {
                try await Task.sleep(for: Self.reloadDebounce)
            } catch {
                return // 새 알림이 와서 취소됨
            }
            await loadReminders()
        }
    }

    // MARK: - 완료 상태 변경

    /// 화면을 먼저 바꾸고(낙관적 업데이트) 저장한다. 저장에 실패하면 원래 상태로 되돌린다
    /// 저장 후 재조회는 EKEventStoreChanged 알림이 처리한다
    func toggleCompletion(of item: ReminderItem) async {
        setCompletion(of: item.id, in: item.listID, to: !item.isCompleted)
        do {
            try await service.toggleCompletion(of: item)
        } catch {
            setCompletion(of: item.id, in: item.listID, to: item.isCompleted)
            self.error = .saveFailed(underlying: error)
        }
    }

    private func setCompletion(of id: String, in listID: String, to isCompleted: Bool) {
        guard let index = remindersByList[listID]?.firstIndex(where: { $0.id == id }) else { return }
        remindersByList[listID]?[index].isCompleted = isCompleted
        remindersByList[listID]?[index].completionDate = isCompleted ? Date() : nil
    }

    // MARK: - 오류 처리

    /// 사용자가 오류 알림을 닫았을 때 호출
    func dismissError() {
        error = nil
    }

    deinit {
        changeObservationTask?.cancel()
        pendingReloadTask?.cancel()
    }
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
