# 포어 — 앱 구조와 주요 사항

포어는 미리알림을 **맥 메뉴바**와 **아이폰 잠금화면(실시간 현황)·홈 화면 위젯**에 꺼내 놓는 앱이다.
미리알림 데이터는 포어가 따로 갖지 않고, 늘 EventKit에서 읽고 EventKit에 쓴다 (완료·완료 취소만).

계정·플랫폼 때문에 생긴 한계는 [platform-limitations.md](platform-limitations.md)에 따로 정리했다.

---

## 한눈에 보기

```mermaid
flowchart LR
    subgraph System["시스템"]
        EK[("EventKit<br/>미리알림 저장소")]
        AG[("App Group<br/>group.com.kim.fore")]
    end

    subgraph Mac["macOS 앱 (메뉴바)"]
        MBV[MenuBarView] --> VM[RemindersViewModel]
    end

    subgraph iOSApp["iOS 앱 (fore)"]
        CV[ContentView<br/>설정 화면] --> VM2[RemindersViewModel]
        TAC[TodayActivityController]
        WR[WidgetRefresher]
        ALO[AppLifecycleObserver]
    end

    subgraph Ext["위젯 확장 (ForeWidgets)"]
        LA[TodayLiveActivity<br/>잠금화면·다이내믹 아일랜드]
        RLW[ReminderListWidget<br/>홈 화면 위젯]
    end

    VM <--> EK
    VM2 <--> EK
    TAC <--> EK
    RLW --> EK
    TAC -- ActivityKit 갱신 --> LA
    WR -- reloadTimelines --> RLW
    TAC <--> AG
    RLW <--> AG
```

| 타깃 | 번들 ID | 플랫폼 | 역할 |
|---|---|---|---|
| `fore` | `com.kim.fore` | macOS · iOS | 메뉴바 앱(맥) / 설정 화면 + 실시간 현황 관리(아이폰) |
| `ForeWidgets` | `com.kim.fore.ForeWidgets` | iOS | 실시간 현황 화면, 홈 화면 위젯 |
| `foreTests` | `com.kim.foreTests` | macOS | 모델·정렬·스마트 목록 단위 테스트 |

- 배포 대상: iOS 26.2, macOS 26.2 (CLAUDE.md의 macOS 13 / iOS 16.1은 초기 계획 값)
- UI는 모두 SwiftUI, 상태는 `@Observable`

---

## 폴더 구조

```
fore/
├── foreApp.swift                 # @main — 플랫폼별 씬과 시작 작업
├── Shared/                       # 맥·아이폰·위젯 확장이 함께 쓰는 코드
│   ├── Models/                   # ReminderItem, ReminderList, SmartList, CustomSmartList, ListSelection …
│   ├── Services/EventKitService  # EventKit 래퍼 (actor)
│   ├── ViewModels/               # RemindersViewModel (맥 메뉴바·아이폰 설정 화면)
│   ├── Snapshot/                 # ReminderSnapshotBuilder, CompletionHoldStore (iOS)
│   ├── LiveActivity/             # ActivityAttributes, 체크 인텐트 (iOS, 앱+확장 공용)
│   └── WidgetConfiguration/      # 위젯 목록 고르기 인텐트·옵션 (iOS, 앱+확장 공용)
├── macOS/                        # 메뉴바 UI
└── iOS/
    ├── Views/                    # 설정 화면 (실시간 현황, 스마트 목록, 단축어 안내)
    ├── LiveActivity/             # TodayActivityController, AppLifecycleObserver, 단축어
    └── Widgets/WidgetRefresher
ForeWidgets/                      # 위젯 확장 — 실시간 현황·홈 화면 위젯 화면
foreTests/
docs/
```

