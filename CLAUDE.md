# 포어 (Fore) — CLAUDE.md

## 프로젝트 개요
iOS 기본 미리알림(Reminders) 앱과 상호작용하는 앱.
핵심 가치: 미리알림을 잠금화면과 맥북 메뉴바 전면(fore)에 꺼내놓는다.

**타겟 플랫폼:** macOS 26.2+ · iOS 26.2+ (배포 대상 — 빌드 설정 기준)
**언어:** Swift 5.9+
**UI 프레임워크:** SwiftUI
**프로젝트 템플릿:** Multiplatform App

---

## 개발 순서
1. **1단계 (macOS)** — 메뉴바에서 미리알림 목록 조회 및 관리
2. **2단계 (iOS)** — 잠금화면 위젯 실시간 표시 (Live Activities + WidgetKit)

## 핵심 기능
1. **맥북 메뉴바** — 상단 메뉴바에서 미리알림 목록 조회 및 관리 (macOS MenuBarExtra)
2. **잠금화면 위젯** — 미리알림 목록을 배달 현황처럼 실시간 표시 (Live Activities + WidgetKit)
3. **미리알림 조회 + 완료 처리** — EventKit 기반 조회 및 완료/완료 취소만 지원 (생성·수정·삭제는 기본 미리알림 앱에서)
   - 완료한 항목은 사라지지 않고 체크된 상태로 목록에 유지 (오늘 완료한 항목까지, 자정 이후 숨김)
4. **실시간 동기화** — iCloud를 통한 iOS ↔ macOS 데이터 동기화

---

## 기술 스택
- **EventKit** — 미리알림 데이터 읽기/쓰기
- **WidgetKit** — 홈화면 및 잠금화면 위젯 (2단계)
- **ActivityKit** — Live Activities (잠금화면 실시간 현황, 2단계)
- **SwiftUI** — 전체 UI
- **AppIntents** — Siri 및 단축어 연동 (추후)
- **CloudKit / iCloud** — 기기 간 동기화

---

## 아키텍처
MVVM 패턴 사용

```
fore/                               # 앱 타깃 (macOS + iOS)
├── foreApp.swift                   # @main — 플랫폼별 씬과 시작 작업
├── Shared/                         # 맥·아이폰·위젯 확장 공용
│   ├── Models/                     # ReminderItem, ReminderList, SmartList, CustomSmartList, ListSelection …
│   ├── Services/EventKitService.swift
│   ├── ViewModels/RemindersViewModel.swift
│   ├── Snapshot/                   # ReminderSnapshotBuilder, CompletionHoldStore (iOS)
│   ├── LiveActivity/               # ActivityAttributes, 체크 인텐트 (iOS, 앱+확장)
│   └── WidgetConfiguration/        # 위젯 목록 고르기 인텐트 (iOS, 앱+확장)
├── macOS/                          # 메뉴바 UI (MenuBarView, ReminderRowView …)
└── iOS/
    ├── Views/                      # 설정 화면
    ├── LiveActivity/               # TodayActivityController, AppLifecycleObserver, 단축어
    └── Widgets/WidgetRefresher.swift
ForeWidgets/                        # 위젯 확장 — 실시간 현황·홈 화면 위젯 화면
foreTests/
docs/                               # architecture.md, platform-limitations.md
```

- 자세한 구조와 동작은 `docs/architecture.md`에 정리돼 있다.
- 위젯 확장에서도 쓰는 공용 파일은 `project.pbxproj`의 ForeWidgets `membershipExceptions`에 경로를 추가해야 한다.

---

## 코딩 규칙
- **async/await** 사용 필수 (completion handler 사용 금지)
- **SwiftUI previews** 모든 View에 필수 작성
- **@MainActor** — UI 업데이트는 메인 스레드 보장
- **에러 처리** — do/catch 또는 Result 타입 사용, 빈 catch 금지
- **네이밍** — 한국어 주석 허용, 코드 식별자는 영어
- **접근 제어** — 가능한 한 private/internal 명시
- 한 파일에 하나의 주요 타입만 정의

---

## EventKit 주의사항
- 앱 시작 시 반드시 권한 요청 (`EKEntityType.reminder`)
- `Info.plist`에 `NSRemindersUsageDescription` 필수
- EventKit 변경 감지: `EKEventStoreChangedNotification` 옵저빙
- 백그라운드에서 변경사항 → 위젯/Live Activity 갱신 파이프라인 필요

---

## macOS 메뉴바 주의사항
- `MenuBarExtra` 사용 (NSStatusItem 대신 SwiftUI 네이티브 방식)
- `Info.plist`에 `LSUIElement: YES` 설정 → Dock 아이콘 숨김
- Entitlements에 `com.apple.security.personal-information.calendars` 추가 필요 (EventKit)

---

## Live Activities 주의사항 (2단계)
- `Info.plist`에 `NSSupportsLiveActivities: YES` 필수
- `ActivityAttributes` 프로토콜 준수 필요
- 업데이트 주기 제한 있음 — 불필요한 갱신 최소화

---

## 빌드 & 테스트
```bash
# macOS 빌드
xcodebuild -scheme fore -destination 'platform=macOS'

# iOS 빌드
xcodebuild -scheme fore -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# 테스트
xcodebuild test -scheme fore -destination 'platform=macOS'

# 정적 분석
xcodebuild analyze -scheme fore
```

---

## 디자인 원칙
- **애플/토스 감성** — 군더더기 없는 UI, 명확한 타이포그래피
- 불필요한 애니메이션 지양, 필요한 곳에만 자연스러운 트랜지션
- SF Symbols 적극 활용
- 다크모드 필수 지원

---

## 글로벌화 계획
- 1단계: 한국어 우선 출시 (앱 이름: 포어)
- 2단계: 영어 글로벌 출시 (앱 이름: Fore)
- `Localizable.strings` 처음부터 구조 잡아둘 것

---

## 참고 문서
- EventKit: https://developer.apple.com/documentation/eventkit
- MenuBarExtra: https://developer.apple.com/documentation/swiftui/menubarextra
- WidgetKit: https://developer.apple.com/documentation/widgetkit
- ActivityKit: https://developer.apple.com/documentation/activitykit
- Live Activities: https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities
