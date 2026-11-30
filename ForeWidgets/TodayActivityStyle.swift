//
//  TodayActivityStyle.swift
//  ForeWidgets
//

import SwiftUI
import UIKit

/// Live Activity 공통 색 — 표시 중인 목록의 색을 따르고, 다 끝내면 초록
enum TodayActivityStyle {
    static let done = Color.green

    /// 머리글의 목록 이름과 진행 개수(3/6)에 같이 쓰는 글꼴 — 한 줄에서 같은 크기로 나란히 보이게 한다
    /// 기본 미리알림 위젯의 목록 이름과 같은 크기(15pt, semibold)
    static let headerFont: Font = .subheadline.weight(.semibold)

    /// 홈 화면 위젯 배경 — 기본 미리알림 위젯과 같이 라이트는 흰색, 다크는 검정
    /// 시스템 배경(`systemBackground`)은 위젯에서 다크일 때 어두운 회색(#1C1C1E)이라,
    /// 실기기(iOS 27)에서 검정에 가까운 미리알림 위젯보다 밝게 보였다. 위의 밝기 그라데이션은 시스템이 덧입힌다
    static let widgetBackground = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .black : .white
    })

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