### 파일을 어느 타깃에 넣는가
- Xcode의 **폴더 동기화 그룹**을 쓴다. `fore/` 안의 파일은 자동으로 `fore` 타깃에 들어간다.
- 위젯 확장에도 필요한 공용 파일은 `project.pbxproj`의 `Exceptions for "fore" folder in "ForeWidgets" target` 목록(`membershipExceptions`)에 경로를 **직접 추가**해야 한다. 빠뜨리면 위젯 빌드에서 타입을 못 찾는다.
- iOS 전용 공용 코드는 `#if os(iOS)`로 감싸 맥 빌드에서 빠지게 한다.
- 위젯 확장에서만 정의되는 `WIDGET_EXTENSION` 컴파일 조건으로 앱 전용 코드를 가린다 (예: 인텐트 안에서 `TodayActivityController` 호출).

---

## 계층

### 모델 (`Shared/Models`)
- **`ReminderItem`** — `EKReminder`를 값 타입으로 옮긴 것. 제목, 완료 여부·완료 시각, 마감(날짜·시간 지정 여부 따로), 우선순위, 목록 ID, 위치 알림 여부.
- **`ReminderList`** — 미리알림 목록(`EKCalendar`) 이름·색·계정.
- **`SmartList`** — 기본 스마트 목록 4개: 오늘(파랑), 예정(빨강), 전체(회색), 중요(주황).
- **`CustomSmartList`** — 포어에서 만드는 사용자 스마트 목록. 날짜·시간·우선순위·목록·키워드·위치 조건과 '모두/하나라도' 선택. EventKit이 미리알림 앱의 스마트 목록을 주지 않아 직접 만든다.
- **`SmartListColor`** — 미리알림 앱 색상표 12색 또는 직접 고른 색. sRGB로 만든다 (`CGColor(red:…)`는 Generic RGB라 더 밝게 보인다).
- **`ListSelection`** — 지금 보는 대상: `.smart`, `.custom(id:)`, `.list(id:)`. `"smart:today"` 같은 문자열로 저장한다.
- **`ReminderOrdering`** — 정렬 규칙 (미완료 먼저, 시간순 또는 생성순).

### 서비스 (`EventKitService`)
- `actor`라 `EKEventStore`에 동시에 접근하지 않는다.
- 조회는 **미완료 전체 + 오늘 0시 이후 완료한 항목**만 두 조건으로 동시에 읽는다 (오래된 완료 항목은 읽지 않음).
- `setCompletion`은 `refresh()`로 최신 값을 맞춘 뒤, 이미 그 상태면 저장하지 않는다.
- **반복 항목 해제**: 반복 항목을 완료하면 미리알림은 완료된 복사본을 새로 만들고 원래 항목을 다음 날짜로 넘긴다. 그 복사본을 그냥 해제하면 항목이 하나 더 생겨(미리알림 앱도 같음) 반복할수록 늘어나므로, 포어는 복사본을 해제할 때 원래 반복 항목을 복사본 날짜(시작일·특정 시각 알림 포함)로 되돌리고 복사본을 지운다.
- `changesStream()` — `EKEventStoreChanged` 알림을 `AsyncStream`으로.

### 뷰모델 (`RemindersViewModel`)
- 맥 메뉴바와 아이폰 설정 화면이 쓴다. `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`라 따로 표시하지 않아도 메인 액터.
- 읽은 데이터로 **파생 상태를 한 번에 계산**해 둔다: 구역별 항목, 남은 개수(목록·스마트 목록·사용자 스마트 목록별), 계정별 목록 묶음.
- 미리알림 변경, 날짜 변경, 사용자 스마트 목록 변경을 지켜보고 200ms로 묶어 다시 읽는다.
- 메뉴바 체크는 0.5초 동안 제자리에 두었다가 옮긴다 (뷰모델 안의 `completionHold` — 아이폰의 `CompletionHoldStore`와는 따로 동작).

> 기본 격리가 MainActor이므로, 위젯 확장·다른 스레드에서도 쓰는 모델·저장소 타입은 `nonisolated`로 선언한다.

---

## macOS — 메뉴바

