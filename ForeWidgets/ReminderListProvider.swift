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

    /// 다른 기기·미리알림 앱에서 바뀐 내용을 반영하려고 주기적으로 다시 읽는다 (실제 간격은 iOS가 조절)
    private static let refreshInterval: TimeInterval = 15 * 60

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
        do {
            let result = try await ReminderSnapshotBuilder.load(
                selection: await configuration.selection(),
                using: EventKitService()
            )
            return ReminderListEntry(date: .now, content: .ready(result.state))
        } catch {
            logger.error("위젯 미리알림을 불러오지 못했습니다: \(error.localizedDescription)")
            return ReminderListEntry(date: .now, content: .failed)
        }
    }
}
