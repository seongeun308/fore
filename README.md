# 포어 (Fore)

macOS 메뉴바에서 Apple 미리알림을 바로 확인하고 완료 처리하는 앱.

---

## 주요 기능

- **메뉴바 상주** — 별도 앱 전환 없이 상단 메뉴바에서 미리알림 조회
- **날짜 섹션** — 이전 / 오늘 / 예정 / 미정으로 자동 분류
- **목록 필터링** — 헤더 탭으로 전체 보기 또는 특정 목록만 표시
- **완료 처리** — 체크 버튼으로 완료/완료 취소 (오늘 완료한 항목은 목록에 그대로 유지)
- **실시간 동기화** — Apple 미리알림 앱과 자동 동기화

---

## 요구 사항

- macOS 13 Ventura 이상
- Xcode 15 이상

---

## 빌드

```bash
xcodebuild -scheme fore -destination 'platform=macOS'
```

---

## 기술 스택

| 영역 | 기술 |
|------|------|
| UI | SwiftUI + MenuBarExtra |
| 데이터 | EventKit |
| 상태 관리 | @Observable (Swift 5.9) |
| 비동기 | async/await |

---

## 구조

```
fore/
├── Shared/
│   ├── Models/          # ReminderItem, ReminderList
│   ├── ViewModels/      # RemindersViewModel
│   └── Services/        # EventKitService
└── macOS/
    ├── MenuBarView.swift
    ├── ReminderRowView.swift
    └── AddReminderView.swift
```

---

## 로드맵

- [x] macOS 메뉴바 미리알림 조회 및 관리
- [ ] iOS 잠금화면 위젯 (WidgetKit)
- [ ] 잠금화면 실시간 현황 (Live Activities)
