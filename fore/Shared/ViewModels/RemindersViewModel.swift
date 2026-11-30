//
//  RemindersViewModel.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

import CoreGraphics
import Foundation
import Observation
import os

// MARK: - ViewModel

/// 미리알림 목록 상태 관리
/// SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor 설정으로 암묵적 @MainActor 적용
@Observable
final class RemindersViewModel {
    private(set) var lists: [ReminderList] = [] {
        didSet {
            listColors = Dictionary(lists.map { ($0.id, $0.color) }, uniquingKeysWith: { first, _ in first })
            listGroups = Self.makeListGroups(from: lists)
            recomputeDerivedState()
        }
    }
    private(set) var remindersByList: [String: [ReminderItem]] = [:] {
        didSet { recomputeDerivedState() }
    }
    /// 포어에서 만든 사용자 스마트 목록 (메뉴·선택용) — 저장소가 바뀌면 다시 읽는다
    private(set) var customSmartLists: [CustomSmartList] = CustomSmartListStore.load() {
        didSet { recomputeDerivedState() }
    }
    private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    private(set) var error: AppError?

    /// 헤더 메뉴에서 고른 대상 (기본: 오늘). 다음 실행 때도 유지되도록 저장한다
    var selection: ListSelection = RemindersViewModel.loadSelection() {
        didSet {
            guard selection != oldValue else { return }
            UserDefaults.standard.set(selection.storageValue, forKey: Self.selectionKey)
            recomputeDerivedState()
        }
    }

    private static let selectionKey = "selectedList"

    private static func loadSelection() -> ListSelection {
        UserDefaults.standard.string(forKey: selectionKey)
            .flatMap(ListSelection.init(storageValue:)) ?? .default
    }

    // MARK: - 파생 상태 (데이터가 바뀔 때만 다시 계산)
    // 화면을 그릴 때마다 필터·정렬을 반복하지 않도록 저장해 둔다

    /// 날짜 섹션별로 정렬된 미리알림 (선택 기준)
    private(set) var sectionedReminders: [ReminderSection] = []
    /// 선택한 대상에서 아직 완료하지 않은 미리알림 수 — 헤더 배지와 메뉴바 아이콘 옆에 표시
    private(set) var remainingCount = 0
    /// 선택한 대상에 표시할 미리알림이 있는지 (오늘 완료한 항목 포함)
    private(set) var hasVisibleReminders = false
    /// 목록별 남은 미리알림 수 (선택과 무관 — 메뉴용)
    private(set) var remainingCountByList: [String: Int] = [:]
    /// 사용자 스마트 목록별 남은 미리알림 수 (메뉴용)
    private(set) var remainingCountByCustomList: [String: Int] = [:]
    /// 스마트 목록별 남은 미리알림 수 (선택과 무관 — 메뉴용)
    private(set) var remainingCountBySmartList: [SmartList: Int] = [:]
    /// 계정별로 묶은 목록 (메뉴용)
    private(set) var listGroups: [ListGroup] = []
    private var listColors: [String: CGColor] = [:]


    /// 계정 하나에 속한 목록 묶음
    struct ListGroup: Identifiable {
        let sourceTitle: String
        let lists: [ReminderList]
        var id: String { sourceTitle }
    }

    /// 목록 색 조회 (O(1))
    func color(forListID id: String) -> CGColor? {
        listColors[id]
    }

    /// 이 사용자 스마트 목록에 지금 들어가는 남은 할 일 수 — 만들기·편집 화면에서 조건을 바꿀 때 바로 보여준다
    func remainingCount(matching custom: CustomSmartList) -> Int {
        let todayStart = Self.completedVisibilityCutoff()
        return remindersByList.values.lazy
            .flatMap { $0 }
            .filter { !$0.isCompleted && custom.includes($0, todayStart: todayStart) }
            .count
    }

    /// 현재 선택의 이름
    var selectionTitle: String {
        switch selection {
        case .smart(let smartList):
            return smartList.title
        case .custom(let id):
            return customSmartLists.first { $0.id == id }?.name ?? SmartList.today.title
        case .list(let id):
            return lists.first { $0.id == id }?.title ?? SmartList.today.title
        }
    }

