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
                set: { if !$0 { /* error는 ViewModel 내부에서 관리 */ } }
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
            Text("포어")
                .font(.headline)
            Spacer()
            if viewModel.authorizationStatus == .authorized {
                Button {
                    Task { await viewModel.loadReminders() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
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

    // MARK: - 목록 필터 바

    private var listFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterChip(id: nil, title: "전체", color: nil)
                ForEach(viewModel.lists) { list in
                    filterChip(id: list.id, title: list.title, color: list.color)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    private func filterChip(id: String?, title: String, color: CGColor?) -> some View {
        let isSelected = viewModel.selectedListID == id
        return Button {
            viewModel.selectedListID = id
        } label: {
            HStack(spacing: 4) {
                if let color {
                    Circle()
                        .fill(Color(cgColor: color))
                        .frame(width: 7, height: 7)
                }
                Text(title)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                isSelected
                    ? Color.accentColor.opacity(0.15)
                    : Color.clear
            )
            .overlay(
                Capsule()
                    .stroke(
                        isSelected ? Color.accentColor : Color.secondary.opacity(0.3),
                        lineWidth: 1
                    )
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
    }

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
                                    onToggle: { await viewModel.toggleCompletion(of: item) },
                                    onDelete: { await viewModel.deleteReminder(item) }
                                )
                                Divider().padding(.leading, 36)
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
            Text(list.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(.background.secondary)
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
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 12)
            .help("포어 종료")
        }
    }
}

#Preview {
    MenuBarView()
        .environment(RemindersViewModel())
}
#endif
