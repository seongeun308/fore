//
//  TodayActivityPreviewData.swift
//  ForeWidgets
//

#if DEBUG
import Foundation

/// 미리보기 전용 샘플 상태
extension TodayActivityAttributes.ContentState {
    private typealias Item = TodayActivityAttributes.Item

    private static let red = TodayActivityAttributes.RGBColor(red: 1, green: 0.23, blue: 0.19)
    private static let blue = TodayActivityAttributes.RGBColor(red: 0, green: 0.48, blue: 1)
    private static let green = TodayActivityAttributes.RGBColor(red: 0.2, green: 0.78, blue: 0.35)

    private static let sampleItems: [Item] = [
        Item(id: "1", title: "비타민 챙겨 먹기", isCompleted: false, dueTime: nil, color: blue),
        Item(id: "2", title: "알고리즘 한 문제", isCompleted: false, dueTime: .now.addingTimeInterval(3600), color: red),
        Item(id: "3", title: "SwiftUI 문서 읽기", isCompleted: false, dueTime: nil, color: red),
        Item(id: "4", title: "유산균", isCompleted: true, dueTime: nil, color: blue),
        Item(id: "5", title: "빨래 개기", isCompleted: true, dueTime: nil, color: green),
        Item(id: "6", title: "방 청소", isCompleted: true, dueTime: nil, color: green),
    ]

    private static func today(items: [Item], totalCount: Int, completedCount: Int) -> Self {
        Self(title: "오늘", accent: blue, isToday: true,
             items: items, totalCount: totalCount, completedCount: completedCount)
    }

    static let previewInProgress = today(items: sampleItems, totalCount: 6, completedCount: 3)

    static let previewFew = today(items: Array(sampleItems.prefix(2)), totalCount: 2, completedCount: 0)

    static let previewOverflow = today(items: sampleItems, totalCount: 9, completedCount: 3)

    /// 일반 목록 — 머리글 목록 이름이 목록 색으로 칠해진다
    static let previewCustomList = Self(
        title: "루틴", accent: green, isToday: false,
        items: sampleItems.filter { $0.color == green }, totalCount: 2, completedCount: 2
    )

    /// 할 일이 없을 때 — 현황은 내리지 않고 안내를 띄운다
    static let previewEmpty = today(items: [], totalCount: 0, completedCount: 0)

    static let previewAllDone = today(
        items: sampleItems.map { item in
            var item = item
            item.isCompleted = true
            return item
        },
        totalCount: 6,
        completedCount: 6
    )
}
#endif
