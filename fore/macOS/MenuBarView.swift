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

    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            contentView
            Divider()
            footerView
        }
        .frame(width: 320)
        .task { await viewModel.initialize() }
        .alert(
            "오류",
            isPresented: Binding(
                get: { viewModel.error != nil },
                set: { if !$0 { } }
            )
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
    }

    // MARK: - 헤더

    private var headerView: some View {
        HStack {
            Spacer()
            if viewModel.authorizationStatus == .authorized {
                Button {
                    Task { await viewModel.loadReminders() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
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
                    VStack(spacing: 0) {
                        listFilterBar
                        Divider()
                        reminderListView
                    }
                }
            }
        }
    }

    // MARK: - 목록 필터 드롭다운

    private var selectedListTitle: String {
        guard let id = viewModel.selectedListID else { return "전체" }
        return viewModel.lists.first { $0.id == id }?.title ?? "전체"
    }

    private var selectedListColor: Color {
        guard let id = viewModel.selectedListID,
              let list = viewModel.lists.first(where: { $0.id == id }) else {
            return .accentColor
        }
        return Color(cgColor: list.color)
    }

    private var listFilterBar: some View {
        HStack {
            Spacer()
            Menu {
                Button {
                    viewModel.selectedListID = nil
                } label: {
                    if viewModel.selectedListID == nil {
                        Label("전체", systemImage: "checkmark")
                    } else {
                        Text("전체")
                    }
                }
                Divider()
                ForEach(viewModel.lists) { list in
                    Button {
                        viewModel.selectedListID = list.id
                    } label: {
                        if viewModel.selectedListID == list.id {
                            Label(list.title, systemImage: "checkmark")
                        } else {
                            Text(list.title)
                        }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(selectedListColor)
                        .frame(width: 7, height: 7)
                    Text(selectedListTitle)
                        .font(.caption)
                        .fontWeight(.medium)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.quaternary)
                .clipShape(Capsule())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - 미리알림 목록

    private var reminderListView: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                ForEach(viewModel.filteredLists) { list in
                    let reminders = viewModel.filteredRemindersByList[list.id] ?? []
                    if !reminders.isEmpty {
                        Section {
                            ForEach(reminders) { item in
                                ReminderRowView(
                                    item: item,
                                    listColor: Color(cgColor: list.color),
                                    onToggle: { await viewModel.toggleCompletion(of: item) },
                                    onDelete: { await viewModel.deleteReminder(item) }
                                )
                                Divider().padding(.leading, 40)
                            }
                        } header: {
                            listHeaderView(list)
                        }
                    }
                }
            }
        }
        .frame(maxHeight: 400)
    }

    private func listHeaderView(_ list: ReminderList) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color(cgColor: list.color))
                .frame(width: 8, height: 8)
            Text(list.title.uppercased())
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background(.background)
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
        HStack(spacing: 0) {
            AddReminderView()
            Spacer()
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 13))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 14)
            .help("포어 종료")
        }
    }
}

#Preview {
    MenuBarView()
        .environment(RemindersViewModel())
}
#endif
