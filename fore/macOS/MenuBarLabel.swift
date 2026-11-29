//
//  MenuBarLabel.swift
//  fore
//

#if os(macOS)
import SwiftUI

/// 메뉴바 아이콘 — 지금 고른 목록에 남은 할 일이 있으면 개수를 함께 보여준다
/// 팝오버를 열지 않아도 할 일을 '앞에 꺼내놓는' 포어의 핵심 표면
struct MenuBarLabel: View {
    let count: Int
    /// 개수의 기준이 되는 목록 이름 (손쉬운 사용 설명용)
    let listTitle: String

    var body: some View {
        if count > 0 {
            // 메뉴바는 템플릿 렌더링이라 색은 시스템이 정한다 — 모양과 숫자만 둔다
            Label {
                Text("\(count)")
                    .monospacedDigit()
            } icon: {
                Image(systemName: "checklist")
            }
            .labelStyle(.titleAndIcon)
            .accessibilityLabel("포어, \(listTitle) 남은 할 일 \(count)개")
        } else {
            Image(systemName: "checkmark.circle")
                .accessibilityLabel("포어, \(listTitle) 남은 할 일 없음")
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        MenuBarLabel(count: 3, listTitle: "오늘")
        MenuBarLabel(count: 0, listTitle: "장보기")
    }
    .padding()
}
#endif
