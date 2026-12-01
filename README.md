# 포어 (Fore)

Apple 미리알림을 **맥 메뉴바**와 **아이폰 잠금화면·홈 화면**에 꺼내 놓는 앱.
미리알림 데이터는 그대로 두고 보여 주기와 완료 처리만 한다 — 만들기·고치기·지우기는 미리알림 앱에서.

---

## 주요 기능

### macOS — 메뉴바
- **메뉴바 상주** — Dock 아이콘 없이 메뉴바에서 바로 조회, 아이콘 옆에 남은 할 일 수
- **목록 고르기** — 오늘 · 예정 · 전체 · 중요, 포어에서 만든 스마트 목록, 미리알림 목록
- **구역 나누기** — 기한 지남 / 오늘 / 예정 / 날짜 없음, '전체'는 목록별로 접어 보기
- **완료 처리** — 행을 눌러 완료·완료 취소, 체크한 항목은 잠깐 제자리에 있다가 아래로
- **우클릭 '포어 종료'**

### iOS — 잠금화면·홈 화면
- **실시간 현황 (Live Activity)** — 고른 목록의 할 일을 잠금화면·다이내믹 아일랜드에 배달 현황처럼, 진행 막대와 개수
- **홈 화면 위젯** — 위젯마다 목록을 골라 6개까지, 미리알림 위젯과 같은 모양
- **바로 체크** — 현황·위젯에서 누르면 체크가 즉시 보이고, 1초 뒤 자리를 옮김
- **사용자 스마트 목록** — 날짜·시간·우선순위·목록·키워드·위치 조건으로 직접 만들기, 미리알림 색상표 12색 + 직접 고른 색
- **라이트·다크 모드** — 미리알림 위젯과 같은 배경, 잠금화면 현황도 기기 모드에 맞춤
- **단축어 '포어 현황 새로고침'** — 미리알림 앱을 닫을 때 실행하는 자동화로 바로 맞추기

### 공통
- 오늘 완료한 항목은 체크된 채로 남고 자정이 지나면 숨김
- 미리알림 앱·다른 기기에서 바꾼 내용 반영 (EventKit 변경 감지)

---

## 요구 사항

- macOS 26.2 이상 / iOS 26.2 이상
- Xcode 26.2 이상
- 아이폰 설치: Apple 개발자 계정(무료 계정은 7일마다 다시 설치), 기기의 개발자 모드

---

## 빌드

```bash
# macOS
xcodebuild -scheme fore -destination 'platform=macOS'

# iOS 시뮬레이터
xcodebuild -scheme fore -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# 테스트
xcodebuild test -scheme fore -destination 'platform=macOS'
```

---

## 기술 스택

| 영역 | 기술 |
|------|------|
| UI | SwiftUI, MenuBarExtra |
| 데이터 | EventKit |
| 잠금화면·위젯 | ActivityKit (Live Activity), WidgetKit |
| 체크·설정·단축어 | AppIntents |
| 앱 ↔ 위젯 공유 | App Group |
| 상태 관리 | @Observable |
| 비동기 | async/await, 기본 격리 MainActor |

---

## 구조

```
fore/                    # 앱 (macOS + iOS)
├── Shared/              # 모델, EventKitService, 뷰모델, 위젯·현황 공용 코드
├── macOS/               # 메뉴바 UI
└── iOS/                 # 설정 화면, 실시간 현황 관리, 위젯 갱신
ForeWidgets/             # 위젯 확장 — 실시간 현황·홈 화면 위젯
foreTests/
docs/
```

- 자세한 구조와 동작: [docs/architecture.md](docs/architecture.md)
- 계정·플랫폼 한계 (동기화, 백그라운드 반영 등): [docs/platform-limitations.md](docs/platform-limitations.md)

---

## 로드맵

- [x] macOS 메뉴바 미리알림 조회 및 완료 처리
- [x] iOS 잠금화면 실시간 현황 (Live Activities)
- [x] iOS 홈 화면 위젯 (WidgetKit)
- [x] 사용자 스마트 목록
- [x] 단축어 '포어 현황 새로고침'
- [ ] 기기 간 스마트 목록 동기화 (iCloud — 유료 개발자 계정 필요)
- [ ] 영어 지원 (Fore)
- [ ] App Store 출시
