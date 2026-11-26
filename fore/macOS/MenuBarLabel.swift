//
//  MenuBarLabel.swift
//  fore
//

#if os(macOS)
import SwiftUI

/// 메뉴바 아이콘 — 오늘까지 해야 할 일이 남아 있으면 개수를 함께 보여준다
/// 팝오버를 열지 않아도 할 일을 '앞에 꺼내놓는' 포어의 핵심 표면
struct MenuBarLabel: View {
    let count: Int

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
            .accessibilityLabel("포어, 오늘 할 일 \(count)개")
        } else {
            Image(systemName: "checkmark.circle")
                .accessibilityLabel("포어, 오늘 할 일 없음")
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        MenuBarLabel(count: 3)
        MenuBarLabel(count: 0)
    }
    .padding()
}
#endif
