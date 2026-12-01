//
//  MenuBarView.swift
//  fore
//
//  Created by 김성은 on 3/19/26.
//

#if os(macOS)
import SwiftUI

/// 메뉴바 팝오버의 루트 뷰
struct MenuBarView: View {
    @Environment(RemindersViewModel.self) private var viewModel
    @State private var isHeaderHovered = false
    @State private var isFooterHovered = false
    @State private var collapsedSections: Set<String> = []
    /// 목록 내용의 실제 높이 — 스크롤 영역 높이를 정하는 데 쓴다
    @State private var listContentHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            if let error = viewModel.error {
                errorBanner(message: error.localizedDescription)
                Divider()
            }
            contentView
            Divider()
            footerView
        }
        .frame(width: MenuBarLayout.width)
        .animation(.easeInOut(duration: 0.15), value: viewModel.error != nil)
        // 앱 시작 시 이미 초기화된다. 권한이 없던 경우에만 열 때마다 다시 확인한다
        .task { await viewModel.initialize() }
    }

    private let headerHeight: CGFloat = 44
    /// 목록이 이보다 길면 스크롤된다
    private static let maxListHeight: CGFloat = 400
    // MARK: - 헤더 (목록 선택)

    private var selectedColor: Color {
        Color(cgColor: viewModel.selectionColor)
    }

    private var headerView: some View {
        HStack(spacing: 0) {
            listMenu
            Spacer()
            // 남은(미완료) 개수만 표시
            if viewModel.authorizationStatus == .authorized, viewModel.remainingCount > 0 {
                Text("\(viewModel.remainingCount)")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(selectedColor)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, MenuBarLayout.horizontalPadding)
        .frame(height: headerHeight)
    }

    /// 선택 아이콘 — 스마트 목록은 색 원 안의 심볼, 일반 목록은 색 점
    @ViewBuilder
    private var selectionIcon: some View {
        switch viewModel.selection {
        case .smart(let smartList):
            Image(systemName: smartList.symbolName)
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, Color(cgColor: smartList.color))
                .font(.system(size: 17))
        case .custom:
            Image(systemName: CustomSmartList.symbolName)
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, selectedColor)
                .font(.system(size: 17))
        case .list:
            Circle()
                .fill(selectedColor)
                .frame(width: 10, height: 10)
                .frame(width: MenuBarLayout.iconWidth)
        }
    }

    /// macOS 기본 메뉴 — 바깥 클릭으로 닫기, 키보드 이동, 체크 표시를 시스템이 처리한다
    /// 위에는 포어가 계산하는 스마트 목록, 아래에는 계정별 실제 목록
    private var listMenu: some View {
        @Bindable var viewModel = viewModel
        return Menu {
            Picker("목록", selection: $viewModel.selection) {
                Section {
                    ForEach(SmartList.allCases) { smartList in
                        listMenuItem(
                            title: smartList.title,
                            icon: Self.smartListIcon(smartList),
                            count: viewModel.remainingCountBySmartList[smartList] ?? 0
                        )
                        .tag(ListSelection.smart(smartList))
                    }
                }
                // 포어에서 만든 사용자 스마트 목록 (아이폰 설정 화면에서 만든다 — 기기마다 따로 저장)
                if !viewModel.customSmartLists.isEmpty {
                    Section {
                        ForEach(viewModel.customSmartLists) { custom in
                            listMenuItem(
                                title: custom.name,
                                icon: Self.symbolIcon(CustomSmartList.symbolName, color: custom.color.cgColor, title: custom.name),
                                count: viewModel.remainingCountByCustomList[custom.id] ?? 0
                            )
                            .tag(ListSelection.custom(id: custom.id))
                        }
                    }
                }
                ForEach(viewModel.listGroups) { group in
                    Section(group.sourceTitle) {
                        ForEach(group.lists) { list in
                            listMenuItem(
                                title: list.title,
                                icon: Self.colorDot(list.color),
                                count: viewModel.remainingCountByList[list.id] ?? 0
                            )
                            .tag(ListSelection.list(id: list.id))
                        }
                    }
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: MenuBarLayout.iconSpacing) {
                selectionIcon
                    .frame(width: MenuBarLayout.iconWidth)
                Text(viewModel.selectionTitle)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, -4)
            }
            .padding(.vertical, 4)
            .padding(.trailing, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHeaderHovered ? Color.primary.opacity(0.06) : Color.clear)
                    .padding(.leading, -4)
            )
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .onHover { isHeaderHovered = $0 }
        .disabled(viewModel.authorizationStatus != .authorized || viewModel.lists.isEmpty)
        .accessibilityLabel("목록 선택, 현재 \(viewModel.selectionTitle)")
    }

    private func listMenuItem(title: String, icon: NSImage, count: Int) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(nsImage: icon)
        }
        .badge(count)
    }

    // 메뉴 항목 아이콘은 템플릿으로 칠해지므로, 색이 유지되는 비트맵(isTemplate = false)으로 그린다

    private static func colorDot(_ color: CGColor) -> NSImage {
        let nsColor = NSColor(cgColor: color) ?? .gray
        // 스마트 목록 아이콘(13pt 심볼 = 15pt 캔버스)과 같은 크기로 맞춰 가운데 정렬선을 공유한다
        let image = NSImage(size: NSSize(width: 15, height: 15), flipped: false) { rect in
            nsColor.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 3.5, dy: 3.5)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func smartListIcon(_ smartList: SmartList) -> NSImage {
        symbolIcon(smartList.symbolName, color: smartList.color, title: smartList.title)
    }

    /// 색 원 안에 흰 심볼 — 스마트 목록·사용자 스마트 목록 메뉴 아이콘
    private static func symbolIcon(_ symbolName: String, color: CGColor, title: String) -> NSImage {
        let fill = NSColor(cgColor: color) ?? .gray
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white, fill]))
        guard let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: title)?
            .withSymbolConfiguration(config) else {
            return colorDot(color)
        }
        image.isTemplate = false
        return image
    }

    // MARK: - 오류 배너

    /// 메뉴바 창 위에 모달 알림창을 띄우지 않고 목록 위에 한 줄로 알린다
    private func errorBanner(message: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MenuBarLayout.iconSpacing) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundStyle(.orange)
                .frame(width: MenuBarLayout.iconWidth)
            Text(message)
                .font(.caption)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                viewModel.dismissError()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 16, height: 16)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("오류 닫기")
        }
        .padding(.horizontal, MenuBarLayout.horizontalPadding)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.12))
        .transition(.opacity)
    }

    // MARK: - 컨텐츠

    private var contentView: some View {
        Group {
            switch viewModel.authorizationStatus {
            case .denied:
                permissionDeniedView
            case .notDetermined:
                loadingView
            case .authorized:
                if viewModel.lists.isEmpty {
                    emptyStateView
                } else if !viewModel.hasVisibleReminders {
                    allDoneView
                } else {
                    reminderListView
                }
            }
        }
    }

    // MARK: - 미리알림 목록

    private var reminderListView: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                ForEach(viewModel.sectionedReminders) { entry in
                    let isCollapsed = collapsedSections.contains(entry.id)
                    Section {
                        if !isCollapsed {
                            ForEach(entry.items) { item in
                                ReminderRowView(
                                    item: item,
                                    listColor: listColor(for: item),
                                    isInTodaySection: entry.isTodaySection,
                                    onToggle: { await viewModel.toggleCompletion(of: item) }
                                )
                                // 맨 마지막 항목은 바로 아래 '미리알림 앱 열기' 위 구분선과 겹쳐 두 줄로 보여 그리지 않는다
                                if item.id != lastRowID {
                                    Divider().padding(.leading, MenuBarLayout.textLeading)
                                }
                            }
                        }
                    } header: {
                        // 일반 목록 하나를 볼 때는 구역이 하나라 헤더를 그리지 않는다
                        if entry.showsHeader {
                            sectionHeader(
                                title: entry.title,
                                color: entry.color,
                                count: entry.remainingCount,
                                isCollapsed: isCollapsed
                            ) {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    if isCollapsed {
                                        collapsedSections.remove(entry.id)
                                    } else {
                                        collapsedSections.insert(entry.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            // 체크한 항목이 잠시 뒤 아래로(해제하면 원래 자리로) 옮겨질 때 미리알림 앱처럼 부드럽게 미끄러지게 한다
            .animation(.spring(response: 0.4, dampingFraction: 0.86), value: rowOrder)
            // ScrollView는 자체 높이가 없어 메뉴바 창이 0으로 줄어든다.
            // 내용 높이를 재서 그만큼(최대 maxListHeight) 높이를 준다
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                listContentHeight = height
            }
        }
        .frame(height: min(listContentHeight, Self.maxListHeight))
    }

    /// 화면에 보이는 항목 순서 — 순서가 바뀔 때만 움직인다 (체크 표시 자체는 바로 바뀐다)
    private var rowOrder: [String] {
        viewModel.sectionedReminders.flatMap { section in
            section.items.map(\.id)
        }
    }

    /// 목록 맨 아래에 보이는 항목 — 마지막 구역이 접혀 있으면 nil (헤더가 맨 아래라 항목 구분선이 닿지 않는다)
    private var lastRowID: String? {
        guard let last = viewModel.sectionedReminders.last,
              !collapsedSections.contains(last.id) else { return nil }
        return last.items.last?.id
    }

    /// 체크 원 색 — 스마트 목록(오늘·예정·중요, 사용자 스마트 목록)은 미리알림 앱처럼 그 목록 색 하나로 통일한다.
    /// '전체'는 목록별 구역으로 나뉘어 있어 항목이 속한 목록 색을 쓴다
    private func listColor(for item: ReminderItem) -> Color {
        switch viewModel.selection {
        case .smart(let smartList) where smartList != .all:
            return Color(cgColor: viewModel.selectionColor)
        case .custom:
            return Color(cgColor: viewModel.selectionColor)
        case .smart, .list:
            return viewModel.color(forListID: item.listID).map { Color(cgColor: $0) } ?? .secondary
        }
    }

    /// 구역 헤더 — 날짜 구역은 제목만, 목록 구역('전체')은 목록 색 점 + 목록 이름
    private func sectionHeader(title: String, color: CGColor?, count: Int, isCollapsed: Bool, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                if let color {
                    Circle()
                        .fill(Color(cgColor: color))
                        .frame(width: 7, height: 7)
                }
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
                // 남은 개수 (모두 완료한 섹션은 숨김)
                if count > 0 {
                    Text("\(count)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isCollapsed ? 0 : 90))
            }
            .padding(.horizontal, MenuBarLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 4)
            // 고정 헤더가 스크롤되는 내용을 가리도록 하되, 팝오버 재질과 어울리게 반투명 바 재질 사용
            .background(.bar)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var loadingView: some View {
        ProgressView()
            .frame(maxWidth: .infinity)
            .padding(24)
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.circle")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text("미리알림 접근 권한이 필요합니다")
                .font(.callout)
                .multilineTextAlignment(.center)
            Button("시스템 설정 열기") {
                NSWorkspace.shared.open(
                    URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders")!
                )
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
    }

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text("미리알림이 없습니다")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
    }

    /// 목록은 있지만 남은(또는 오늘 완료한) 미리알림이 없을 때
    private var allDoneView: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 36))
                .foregroundStyle(selectedColor)
            Text("모두 끝냈어요")
                .font(.callout)
                .fontWeight(.semibold)
            Text("새 미리알림은 미리알림 앱에서 추가할 수 있어요")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
    }

    // MARK: - 푸터

    /// 부차적인 동작이므로 목록보다 눈에 덜 띄는 텍스트 행으로 둔다
    private var footerView: some View {
        Button {
            NSWorkspace.shared.open(
                URL(fileURLWithPath: "/System/Applications/Reminders.app")
            )
        } label: {
            HStack(spacing: 4) {
                Text("미리알림 앱 열기")
                    .font(.subheadline)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(isFooterHovered ? .primary : .secondary)
            .padding(.horizontal, MenuBarLayout.horizontalPadding)
            .padding(.vertical, 10)
            .background(isFooterHovered ? Color.primary.opacity(0.04) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isFooterHovered = $0 }
    }
}

#Preview {
    MenuBarView()
        .environment(RemindersViewModel())
}
#endif
