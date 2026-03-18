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
            var byList: [String: [ReminderItem]] = [:]
            for list in fetchedLists {
                byList[list.id] = try await service.fetchReminders(in: list)
            }
            remindersByList = byList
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