- `MenuBarExtra`(`.window` 스타일) + `LSUIElement = YES`로 Dock 아이콘 없이 메뉴바에만 뜬다.
- 앱 시작 때 바로 `initialize()`를 불러, 팝오버를 열기 전에도 아이콘 옆에 남은 개수를 보여 준다 (`MenuBarLabel`).
- 오른쪽 클릭 메뉴 '포어 종료'는 `MenuBarContextMenu`가 메뉴바 아이콘 창(`NSStatusBarWindow`)의 오른쪽 클릭을 받아 띄운다.
- 헤더에서 목록을 고르면(`ListSelection`) 항목을 구역으로 나눠 보여 준다.
  - 스마트 목록: 날짜 구역 (기한 지남 · 오늘 · 예정 · 날짜 없음)
  - '전체': 목록별 구역, 구역마다 접기
  - 일반 목록: 구역 없이 한 덩어리
- 체크 원 색: 오늘·예정·중요·사용자 스마트 목록은 그 목록 색 하나, '전체'와 일반 목록은 항목이 속한 목록 색.
- 샌드박스 + `com.apple.security.personal-information.calendars`.

---

## iOS — 앱, 실시간 현황, 위젯

iOS 앱 화면은 **설정 화면** 하나다 (`ContentView`): 실시간 현황 켜기와 목록 고르기, 사용자 스마트 목록 만들기·편집, 단축어 자동화 안내.
실제 '보는' 화면은 잠금화면 실시간 현황과 홈 화면 위젯이다.

### 앱 시작 때 켜는 것 (`foreApp.init`)
| 객체 | 하는 일 |
|---|---|
| `AppLifecycleObserver` | 백그라운드로 갈 때 잠깐 더 깨어 있기, 백그라운드 새로고침 예약, 앱 종료 때 실시간 현황 내리기 |
| `TodayActivityController` | 미리알림·날짜·사용자 스마트 목록·실시간 현황 허용 변경을 지켜보고 현황을 시작·갱신·종료 |
| `WidgetRefresher` | 미리알림이 바뀌면 홈 화면 위젯을 다시 그리게 함 |

화면 없이 깨어난 경우(잠금화면 체크, 백그라운드 새로고침)에도 같은 관찰이 돌도록 씬이 아니라 `init`에서 시작한다.

### 상태 만들기 — `ReminderSnapshotBuilder`
실시간 현황(앱)과 홈 화면 위젯(위젯 확장)이 **같은 코드로 같은 상태**를 만든다.
- 고른 대상의 항목을 걸러 정렬하고, 최대 6개·제목 60자로 잘라 `TodayActivityAttributes.ContentState`를 만든다 (Live Activity 데이터는 4KB 제한).
- 고른 목록이 지워졌으면 '오늘'로 돌린다 (`resolvedSelection`).
- 항목 색: 스마트 목록(전체 제외)·사용자 스마트 목록은 목록 색 하나, 그 밖에는 항목의 목록 색.
- 위젯용 `loadHeldAndSettled`는 한 번 읽어 '붙잡은 자리'와 '풀린 뒤' 두 상태를 만든다.

### 실시간 현황 (Live Activity)
- `TodayActivityAttributes`는 속성이 비어 있고 바뀌는 값은 모두 `ContentState`에 담는다 (보는 목록이 실행 중에 바뀔 수 있어서).
- **시작은 앱이 앞에 있을 때만** 된다. 백그라운드에서는 갱신·종료만 가능.
- 같은 내용이면 갱신하지 않는다 (갱신 횟수 제한).
- 고른 목록에 할 일이 없어도 내리지 않고 '할 일이 없어요'로 띄워 둔다 (잠든 앱은 현황을 새로 띄울 수 없어서, 내리면 할 일이 생겨도 다시 나타나지 못한다).
- `staleDate`는 다음 날 0시. 자정에 갱신되지 못하면 '오늘'을 '어제'로 표시한다.
- **라이트·다크 모드**: 잠금화면은 시스템 설정과 상관없이 어둡게 그려서, 앱이 `isDarkAppearance`를 상태에 담아 보낸다. 앱 화면이 떠 있을 때 SwiftUI가 알려 준 값을 먼저 쓴다.

