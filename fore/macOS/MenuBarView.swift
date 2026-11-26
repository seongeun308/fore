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
    @State private var collapsedSections: Set<String> = []
    @State private var isAddingReminder = false

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                headerView
                Divider()
                contentView
                Divider()
                footerView
            }
            .frame(width: 320)

            if isDropdownOpen {
                dropdownView
                    .padding(.top, headerHeight)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(width: 320)
        .animation(.easeInOut(duration: 0.15), value: isDropdownOpen)
        .task { await viewModel.initialize() }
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

    // MARK: - 헤더 (목록 선택 트리거)

    private var selectedColor: Color {
        guard let id = viewModel.selectedListID,
              let list = viewModel.lists.first(where: { $0.id == id }) else {
            return Color(red: 0.56, green: 0.56, blue: 0.58)
        }
        return Color(cgColor: list.color)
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
                HStack(spacing: 6) {
                    Circle()
                        .fill(selectedColor)
                        .frame(width: 10, height: 10)
                    Text(selectedTitle)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isDropdownOpen ? 180 : 0))
                }
                Spacer()
                if viewModel.authorizationStatus == .authorized {
                    if viewModel.totalFilteredCount > 0 {
                        Text("\(viewModel.totalFilteredCount)")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(selectedColor)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 14)
            .frame(height: headerHeight)
            .background(isHeaderHovered ? Color.primary.opacity(0.04) : Color.clear)
        }
        .buttonStyle(.plain)
        .onHover { isHeaderHovered = $0 }
    }

    // MARK: - 드롭다운 패널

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
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider().padding(.horizontal, 14)

            dropdownItem(
                id: nil,
                color: Color(red: 0.56, green: 0.56, blue: 0.58),
                title: "전체 보기",
                count: viewModel.lists.reduce(0) { $0 + viewModel.count(for: $1) }
            )

            Divider().padding(.horizontal, 14).padding(.vertical, 2)

            ForEach(viewModel.lists) { list in
                dropdownItem(
                    id: list.id,
                    color: Color(cgColor: list.color),
                    title: list.title,
                    count: viewModel.count(for: list)
                )
            }
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
        .padding(.horizontal, 8)
    }

    private func dropdownItem(id: String?, color: Color, title: String, count: Int) -> some View {
        let isSelected = viewModel.selectedListID == id
        return Button {
            viewModel.selectedListID = id
            isDropdownOpen = false
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(title)
                    .font(.callout)
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(count)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .opacity(isSelected ? 1 : 0)
                    .frame(width: 16)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(isSelected ? Color.accentColor.opacity(0.05) : Color.clear)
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
                ForEach(viewModel.sectionedReminders, id: \.section.rawValue) { entry in
                    let sectionKey = entry.section.rawValue
                    let isCollapsed = collapsedSections.contains(sectionKey)
                    Section {
                        if !isCollapsed {
                            ForEach(entry.items) { item in
                                let listColor: Color = {
                                    let lid = item.listID
                                    if let list = viewModel.lists.first(where: { $0.id == lid }) {
                                        return Color(cgColor: list.color)
                                    }
                                    return .secondary
                                }()
                                ReminderRowView(
                                    item: item,
                                    listColor: listColor,
                                    isInTodaySection: entry.section == .today,
                                    onToggle: { await viewModel.toggleCompletion(of: item) },
                                    onDelete: { await viewModel.deleteReminder(item) }
                                )
                                Divider().padding(.leading, 40)
                            }
                        }
                    } header: {
                        dateSectionHeader(
                            title: sectionKey,
                            count: entry.items.count,
                            isCollapsed: isCollapsed
                        ) {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                if isCollapsed {
                                    collapsedSections.remove(sectionKey)
                                } else {
                                    collapsedSections.insert(sectionKey)
                                }
                            }
                        }
                    }
                }
            }
        }
        .frame(maxHeight: 400)
    }

    private func dateSectionHeader(title: String, count: Int, isCollapsed: Bool, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                Text("\(count)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isCollapsed ? 0 : 90))
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(.background)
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

    // MARK: - 푸터

    private var footerView: some View {
        Group {
            if isAddingReminder {
                AddReminderView(onDismiss: { isAddingReminder = false })
            } else {
                HStack(spacing: 8) {
                    footerButton(title: "+ 추가", style: .secondary) {
                        isAddingReminder = true
                    }
                    footerButton(title: "앱 열기", style: .accent) {
                        NSWorkspace.shared.open(
                            URL(fileURLWithPath: "/System/Applications/Reminders.app")
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: isAddingReminder)
    }

    private enum FooterButtonStyle { case secondary, accent }

    private func footerButton(title: String, style: FooterButtonStyle, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(style == .accent ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(style == .accent ? Color.accentColor : Color.primary.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    MenuBarView()
        .environment(RemindersViewModel())
}
#endif
