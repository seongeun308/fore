//
//  TodayActivityStyle.swift
//  ForeWidgets
//

import SwiftUI

/// Live Activity 공통 색 — 표시 중인 목록의 색을 따르고, 다 끝내면 초록
enum TodayActivityStyle {
    static let done = Color.green

    /// 머리글의 목록 이름과 진행 개수(3/6)에 같이 쓰는 글꼴 — 한 줄에서 같은 크기로 나란히 보이게 한다
    /// 기본 미리알림 위젯의 목록 이름과 같은 크기(15pt, semibold)
    static let headerFont: Font = .subheadline.weight(.semibold)

    /// 목록 색
    static func accent(for state: TodayActivityAttributes.ContentState) -> Color {
        Color(state.accent)
    }

    /// 진행 막대·완료 수 색 — 다 끝내면 초록으로 바뀐다
    static func progressTint(for state: TodayActivityAttributes.ContentState) -> Color {
        state.isAllDone ? done : accent(for: state)
    }
}

extension Color {
    init(_ rgb: TodayActivityAttributes.RGBColor) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