    /// 현재 선택의 색
    var selectionColor: CGColor {
        switch selection {
        case .smart(let smartList):
            return smartList.color
        case .custom(let id):
            return customSmartLists.first { $0.id == id }?.color.cgColor ?? SmartList.today.color
        case .list(let id):
            return listColors[id] ?? SmartList.all.color
        }
    }

    /// 이 시각(오늘 자정) 이후에 완료된 항목만 표시·조회
    private static func completedVisibilityCutoff() -> Date {
        Calendar.current.startOfDay(for: Date())
    }

    /// 날짜 기반 섹션
    enum ReminderDateSection: String, CaseIterable {
        case past = "기한 지남"
        case today = "오늘"
        case upcoming = "예정"
        case undated = "날짜 없음"

        static let displayOrder: [Self] = [.past, .today, .upcoming, .undated]
    }

    /// 화면에 그릴 섹션 한 개 — 날짜 구역, 목록 구역('전체'), 또는 제목 없는 단일 구역(일반 목록)
    struct ReminderSection: Identifiable {
        let id: String
        /// 비어 있으면 섹션 헤더를 그리지 않는다
        let title: String
        /// 목록 구역이면 목록 색 (헤더에 점으로 표시)
        let color: CGColor?
        let items: [ReminderItem]
        let remainingCount: Int

        var showsHeader: Bool { !title.isEmpty }
        /// '오늘' 날짜 구역인지 — 이 구역의 행은 날짜 없이 시간만 표시한다
        var isTodaySection: Bool { id == "date:\(ReminderDateSection.today)" }

        init(id: String, title: String, color: CGColor? = nil, items: [ReminderItem]) {
            self.id = id
            self.title = title
            self.color = color
            self.items = items
            self.remainingCount = items.lazy.filter { !$0.isCompleted }.count
        }
    }

    private static func makeListGroups(from lists: [ReminderList]) -> [ListGroup] {
        // 표시 순서(iCloud 먼저 → 계정 이름 → 목록 이름)로 정렬된 lists를 계정별로 묶는다
        var order: [String] = []
        var grouped: [String: [ReminderList]] = [:]
        for list in lists {
            if grouped[list.sourceTitle] == nil { order.append(list.sourceTitle) }
            grouped[list.sourceTitle, default: []].append(list)
        }
        return order.map { ListGroup(sourceTitle: $0, lists: grouped[$0] ?? []) }
    }

    private func recomputeDerivedState() {
        // 저장해 둔 목록이 삭제됐으면 기본값(오늘)으로 돌아간다. didSet이 다시 계산한다
        if case .list(let id) = selection, !lists.isEmpty, !lists.contains(where: { $0.id == id }) {
            selection = .default
            return
        }
        if case .custom(let id) = selection, !customSmartLists.contains(where: { $0.id == id }) {
            selection = .default
            return
        }

        let cutoff = Self.completedVisibilityCutoff()
        let tomorrowStart = Calendar.current.date(byAdding: .day, value: 1, to: cutoff)!
        // 완료된 항목은 오늘 완료한 것만 목록에 유지 (자정이 지나면 숨김)
        let visibleByList = remindersByList.mapValues { items in
            items.filter { item in
                guard item.isCompleted else { return true }
                guard let completionDate = item.completionDate else { return false }
                return completionDate >= cutoff
            }
        }
        let allVisible = visibleByList.values.flatMap { $0 }

        remainingCountByList = visibleByList.mapValues { $0.lazy.filter { !$0.isCompleted }.count }
        var smartCounts: [SmartList: Int] = [:]
        for smartList in SmartList.allCases {
            smartCounts[smartList] = allVisible.lazy.filter {
                !$0.isCompleted && smartList.includes($0, todayStart: cutoff, tomorrowStart: tomorrowStart)
            }.count
        }
        remainingCountBySmartList = smartCounts
        remainingCountByCustomList = Dictionary(uniqueKeysWithValues: customSmartLists.map { custom in
            (custom.id, allVisible.lazy.filter { !$0.isCompleted && custom.includes($0, todayStart: cutoff) }.count)
        })

        let selectedItems: [ReminderItem]
        switch selection {
        case .smart(let smartList):
            selectedItems = allVisible.filter { smartList.includes($0, todayStart: cutoff, tomorrowStart: tomorrowStart) }
        case .custom(let id):
            let custom = customSmartLists.first { $0.id == id }
            selectedItems = custom.map { custom in allVisible.filter { custom.includes($0, todayStart: cutoff) } } ?? []
        case .list(let id):
            selectedItems = visibleByList[id] ?? []
        }
        hasVisibleReminders = !selectedItems.isEmpty
        remainingCount = selectedItems.lazy.filter { !$0.isCompleted }.count
        sectionedReminders = makeSections(for: selection, items: selectedItems)
    }

