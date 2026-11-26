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
    @State private var collapsedSections: Set<RemindersViewModel.ReminderDateSection> = []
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
    private static let allListsColor = Color(red: 0.56, green: 0.56, blue: 0.58)

    // MARK: - 헤더 (목록 선택)

    private var selectedColor: Color {
        guard let id = viewModel.selectedListID,
              let cgColor = viewModel.color(forListID: id) else {
            return Self.allListsColor
        }
        return Color(cgColor: cgColor)
    }

    private var selectedTitle: String {
        guard let id = viewModel.selectedListID else { return "전체 보기" }
        return viewModel.lists.first { $0.id == id }?.title ?? "전체 보기"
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

    /// macOS 기본 메뉴 — 바깥 클릭으로 닫기, 키보드 이동, 체크 표시를 시스템이 처리한다
    private var listMenu: some View {
        @Bindable var viewModel = viewModel
        return Menu {
            Picker("목록", selection: $viewModel.selectedListID) {
                Section {
                    listMenuItem(
                        title: "전체 보기",
                        color: Self.allListsColor,
                        count: viewModel.totalRemainingCount
                    )
                    .tag(String?.none)
                }
                Section {
                    ForEach(viewModel.lists) { list in
                        listMenuItem(
                            title: list.title,
                            color: Color(cgColor: list.color),
                            count: viewModel.remainingCountByList[list.id] ?? 0
                        )
                        .tag(Optional(list.id))
                    }
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: MenuBarLayout.iconSpacing) {
                Circle()
                    .fill(selectedColor)
                    .frame(width: 10, height: 10)
                    .frame(width: MenuBarLayout.iconWidth)
                Text(selectedTitle)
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
        .accessibilityLabel("목록 선택, 현재 \(selectedTitle)")
    }

    private func listMenuItem(title: String, color: Color, count: Int) -> some View {
        Label {
            Text(title)
        } icon: {
            // 메뉴 항목 아이콘은 템플릿으로 칠해지므로 색이 유지되는 비트맵 점을 쓴다
            Image(nsImage: Self.colorDot(color))
        }
        .badge(count)
    }

    private static func colorDot(_ color: Color) -> NSImage {
        let nsColor = NSColor(color)
        let image = NSImage(size: NSSize(width: 10, height: 10), flipped: false) { rect in
            nsColor.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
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
                    let isCollapsed = collapsedSections.contains(entry.section)
                    Section {
                        if !isCollapsed {
                            ForEach(entry.items) { item in
                                ReminderRowView(
                                    item: item,
                                    listColor: listColor(for: item),
                                    isInTodaySection: entry.section == .today,
                                    onToggle: { await viewModel.toggleCompletion(of: item) }
                                )
                                Divider().padding(.leading, MenuBarLayout.textLeading)
                            }
                        }
                    } header: {
                        dateSectionHeader(
                            title: entry.section.rawValue,
                            count: entry.remainingCount,
                            isCollapsed: isCollapsed
                        ) {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                if isCollapsed {
                                    collapsedSections.remove(entry.section)
                                } else {
                                    collapsedSections.insert(entry.section)
                                }
                            }
                        }
                    }
                }
            }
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

    private func listColor(for item: ReminderItem) -> Color {
        viewModel.color(forListID: item.listID).map { Color(cgColor: $0) } ?? .secondary
    }

    private func dateSectionHeader(title: String, count: Int, isCollapsed: Bool, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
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
