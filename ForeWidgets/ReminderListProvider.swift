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

    /// 다른 기기·미리알림 앱에서 바뀐 내용을 반영하려고 주기적으로 다시 읽는다
    /// iOS의 하루 갱신 한도(약 40~70회) 안에 들도록 30분 — 포어에서 바꾼 내용은 앱이 따로 다시 그리게 한다
    private static let refreshInterval: TimeInterval = 30 * 60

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
        let entry = await makeEntry(for: configuration)
        // 자정이 지나면 '오늘' 기준과 완료 항목 노출이 바뀌므로 그 전에 한 번은 다시 읽는다
        let calendar = Calendar.current
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now))!
        let next = min(Date.now.addingTimeInterval(Self.refreshInterval), tomorrowStart)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func makeEntry(for configuration: SelectReminderListIntent) async -> ReminderListEntry {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else {
            return ReminderListEntry(date: .now, content: .noAccess)
        }
        // 저장소 하나로 목록을 한 번만 읽어, 목록 찾기와 미리알림 읽기에 함께 쓴다
        let service = EventKitService()
        let lists = await service.fetchAllLists()
        guard let selection = ReminderListOptionsProvider.selection(for: configuration.list, lists: lists) else {
            return ReminderListEntry(date: .now, content: .listMissing(configuration.list ?? ""))
        }
        do {
            let result = try await ReminderSnapshotBuilder.load(selection: selection, lists: lists, using: service)
            return ReminderListEntry(date: .now, content: .ready(result.state))
        } catch {
            logger.error("위젯 미리알림을 불러오지 못했습니다: \(error.localizedDescription)")
            return ReminderListEntry(date: .now, content: .failed)
        }
    }
}