    // MARK: - 섹션 구성과 정렬
    //
    // 시간에 관한 스마트 목록(오늘·예정·중요): 날짜 구역 + 시간 기준 정렬
    // 목록 단위 화면(전체·일반 목록): 미리알림 앱처럼 생성일 순
    // 어느 화면이든 완료한 항목은 구역 맨 아래로 내린다
    // 미리알림 앱처럼 체크한 항목은 잠깐 제자리에 머물렀다가 옮겨진다 (completionHold 참고)

    /// 정렬에만 쓰는 항목 — 자리를 붙잡아 둔 항목은 체크하기 전 상태로 자리를 잡는다
    private func sortingKey(_ item: ReminderItem) -> ReminderItem {
        guard let heldState = completionHold[item.id] else { return item }
        var copy = item
        copy.isCompleted = heldState
        return copy
    }

    private func makeSections(for selection: ListSelection, items: [ReminderItem]) -> [ReminderSection] {
        let key = sortingKey
        switch selection {
        case .smart(.all):
            // 목록 순서대로 목록 이름을 구역 제목으로
            let byList = Dictionary(grouping: items, by: \.listID)
            return lists.compactMap { list in
                guard let listItems = byList[list.id], !listItems.isEmpty else { return nil }
                return ReminderSection(
                    id: "list:\(list.id)",
                    title: list.title,
                    color: list.color,
                    items: listItems.sorted { ReminderOrdering.isOrderedByCreation(key($0), key($1)) }
                )
            }
        case .list(let id):
            guard !items.isEmpty else { return [] }
            return [ReminderSection(
                id: "list:\(id)",
                title: "",
                items: items.sorted { ReminderOrdering.isOrderedByCreation(key($0), key($1)) }
            )]
        case .smart(.today):
            // '오늘'은 오늘 마감인 항목뿐이라 '오늘' 구역 제목이 중복된다 — 일반 목록처럼 제목 없이 한 구역으로
            // id는 오늘 구역 그대로 두어, 행에 날짜 없이 시간만 표시하는 규칙을 유지한다
            guard !items.isEmpty else { return [] }
            let calendar = Calendar.current
            return [ReminderSection(
                id: "date:\(ReminderDateSection.today)",
                title: "",
                items: items.sorted { ReminderOrdering.isOrderedByTime(key($0), key($1), calendar: calendar) }
            )]
        case .smart, .custom:
            // 사용자 스마트 목록도 날짜 조건이 많아 '예정'처럼 날짜 구역으로 나눈다
            return Self.makeDateSections(from: items, sortingKey: key)
        }
    }

