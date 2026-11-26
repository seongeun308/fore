//
//  MenuBarLayout.swift
//  fore
//

#if os(macOS)
import CoreGraphics

/// 메뉴바 팝오버 전체에서 공유하는 레이아웃 수치 — 왼쪽 정렬선을 하나로 맞춘다
enum MenuBarLayout {
    /// 팝오버 너비
    static let width: CGFloat = 320
    /// 모든 행·헤더·푸터의 좌우 여백
    static let horizontalPadding: CGFloat = 16
    /// 행 앞 아이콘(체크 원, 목록 점) 자리 너비
    static let iconWidth: CGFloat = 18
    /// 아이콘과 텍스트 사이 간격
    static let iconSpacing: CGFloat = 10
    /// 텍스트가 시작하는 x 위치 — 행 구분선도 여기서 시작한다
    static let textLeading: CGFloat = horizontalPadding + iconWidth + iconSpacing
}
#endif
