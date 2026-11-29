//
//  ReminderListEntry.swift
//  ForeWidgets
//

import WidgetKit

/// 위젯 타임라인 항목 한 개
struct ReminderListEntry: TimelineEntry {
    enum Content {
        case ready(TodayActivityAttributes.ContentState)
        /// 위젯에서 고른 목록을 찾을 수 없음 (이름이 바뀌었거나 삭제됨) — 저장된 이름
        case listMissing(String)
        /// 포어 앱에서 미리알림 접근을 아직 허용하지 않음
        case noAccess
        /// 미리알림을 읽지 못함
        case failed
    }

    let date: Date
    let content: Content
}
