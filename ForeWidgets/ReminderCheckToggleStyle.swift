//
//  ReminderCheckToggleStyle.swift
//  ForeWidgets
//

import SwiftUI

/// 위젯·실시간 현황의 체크 원 토글 모양 — 기본 미리알림 위젯처럼 회색 테두리 원, 완료하면 목록 색 체크
///
/// 위젯·실시간 현황의 토글은 누르는 순간 시스템이 `isOn`을 먼저 뒤집어 그려 준다.
/// 그래서 앱이 깨어나 저장하기를 기다리지 않고 체크 표시가 바로 바뀐다 (버튼은 인텐트가 끝나야 다시 그려진다)
struct ReminderCheckToggleStyle: ToggleStyle {
    /// 완료했을 때 체크 원 색 (목록 색)
    let checkedColor: Color

    /// 체크 원 지름과 테두리 두께, 원과 제목 사이 (기본 미리알림 위젯 실측)
    static let circleSize: CGFloat = 21
    private static let circleLineWidth: CGFloat = 1.5
    private static let spacing: CGFloat = 11

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Self.spacing) {
            circle(isOn: configuration.isOn)

            configuration.label
                .strikethrough(configuration.isOn)
                .foregroundStyle(configuration.isOn ? .secondary : .primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func circle(isOn: Bool) -> some View {
        if isOn {
            Image(systemName: "checkmark.circle.fill")
                .resizable()
                .foregroundStyle(checkedColor)
                .frame(width: Self.circleSize, height: Self.circleSize)
        } else {
            Circle()
                .strokeBorder(.tertiary, lineWidth: Self.circleLineWidth)
                .frame(width: Self.circleSize, height: Self.circleSize)
        }
    }
}