### 홈 화면 위젯
- `AppIntentConfiguration` + `SelectReminderListIntent`로 위젯마다 목록을 고른다 (`systemMedium`, 6개까지).
- 위젯 확장이 **직접 EventKit을 읽는다** (`ReminderListProvider`).
- 다시 읽는 때: 5분마다 + 자정 전, 그리고 앱이 `reloadTimelines`를 부를 때.

### 체크하기 — 두 가지 경로

```mermaid
sequenceDiagram
    autonumber
    participant U as 사용자
    participant LS as 잠금화면 현황
    participant W as 홈 화면 위젯
    participant X as 위젯 확장
    participant A as 포어 앱
    participant EK as EventKit

    Note over U,EK: 실시간 현황에서 체크 — ToggleReminderIntent (LiveActivityIntent, 앱에서 실행)
    U->>LS: 체크 원 누름
    LS->>A: ToggleReminderIntent
    A->>LS: 체크 표시만 먼저 갱신 (자리 그대로)
    A->>EK: 저장
    A->>W: reloadTimelines
    A-->>A: 1초 기다림 (인텐트가 살아 있어야 잠금화면이 바로 그림)
    A->>LS: 다시 읽어 자리 옮김

    Note over U,EK: 홈 화면 위젯에서 체크 — WidgetToggleReminderIntent (AppIntent, 위젯 확장에서 실행)
    U->>W: 체크 원 누름 (Toggle이라 체크가 즉시 보임)
    W->>X: WidgetToggleReminderIntent
    X->>EK: 저장 후 바로 끝냄 → 위젯이 개수·막대를 다시 그림
    X->>A: opensIntent: SyncLiveActivityIntent
    A->>LS: 현황 맞춤, 1초 뒤 자리 옮김
```

- **왜 둘로 나눴나**: 잠금화면은 인텐트가 실행 중일 때 현황 갱신을 바로 그리고, 위젯은 인텐트가 끝나야 다시 그린다. 위젯 체크를 앱으로 보내면 앱이 깨어나는 시간만큼 위젯 개수·막대가 늦게 바뀌었다.
- 위젯 확장은 실시간 현황을 바꿀 수 없어서, 저장 뒤 `.result(opensIntent:)`로 앱에서 도는 `SyncLiveActivityIntent`를 이어 실행한다.
- 체크 원은 `Toggle(isOn:intent:)` + `ReminderCheckToggleStyle`. 행마다 `.id(item.id)`를 붙여야 낙관적 체크 상태가 자리가 아니라 항목을 따라간다.

### 1초 붙잡기 — `CompletionHoldStore`
체크하자마자 아래로 옮기면 누른 자리에 다른 항목이 올라와 체크가 안 된 것처럼 보이고, 연달아 체크하기도 어렵다.
- App Group `UserDefaults`에 `{항목 ID: 체크 전 상태}`와 풀리는 시각을 적는다. 정렬은 붙잡은 동안 체크 전 상태로 한다.
- 여러 개를 연달아 누르면 마지막 체크 기준으로 1초를 다시 잰다. 처음 상태는 유지해, 빠르게 두 번 누르면 제자리로 돌아간다.
- 위젯은 다시 그리는 때가 늦을 수 있어, **처음 그린 때부터** 1초를 잰다 (`widgetHold`). 10초가 지난 붙잡기는 무시한다.
- 저장에 실패하면 그 항목만 풀고 다시 읽는다.

