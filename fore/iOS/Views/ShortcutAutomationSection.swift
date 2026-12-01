//
//  ShortcutAutomationSection.swift
//  fore
//

#if os(iOS)
import SwiftUI

/// 설정 화면의 '미리 알림과 바로 맞추기' — 단축어 자동화를 만드는 방법을 안내한다.
/// 포어가 잠든 동안엔 iOS가 미리알림 변경을 알려주지 않아, 미리 알림 앱을 닫을 때 다시 읽게 한다
struct ShortcutAutomationSection: View {
    @Environment(\.openURL) private var openURL

    private static let shortcutsURL = URL(string: "shortcuts://")!

    private static let steps: [String] = [
        "단축어 앱의 '자동화'에서 + 를 눌러요.",
        "'앱'을 고르고 앱은 '미리 알림', '닫혀 있음'만 켠 뒤 '즉시 실행'을 골라요.",
        "동작에서 '포어 현황 새로고침'을 추가해요.",
    ]

    var body: some View {
        Section {
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                Label {
                    Text(step)
                        .font(.subheadline)
                } icon: {
                    Image(systemName: "\(index + 1).circle.fill")
                        .foregroundStyle(.tint)
                }
            }
            Button {
                openURL(Self.shortcutsURL)
            } label: {
                Label("단축어 앱 열기", systemImage: "arrow.up.forward.app")
            }
        } header: {
            Text("미리 알림과 바로 맞추기")
        } footer: {
            Text("포어가 닫혀 있으면 iOS가 미리 알림 변경을 알려주지 않아요. 이 자동화를 만들면 미리 알림 앱에서 체크하고 나오는 순간 잠금화면과 위젯이 맞춰져요. 미리 알림 위젯이나 다른 기기에서 바꾼 내용은 위젯이 5분마다 다시 읽거나 포어를 열 때 맞춰져요.")
        }
    }
}

#Preview {
    List {
        ShortcutAutomationSection()
    }
}
#endif