    private static func makeDateSections(
        from allItems: [ReminderItem],
        sortingKey key: (ReminderItem) -> ReminderItem
    ) -> [ReminderSection] {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        var buckets: [ReminderDateSection: [ReminderItem]] = [:]
        for item in allItems {
            let section: ReminderDateSection
            if item.hasDueDate, let due = item.dueDate {
                if due < todayStart {
                    section = .past
                } else if due < tomorrowStart {
                    section = .today
                } else {
                    section = .upcoming
                }
            } else {
                section = .undated
            }
            buckets[section, default: []].append(item)
        }

        return ReminderDateSection.displayOrder.compactMap { section in
            guard let items = buckets[section], !items.isEmpty else { return nil }
            return ReminderSection(
                id: "date:\(section)",
                title: section.rawValue,
                items: items.sorted { ReminderOrdering.isOrderedByTime(key($0), key($1), calendar: calendar) }
            )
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

    /// 앱 시작 시 한 번 호출된다. 메뉴바 아이콘의 개수를 보여주려면 팝오버를 열기 전에 데이터가 있어야 한다
    /// 권한이 없던 상태라면 팝오버를 열 때 다시 호출되어 시스템 설정에서 허용했는지 재확인한다
    func initialize() async {
        guard authorizationStatus != .authorized, !isInitializing else { return }
        isInitializing = true
        defer { isInitializing = false }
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

    private var isInitializing = false

    // MARK: - 데이터 로드

    func loadReminders() async {
        do {
            let fetchedLists = await service.fetchAllLists()
            lists = fetchedLists.sorted(by: ReminderList.isOrderedForDisplay)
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
        // 사용자 스마트 목록을 만들거나 고치면 메뉴와 선택 목록을 다시 계산한다
        customListObservationTask?.cancel()
        customListObservationTask = Task {
            for await _ in NotificationCenter.default.notifications(named: CustomSmartListStore.didChangeNotification) {
                customSmartLists = CustomSmartListStore.load()
            }
        }
        // 자정이 지나면 '오늘' 기준과 완료 항목 노출 기준이 바뀐다.
        // 팝오버가 닫혀 있어도 메뉴바 개수가 맞도록 뷰가 아닌 여기서 감시한다
        dayChangeObservationTask?.cancel()
        dayChangeObservationTask = Task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                recomputeDerivedState()
            }
        }
    }

    private var dayChangeObservationTask: Task<Void, Never>?
    private var customListObservationTask: Task<Void, Never>?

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
        // 화면에 보이는 상태의 반대로 저장한다 — 저장소 쪽 상태를 뒤집으면, 저장소 캐시가 화면과 다를 때
        // 화면과 반대 결과가 저장돼 다시 불러올 때 체크가 되돌아간다
        let target = !item.isCompleted
        holdPosition(of: item)
        setCompletion(of: item.id, in: item.listID, to: target)
        do {
            try await service.setCompletion(ofReminderWithID: item.id, to: target)
        } catch {
            Self.logger.error("완료 저장 실패: \(error.localizedDescription, privacy: .public)")
            setCompletion(of: item.id, in: item.listID, to: item.isCompleted)
            self.error = .saveFailed(underlying: error)
        }
    }

    // MARK: - 체크 후 잠깐 제자리에 두기
    //
    // 미리알림 앱처럼 체크 표시가 바로 보이고, 잠시 뒤 완료 항목은 아래로·해제한 항목은 원래 자리로 옮겨진다.
    // 바로 옮기면 누른 자리에 다른 항목이 올라와 체크가 안 된 것처럼 보이고, 연달아 체크하기도 어렵다

    /// 자리를 붙잡아 둔 항목 → 체크하기 전 완료 상태
    private var completionHold: [String: Bool] = [:]
    private var holdReleaseTask: Task<Void, Never>?

    /// 마지막 체크 뒤 이만큼 지나면 붙잡아 둔 항목을 제자리로 보낸다 — 여러 개를 연달아 체크하면 마지막 체크 기준
    private static let holdDuration: Duration = .milliseconds(500)

    private func holdPosition(of item: ReminderItem) {
        if completionHold[item.id] == nil {
            completionHold[item.id] = item.isCompleted
        }
        holdReleaseTask?.cancel()
        holdReleaseTask = Task {
            do {
                try await Task.sleep(for: Self.holdDuration)
            } catch {
                return // 그 사이 다른 항목을 체크해 다시 기다린다
            }
            completionHold.removeAll()
            recomputeDerivedState()
        }
    }

    private static let logger = Logger(subsystem: "com.kim.fore", category: "Reminders")

    private func setCompletion(of id: String, in listID: String, to isCompleted: Bool) {
        guard var items = remindersByList[listID],
              let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isCompleted = isCompleted
        items[index].completionDate = isCompleted ? Date() : nil
        // 한 번에 대입해 파생 상태 재계산이 한 번만 일어나게 한다
        remindersByList[listID] = items
    }

    // MARK: - 오류 처리

    /// 사용자가 오류 알림을 닫았을 때 호출
    func dismissError() {
        error = nil
    }

    deinit {
        changeObservationTask?.cancel()
        pendingReloadTask?.cancel()
        dayChangeObservationTask?.cancel()
        holdReleaseTask?.cancel()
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
