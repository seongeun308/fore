//
//  TodayActivityAttributes.swift
//  fore
//
//  앱과 위젯 확장이 함께 쓰는 '오늘 할 일' Live Activity 데이터 정의
//

#if os(iOS)
import ActivityKit
import Foundation

/// 잠금화면·다이내믹 아일랜드에 띄우는 미리알림 현황 (기본: 오늘, 앱에서 목록을 바꿀 수 있다)
/// 표시할 목록이 실행 중에 바뀔 수 있어 속성은 비어 있고, 바뀌는 내용은 모두 `ContentState`에 담는다
nonisolated struct TodayActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        /// 목록 이름 (예: 오늘, 장보기)
        var title: String
        /// 목록 색 — 머리글 목록 이름과 진행 막대에 쓴다
        var accent: RGBColor
        /// '오늘' 스마트 목록인지 — 자정이 지나도 갱신되지 못하면 '어제'로 표시한다
        var isToday: Bool
        /// 화면에 그릴 항목 (최대 `maxVisibleItems`개, 미완료 먼저)
        var items: [Item]
        /// 표시 대상 전체 수 (화면에 다 못 그린 항목 포함)
        var totalCount: Int
        /// 그중 완료한 수
        var completedCount: Int
        /// 기기의 다크 모드 여부 — 잠금화면은 시스템 설정과 상관없이 어둡게 그려져, 앱이 알려준 값으로 맞춘다.
        /// 이전 버전에서 시작한 현황에는 값이 없을 수 있어 옵셔널 (없으면 시스템이 정한 대로)
        var isDarkAppearance: Bool? = nil

        var remainingCount: Int { totalCount - completedCount }
        /// 화면에 다 못 그린 항목 수
        var hiddenCount: Int { max(totalCount - items.count, 0) }
        var progress: Double { totalCount == 0 ? 0 : Double(completedCount) / Double(totalCount) }
        var isAllDone: Bool { totalCount > 0 && remainingCount == 0 }
        /// 보여줄 할 일이 하나도 없는지 (오늘 완료한 항목도 없음)
        var isEmpty: Bool { totalCount == 0 }
    }

    /// 항목 하나 — Live Activity 데이터는 4KB 제한이 있어 필요한 값만 담는다
    nonisolated struct Item: Codable, Hashable, Identifiable {
        var id: String
        var title: String
        var isCompleted: Bool
        /// 시간이 지정된 항목만 값이 있다
        var dueTime: Date?
        /// 목록 색 (sRGB)
        var color: RGBColor
    }

    nonisolated struct RGBColor: Codable, Hashable {
        var red: Double
        var green: Double
        var blue: Double
    }

    /// 잠금화면에 2열 × 3행으로 그릴 수 있는 최대 개수
    static let maxVisibleItems = 6
    /// 제목 최대 길이 — 데이터 크기 제한을 넘지 않도록 자른다
    static let maxTitleLength = 60
}
#endif
