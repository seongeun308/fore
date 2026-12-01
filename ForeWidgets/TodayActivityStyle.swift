//
//  TodayActivityStyle.swift
//  ForeWidgets
//

import SwiftUI
import UIKit

/// Live Activity·위젯 공통 색 — 다 끝냈을 때도 목록 색을 그대로 쓴다 (초록으로 바꾸지 않음)
enum TodayActivityStyle {
    /// 머리글의 목록 이름과 진행 개수(3/6)에 같이 쓰는 글꼴 — 한 줄에서 같은 크기로 나란히 보이게 한다
    /// 크기는 15pt(subheadline), 모양은 기본 미리알림 위젯의 목록 이름·개수와 같은 SF Pro Rounded Bold
    /// (실기기 스크린샷에서 획 두께가 x높이의 약 25% — Bold)
    static let headerFont: Font = .system(.subheadline, design: .rounded).bold()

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

    /// 진행 막대·완료 수 색 — 다 끝내도 목록 색 그대로 (미리알림 앱처럼 목록 색으로 통일)
    static func progressTint(for state: TodayActivityAttributes.ContentState) -> Color {
        accent(for: state)
    }
}

extension Color {
    init(_ rgb: TodayActivityAttributes.RGBColor) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
