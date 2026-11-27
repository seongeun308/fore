//
//  TodayActivityPlaceholder.swift
//  ForeWidgets
//

import Foundation

/// 위젯 갤러리·로딩 중에 보여줄 예시 상태 (릴리스 빌드에서도 필요해 미리보기 데이터와 따로 둔다)
extension TodayActivityAttributes.ContentState {
    static let placeholder: Self = {
        let blue = TodayActivityAttributes.RGBColor(red: 0, green: 0.48, blue: 1)
        let titles = ["물 마시기", "운동 30분", "책 읽기", "메일 확인", "장보기", "방 정리"]
        let items = titles.enumerated().map { index, title in
            TodayActivityAttributes.Item(
                id: "placeholder-\(index)",
                title: title,
                isCompleted: index >= 3,
                dueTime: nil,
                color: blue
            )
        }
        return Self(title: "오늘", accent: blue, isToday: true, items: items, totalCount: 6, completedCount: 3)
    }()
}
