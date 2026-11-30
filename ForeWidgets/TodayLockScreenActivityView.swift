//
//  TodayLockScreenActivityView.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

/// 잠금화면 실시간 현황 — 기기의 라이트·다크 모드에 맞춘 배경과 글자색으로 카드를 그린다
///
/// 잠금화면은 시스템 설정과 상관없이 현황을 어두운 모드로 그려, 앱이 상태에 담아 보낸
/// 기기 설정(`isDarkAppearance`)으로 색 모드를 맞춘다. 값이 없으면 시스템이 정한 대로 둔다
struct TodayLockScreenActivityView: View {
    let state: TodayActivityAttributes.ContentState
    let isStale: Bool

    @Environment(\.colorScheme) private var systemColorScheme

    private var colorScheme: ColorScheme {
        guard let isDark = state.isDarkAppearance else { return systemColorScheme }
        return isDark ? .dark : .light
    }

    var body: some View {
        TodayLockScreenView(state: state, isStale: isStale)
            .environment(\.colorScheme, colorScheme)
            .activityBackgroundTint(colorScheme == .dark ? Color.black : Color.white)
            .activitySystemActionForegroundColor(colorScheme == .dark ? Color.white : Color.black)
    }
}

// 미리보기 데이터는 DEBUG에서만 있어 Release 빌드에서 빠지도록 감싼다
#if DEBUG
#Preview("잠금화면 라이트", as: .content, using: TodayActivityAttributes()) {
    TodayLiveActivity()
} contentStates: {
    var light = TodayActivityAttributes.ContentState.previewInProgress
    light.isDarkAppearance = false
    var dark = TodayActivityAttributes.ContentState.previewInProgress
    dark.isDarkAppearance = true
    return [light, dark]
}
#endif
