//
//  CustomSmartListEditor.swift
//  fore
//
//  사용자 스마트 목록 만들기·편집 — 미리알림 앱의 '스마트 목록 만들기'처럼 조건을 켜고 고른다
//

#if os(iOS)
import SwiftUI
import UIKit

struct CustomSmartListEditor: View {
    /// 편집할 목록 — nil이면 새로 만든다
    let original: CustomSmartList?

    @Environment(RemindersViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var color: SmartListColor
    @State private var matchesAll: Bool

    @State private var usesDate: Bool
    @State private var dateKind: DateKind
    @State private var withinDays: Int
    @State private var usesTime: Bool
    @State private var time: CustomSmartList.TimeCondition
    @State private var usesPriority: Bool
    @State private var priority: CustomSmartList.PriorityCondition
    @State private var usesLists: Bool
    @State private var listIDs: Set<String>
    @State private var usesKeyword: Bool
    @State private var keyword: String
    @State private var requiresLocation: Bool

    @State private var isConfirmingDelete = false

    init(original: CustomSmartList?) {
        self.original = original
        let list = original ?? CustomSmartList(name: "")
        _name = State(initialValue: list.name)
        _color = State(initialValue: list.color)
        _matchesAll = State(initialValue: list.matchesAll)

        _usesDate = State(initialValue: list.date != nil)
        _dateKind = State(initialValue: DateKind(list.date))
        if case .withinDays(let days) = list.date {
            _withinDays = State(initialValue: days)
        } else {
            _withinDays = State(initialValue: 7)
        }
        _usesTime = State(initialValue: list.time != nil)
        _time = State(initialValue: list.time ?? .any)
        _usesPriority = State(initialValue: list.priority != nil)
        _priority = State(initialValue: list.priority ?? .any)
        _usesLists = State(initialValue: !(list.listIDs ?? []).isEmpty)
        _listIDs = State(initialValue: Set(list.listIDs ?? []))
        _usesKeyword = State(initialValue: !(list.keyword ?? "").isEmpty)
        _keyword = State(initialValue: list.keyword ?? "")
        _requiresLocation = State(initialValue: list.requiresLocation)
    }

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                conditionsSection
                if original != nil {
                    Section {
                        Button("스마트 목록 삭제", role: .destructive) { isConfirmingDelete = true }
                    }
                }
            }
            .navigationTitle(original == nil ? "새 스마트 목록" : "스마트 목록 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { save() }
                        .disabled(trimmedName.isEmpty)
                }
            }
            .confirmationDialog("이 스마트 목록을 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                Button("삭제", role: .destructive) { delete() }
            } message: {
                Text("미리 알림 항목은 지워지지 않아요.")
            }
        }
    }

    // MARK: - 이름과 색

    private var nameSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: CustomSmartList.symbolName)
                    .font(.system(size: 30))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color(cgColor: color.cgColor))
                TextField("목록 이름", text: $name)
                    .font(.headline)
                    .submitLabel(.done)
            }
            colorPicker
        }
    }

    /// 미리알림 앱의 색상표 12색(6열 2줄) + 마지막 칸에 색상 선택기
    private var colorPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
            ForEach(SmartListColor.Preset.allCases, id: \.self) { preset in
                colorDot(SmartListColor.preset(preset), title: preset.title)
            }
            customColorWell
        }
        .padding(.vertical, 6)
    }

    /// 원하는 색을 직접 고르는 칸 — 글자 없이 색상 선택기 원만 두고, 직접 고른 색이면 다른 칸처럼 테두리를 두른다
    private var customColorWell: some View {
        ColorPicker("색 직접 고르기", selection: customColorBinding, supportsOpacity: false)
            .labelsHidden()
            .frame(width: 30, height: 30)
            .overlay {
                if case .custom = color {
                    Circle().strokeBorder(.primary.opacity(0.35), lineWidth: 3)
                        .padding(-5)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity)
    }

    private func colorDot(_ choice: SmartListColor, title: String) -> some View {
        Button {
            color = choice
        } label: {
            Circle()
                .fill(Color(cgColor: choice.cgColor))
                .frame(width: 30, height: 30)
                .overlay {
                    if choice == color {
                        Circle().strokeBorder(.primary.opacity(0.35), lineWidth: 3)
                            .padding(-5)
                    }
                }
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(choice == color ? .isSelected : [])
    }

    /// 색상 선택기에서 고른 색 — 고르면 직접 고른 색으로 저장한다
    private var customColorBinding: Binding<Color> {
        Binding {
            Color(cgColor: color.cgColor)
        } set: { newColor in
            if let custom = SmartListColor(cgColor: UIColor(newColor).cgColor) {
                color = custom
            }
        }
    }

    // MARK: - 조건

    private var conditionsSection: some View {
        Section {
            Picker("조건 일치", selection: $matchesAll) {
                Text("모두 만족").tag(true)
                Text("하나라도 만족").tag(false)
            }
            .pickerStyle(.segmented)
            .listRowSeparator(.hidden)

            Toggle(isOn: $usesDate.animation()) {
                Label("날짜", systemImage: "calendar")
            }
            if usesDate {
                Picker("날짜", selection: $dateKind) {
                    ForEach(DateKind.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                if dateKind == .withinDays {
                    Stepper("오늘부터 \(withinDays)일 안", value: $withinDays, in: 1...60)
                }
            }

            Toggle(isOn: $usesTime.animation()) {
                Label("시간", systemImage: "clock")
            }
            if usesTime {
                Picker("시간", selection: $time) {
                    ForEach(CustomSmartList.TimeCondition.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            }

            Toggle(isOn: $usesPriority.animation()) {
                Label("우선순위", systemImage: "exclamationmark")
            }
            if usesPriority {
                Picker("우선순위", selection: $priority) {
                    ForEach(CustomSmartList.PriorityCondition.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            }

            Toggle(isOn: $usesLists.animation()) {
                Label("목록", systemImage: "list.bullet")
            }
            if usesLists {
                NavigationLink {
                    CustomSmartListListPicker(selectedIDs: $listIDs)
                } label: {
                    LabeledContent("고른 목록", value: listSummary)
                }
            }

            Toggle(isOn: $usesKeyword.animation()) {
                Label("키워드", systemImage: "text.magnifyingglass")
            }
            if usesKeyword {
                TextField("제목이나 메모에 들어간 말", text: $keyword)
            }

            Toggle(isOn: $requiresLocation) {
                Label("위치 알림이 있는 항목", systemImage: "location")
            }
        } header: {
            Text("조건")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(matchCountText)
                    .foregroundStyle(.primary)
                Text("태그와 깃발은 iOS가 다른 앱에 알려주지 않아 조건으로 쓸 수 없어요. 스마트 목록은 이 기기에만 저장돼요.")
            }
        }
    }

    private var listSummary: String {
        let titles = viewModel.lists.filter { listIDs.contains($0.id) }.map(\.title)
        switch titles.count {
        case 0: return "없음"
        case 1: return titles[0]
        default: return "\(titles[0]) 외 \(titles.count - 1)개"
        }
    }

    private var matchCountText: String {
        "지금 남은 할 일 \(viewModel.remainingCount(matching: draft))개가 들어가요."
    }

    // MARK: - 저장

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 화면의 선택으로 만든 목록 — 꺼진 조건은 저장하지 않는다
    private var draft: CustomSmartList {
        var list = original ?? CustomSmartList(name: "")
        list.name = trimmedName
        list.color = color
        list.matchesAll = matchesAll
        list.date = usesDate ? dateKind.condition(days: withinDays) : nil
        list.time = usesTime ? time : nil
        list.priority = usesPriority ? priority : nil
        list.listIDs = usesLists && !listIDs.isEmpty ? viewModel.lists.map(\.id).filter(listIDs.contains) : nil
        let trimmedKeyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        list.keyword = usesKeyword && !trimmedKeyword.isEmpty ? trimmedKeyword : nil
        list.requiresLocation = requiresLocation
        return list
    }

    private func save() {
        CustomSmartListStore.save(draft)
        dismiss()
    }

    private func delete() {
        guard let original else { return }
        CustomSmartListStore.delete(id: original.id)
        dismiss()
    }
}

// MARK: - 날짜 조건 고르기

/// 날짜 조건 피커용 — 'N일 안'의 N은 따로 고른다
private enum DateKind: CaseIterable {
    case today, overdue, withinDays, hasDate, noDate

    init(_ condition: CustomSmartList.DateCondition?) {
        switch condition {
        case .today?, nil: self = .today
        case .overdue?: self = .overdue
        case .withinDays?: self = .withinDays
        case .hasDate?: self = .hasDate
        case .noDate?: self = .noDate
        }
    }

    var title: String {
        switch self {
        case .today: return "오늘"
        case .overdue: return "기한 지남"
        case .withinDays: return "며칠 안"
        case .hasDate: return "날짜 있음"
        case .noDate: return "날짜 없음"
        }
    }

    func condition(days: Int) -> CustomSmartList.DateCondition {
        switch self {
        case .today: return .today
        case .overdue: return .overdue
        case .withinDays: return .withinDays(days)
        case .hasDate: return .hasDate
        case .noDate: return .noDate
        }
    }
}

#Preview {
    CustomSmartListEditor(original: nil)
        .environment(RemindersViewModel())
}
#endif
