//
//  ForeShortcuts.swift
//  fore
//
//  단축어 앱·Spotlight에 따로 설정하지 않아도 보이는 포어 동작
//

#if os(iOS)
import AppIntents

/// nonisolated: 기본 격리(MainActor)를 따르면 프로토콜 준수도 메인 액터에 묶여,
/// 시스템이 다른 스레드에서 이 타입을 찾을 때 "AppShortcutsProvider를 찾을 수 없음"으로 실패한다
nonisolated struct ForeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RefreshStatusIntent(),
            phrases: [
                "\(.applicationName) 현황 새로고침",
                "\(.applicationName) 새로고침",
            ],
            shortTitle: "현황 새로고침",
            systemImageName: "arrow.clockwise"
        )
    }
}
#endif