### 백그라운드와 바깥 변경 반영
포어가 잠들어 있으면 iOS는 미리알림 변경을 알려 주지 않는다. 그래서 여러 겹으로 메운다.
1. 백그라운드로 갈 때 `beginBackgroundTask`로 30초 안팎 더 깨어 있으며 변경을 반영한다.
2. `BGAppRefreshTask`(`com.kim.fore.refresh`)를 15분 뒤로 예약한다 (실행 시점은 iOS가 정함).
3. 위젯은 5분마다 스스로 다시 읽는다.
4. 단축어 '포어 현황 새로고침'(`RefreshStatusIntent`)을 미리알림 앱이 닫힐 때 실행하는 자동화를 설정 화면에서 안내한다.
5. 앱이 종료되면(`willTerminate`) 더는 갱신할 수 없으므로 실시간 현황을 최대 2초 안에 내린다.

---

## 저장하는 곳

| 값 | 저장소 | 이유 |
|---|---|---|
| 메뉴바/설정 화면에서 고른 목록 | `UserDefaults.standard` (`selectedList`) | 앱만 씀 |
| 실시간 현황 켜기·고른 목록 | `UserDefaults.standard` (`liveActivityEnabled`, `liveActivitySelection`) | 앱만 씀 |
| 사용자 스마트 목록 | iOS: App Group / macOS: `UserDefaults.standard` | 아이폰은 위젯 확장도 읽음. 기기 간 동기화는 없음 (iCloud 필요) |
| 1초 붙잡기 | App Group (`completionHold.*`) | 앱과 위젯 확장이 함께 봄 |
| 위젯별 목록 | 위젯 설정(`SelectReminderListIntent`) | 시스템이 위젯마다 저장 |

사용자 스마트 목록의 색은 프리셋이면 이름 문자열(`"blue"`), 직접 고른 색이면 `{red, green, blue}`로 저장한다. 예전 색상표에만 있던 이름(mint, cyan)은 같은 색의 직접 고른 색으로 읽는다.

---

## 권한·설정 파일

| 항목 | 위치 |
|---|---|
| `NSRemindersUsageDescription` | 빌드 설정 (앱, 위젯 확장 각각) |
| `NSSupportsLiveActivities = YES` | iOS 빌드 설정 |
| `LSUIElement = YES` | macOS 빌드 설정 |
| `UIBackgroundModes: fetch`, `BGTaskSchedulerPermittedIdentifiers` | `fore-iOS-Info.plist` |
| App Group `group.com.kim.fore` | `fore/fore-iOS.entitlements`, `ForeWidgets/ForeWidgets.entitlements` |
| 샌드박스 + 캘린더·미리알림 접근 | `fore/fore.entitlements` (macOS) |

---

## 개발할 때 알아 둘 것

- **Release 빌드에서 미리보기**: `#Preview`가 DEBUG 전용 예시 데이터(`.preview`)를 쓰면 Release 빌드가 깨진다. 그런 미리보기는 `#if DEBUG`로 감싼다.
- **새 공용 파일**: 위젯 확장에서도 쓰면 `membershipExceptions`에 경로 추가 (위 '파일을 어느 타깃에 넣는가').
- **색**: 항상 `CGColor(srgbRed:…)`.
- **인텐트 실행 위치**: `LiveActivityIntent`는 앱 프로세스, 위젯의 일반 `AppIntent`는 위젯 확장 프로세스에서 돈다. 앱 전용 코드는 `#if !WIDGET_EXTENSION`.
- **갱신 묶기**: 변경 알림은 짧게 기다렸다가 마지막 한 번만 처리한다 (뷰모델 200ms, 실시간 현황·위젯 150ms).
- **시뮬레이터 한계**: 백그라운드 새로고침 예약이 안 되고, 앱 단축어가 단축어 앱에 안 뜰 수 있다 (서명 문제). 실기기로 확인한다.

### 빌드·테스트

```bash
# macOS
xcodebuild -scheme fore -destination 'platform=macOS'

# iOS (기기용 Release)
xcodebuild -scheme fore -configuration Release -destination 'generic/platform=iOS' -allowProvisioningUpdates

# 테스트 (macOS에서 공용 모델·정렬)
xcodebuild test -scheme fore -destination 'platform=macOS'
```
