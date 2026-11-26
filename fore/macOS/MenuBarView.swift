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
    @State private var isDropdownOpen = false
    @State private var isHeaderHovered = false
    @State private var isFooterHovered = false
    @State private var collapsedSections: Set<RemindersViewModel.ReminderDateSection> = []

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                headerView
                Divider()
                contentView
                Divider()
                footerView
            }
            .frame(width: MenuBarLayout.width)

            if isDropdownOpen {
                dropdownView
                    .padding(.top, headerHeight)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(width: MenuBarLayout.width)
        .animation(.easeInOut(duration: 0.15), value: isDropdownOpen)
        .task { await viewModel.initialize() }
        .task {
            // 자정이 지나면 '오늘' 섹션과 완료 항목 노출 기준을 다시 계산
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                viewModel.refreshForNewDay()
            }
        }
        .alert(
            "오류",
            isPresented: Binding(
                get: { viewModel.error != nil },
                set: { if !$0 { viewModel.dismissError() } }
            )
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
    }

    private let headerHeight: CGFloat = 44
    private static let allListsColor = Color(red: 0.56, green: 0.56, blue: 0.58)

    // MARK: - 헤더 (목록 선택 트리거)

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
        Button {
            if viewModel.authorizationStatus == .authorized, !viewModel.lists.isEmpty {
                isDropdownOpen.toggle()
            }
        } label: {
            HStack(spacing: 0) {
                HStack(spacing: MenuBarLayout.iconSpacing) {
                    Circle()
                        .fill(selectedColor)
                        .frame(width: 10, height: 10)
                        .frame(width: MenuBarLayout.iconWidth)
                    Text(selectedTitle)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isDropdownOpen ? 180 : 0))
                        .padding(.leading, -4)
                }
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
            .background(isHeaderHovered ? Color.primary.opacity(0.04) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHeaderHovered = $0 }
    }

    // MARK: - 드롭다운 패널

    /// 드롭다운은 좌우로 8pt 들어가 있으므로 안쪽 여백을 그만큼 줄여 정렬선을 맞춘다
    private static let dropdownInset: CGFloat = 8

    private var dropdownView: some View {
        VStack(spacing: 0) {
            HStack {
                Text("목록 선택")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Button("닫기") { isDropdownOpen = false }
                    .font(.subheadline)
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, MenuBarLayout.horizontalPadding - Self.dropdownInset)
            .padding(.vertical, 10)

            Divider()

            dropdownItem(
                id: nil,
                color: Self.allListsColor,
                title: "전체 보기",
                count: viewModel.totalRemainingCount
            )

            Divider()

            ForEach(viewModel.lists) { list in
                dropdownItem(
                    id: list.id,
                    color: Color(cgColor: list.color),
                    title: list.title,
                    count: viewModel.remainingCountByList[list.id] ?? 0
                )
            }
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
        .padding(.horizontal, Self.dropdownInset)
    }

    private func dropdownItem(id: String?, color: Color, title: String, count: Int) -> some View {
        let isSelected = viewModel.selectedListID == id
        return Button {
            viewModel.selectedListID = id
            isDropdownOpen = false
        } label: {
            HStack(spacing: MenuBarLayout.iconSpacing) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .frame(width: MenuBarLayout.iconWidth)
                Text(title)
                    .font(.callout)
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(count)")
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .opacity(isSelected ? 1 : 0)
                    .frame(width: 16)
            }
            .padding(.horizontal, MenuBarLayout.horizontalPadding - Self.dropdownInset)
            .padding(.vertical, 9)
            .background(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
        }
        .frame(maxHeight: 400)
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
