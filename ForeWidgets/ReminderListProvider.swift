//
//  ReminderListProvider.swift
//  ForeWidgets
//

import EventKit
import os
import WidgetKit

/// 위젯에 그릴 내용을 EventKit에서 읽어 온다
struct ReminderListProvider: AppIntentTimelineProvider {
    private let logger = Logger(subsystem: "com.kim.fore", category: "Widget")

    /// 다른 기기·미리알림 앱(위젯 포함)에서 바뀐 내용을 반영하려고 주기적으로 다시 읽는다
    /// 포어가 잠든 동안엔 미리알림 변경을 알 방법이 없어 짧게(5분) 둔다 — 하루 갱신 한도를 넘으면 iOS가 알아서 늦춘다.
    /// 포어에서 바꾼 내용과 포어가 깨어 있는 동안의 변경은 앱이 바로 다시 그리게 한다
    private static let refreshInterval: TimeInterval = 5 * 60

    func placeholder(in context: Context) -> ReminderListEntry {
        ReminderListEntry(date: .now, content: .ready(.placeholder))
    }

    func snapshot(for configuration: SelectReminderListIntent, in context: Context) async -> ReminderListEntry {
        // 위젯 갤러리 미리보기는 실제 데이터 대신 예시를 보여준다
        if context.isPreview {
            return ReminderListEntry(date: .now, content: .ready(.placeholder))
        }
        return await makeEntry(for: configuration)
    }

    func timeline(for configuration: SelectReminderListIntent, in context: Context) async -> Timeline<ReminderListEntry> {
        // 자정이 지나면 '오늘' 기준과 완료 항목 노출이 바뀌므로 그 전에 한 번은 다시 읽는다
        let calendar = Calendar.current
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now))!
        let next = min(Date.now.addingTimeInterval(Self.refreshInterval), tomorrowStart)

        // 방금 체크한 항목이 있으면 그 자리에 잠깐 두었다가, 붙잡기가 풀리는 때 자리를 옮긴다 (실시간 현황과 같은 동작)
        let hold = CompletionHoldStore.widgetHold()
        let entries = await makeEntries(for: configuration, hold: hold)
        return Timeline(entries: entries, policy: .after(next))
    }

    private func makeEntry(for configuration: SelectReminderListIntent) async -> ReminderListEntry {
        await makeEntries(for: configuration, hold: nil)[0]
    }

    /// 붙잡기가 없으면 항목 하나, 있으면 '지금(붙잡은 자리)'과 '풀린 때(제자리)' 두 개
    private func makeEntries(for configuration: SelectReminderListIntent, hold: CompletionHoldStore.Hold?) async -> [ReminderListEntry] {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else {
            return [ReminderListEntry(date: .now, content: .noAccess)]
        }
        // 저장소 하나로 목록을 한 번만 읽어, 목록 찾기와 미리알림 읽기에 함께 쓴다
        let service = EventKitService()
        let lists = await service.fetchAllLists()
        guard let selection = ReminderListOptionsProvider.selection(for: configuration.list, lists: lists) else {
            return [ReminderListEntry(date: .now, content: .listMissing(configuration.list ?? ""))]
        }
        do {
            guard let hold else {
                let result = try await ReminderSnapshotBuilder.load(selection: selection, lists: lists, using: service)
                return [ReminderListEntry(date: .now, content: .ready(result.state))]
            }
            let results = try await ReminderSnapshotBuilder.loadHeldAndSettled(
                selection: selection,
                lists: lists,
                heldCompletion: hold.items,
                using: service
            )
            return [
                ReminderListEntry(date: .now, content: .ready(results.held.state)),
                ReminderListEntry(date: hold.until, content: .ready(results.settled.state)),
            ]
        } catch {
            logger.error("위젯 미리알림을 불러오지 못했습니다: \(error.localizedDescription)")
            return [ReminderListEntry(date: .now, content: .failed)]
        }
    }
}
