//
//  MenuBarContextMenu.swift
//  fore
//
//  메뉴바 아이콘 우클릭(또는 control-클릭) 메뉴 — '포어 종료'
//  MenuBarExtra(.window)는 우클릭 메뉴를 지원하지 않아, 아이콘에 오는 우클릭을 가로채 직접 띄운다
//

#if os(macOS)
import AppKit

@MainActor
final class MenuBarContextMenu {
    static let shared = MenuBarContextMenu()

    private var monitor: Any?

    private lazy var menu: NSMenu = {
        let menu = NSMenu()
        let quit = NSMenuItem(
            title: String(localized: "포어 종료"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quit)
        return menu
    }()

    private init() {}

    /// 앱 시작 시 한 번 호출 — 여러 번 불러도 모니터는 하나만 단다
    func install() {
        guard monitor == nil else { return }
        // 로컬 모니터는 메인 스레드에서 불린다
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self] event in
            self?.handle(event) ?? event
        }
    }

    /// 메뉴바 아이콘에 온 우클릭이면 메뉴를 띄우고 이벤트를 삼킨다 (팝오버가 열리지 않게)
    private func handle(_ event: NSEvent) -> NSEvent? {
        let isContextClick = event.type == .rightMouseDown
            || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
        guard isContextClick,
              let window = event.window,
              window.className == "NSStatusBarWindow",
              let view = window.contentView
        else { return event }

        menu.items.forEach { $0.target = NSApp }
        NSMenu.popUpContextMenu(menu, with: event, for: view)
        return nil
    }
}
#endif
