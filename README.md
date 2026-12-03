# parkingSaver

차량별 주차 위치(층 · 구역 · GPS 좌표 · 고도 · 기압)를 저장하는 Flutter 앱 (iOS / Android)

## 1. 프로젝트 만들기

Dart 패키지 이름에는 대문자를 쓸 수 없어서 패키지명은 `parking_saver`, 앱 표시 이름은 `parkingSaver`로 했습니다.

```bash
flutter create --org com.hagio --project-name parking_saver parkingSaver
```

그다음 이 압축 파일의 내용을 만들어진 `parkingSaver/` 폴더에 **덮어쓰기**합니다.

```
pubspec.yaml                                        (덮어쓰기)
lib/                                                (전체 덮어쓰기, 기존 main.dart 대체)
android/app/src/main/AndroidManifest.xml            (덮어쓰기)
android/app/src/main/kotlin/com/hagio/parking_saver/ParkingWidgetProvider.kt   (추가)
android/app/src/main/res/layout/parking_widget.xml  (추가)
android/app/src/main/res/xml/parking_widget_info.xml(추가)
android/app/src/main/res/drawable/parking_widget_bg.xml (추가)
android/app/src/main/res/values(-night)/parking_widget_colors.xml (추가)
ios/ParkingWidget/ParkingWidget.swift               (아래 iOS 설정에서 사용)
ios/Runner_Info_plist_추가항목.xml                   (Info.plist에 붙여넣을 내용)
```

`test/widget_test.dart`는 기본 카운터 앱용이라 오류가 나니 삭제하세요.

```bash
cd parkingSaver
rm test/widget_test.dart
flutter pub get
flutter run
```

## 1-1. GitHub Actions로 빌드하기 (로컬 Flutter 불필요)

1. GitHub에 새 저장소(예: `parkingSaver`)를 만들고, 이 압축의 `parkingSaver/` **안의 내용**을 저장소 루트에 올립니다.
   (`.github/` 폴더와 `.gitignore`는 숨김 파일이라 꼭 같이 올라갔는지 확인)
2. `main` 브랜치에 push하면 자동으로 빌드됩니다. 수동 실행: **Actions → Build parkingSaver → Run workflow**
3. 빌드가 끝나면 실행 기록 아래 **Artifacts**에서 내려받습니다.
   - `parkingSaver-builds` 하나에 두 파일이 함께 들어 있습니다.
     - `parkingSaver.apk` → 휴대폰에 바로 설치 가능한 APK (디버그 키로 서명됨, '출처를 알 수 없는 앱' 허용 필요)
     - `parkingSaver-unsigned.ipa` → 서명 안 된 IPA
   - Android와 iOS를 macOS 러너 한 대에서 순서대로 빌드합니다.

워크플로는 빌드할 때마다 `flutter create .`로 **없는 기본 파일만** 생성하고, 저장소에 있는 파일은 덮어쓰지 않습니다.
그래서 나중에 Xcode에서 iOS 위젯을 추가한 `ios/` 폴더를 커밋하면 그 설정이 그대로 쓰입니다.

**iOS 주의:** 
- 아이폰에 설치하려면 Apple 서명이 필요해서, 서명 없는 IPA는 AltStore·Sideloadly 같은 도구로 재서명해야 설치할 수 있습니다.
- iOS 위젯 extension은 Xcode에서만 추가할 수 있어서(3번 항목), 그 전까지 GitHub 빌드의 iOS 앱에는 위젯이 없습니다. 앱 기능은 정상 동작합니다.

## 2. Android

추가 작업 없음. 설치 후 홈 화면 길게 누르기 → 위젯 → **parkingSaver / 주차 위치** (2×1).

- 위젯 1줄: 차량 번호 · 저장 날짜/시간 (작게)
- 위젯 2줄: 층 · 구역 (크게)
- 터치: 그 차량의 주차 위치 저장 화면이 열림
- **차량별 위젯:** 위젯을 추가하면 표시할 차량을 고르는 창이 뜹니다. 차가 2대면 위젯을 2개 놓고 각각 다른 차량을 고르세요.
  - 차량이 1대뿐이면 고르는 창 없이 그 차량으로 정해집니다.
  - Android 12 이상: 위젯을 길게 눌러 **위젯 설정(연필)** 에서 차량을 바꿀 수 있습니다.
  - 고른 차량을 앱에서 삭제하면, 그 위젯은 가장 최근에 주차를 저장한 차량을 보여 줍니다.

### Android release 빌드 규칙 (`android/app/proguard-rules.pro`)
release 빌드에서 코드 축소(R8)가 WorkManager(home_widget이 사용)를 지워서 앱이 시작하자마자 중단되는 문제를 막는 규칙입니다.
Flutter가 이 파일을 자동으로 읽으므로 지우지 마세요.

## 3. iOS (Xcode에서 한 번만 설정)

1. `ios/Runner.xcworkspace`를 Xcode로 엽니다.
2. **Runner** 타깃 → Signing & Capabilities → `+ Capability` → **App Groups** → `group.com.hagio.parkingSaver` 추가
3. File → New → Target → **Widget Extension** → 이름 `ParkingWidget`
   (Include Live Activity / Configuration Intent 체크 해제)
4. 생성된 `ParkingWidget` 폴더의 Swift 파일들을 지우고, 이 압축의 `ios/ParkingWidget/ParkingWidget.swift`로 교체
   (`@main`이 두 개면 빌드 오류가 나니 `ParkingWidgetBundle.swift`도 삭제)
5. **ParkingWidget** 타깃에도 같은 App Group `group.com.hagio.parkingSaver` 추가
6. ParkingWidget 타깃 → General → Minimum Deployments를 **iOS 17.0** 이상으로 (차량 선택 기능에 필요)
7. `ios/Runner/Info.plist`에 `ios/Runner_Info_plist_추가항목.xml`의 항목을 붙여넣기
8. Runner 타깃 → Build Phases에서 **Embed Foundation Extensions**가 **Run Script(Thin Binary)** 보다 위에 있도록 드래그
   (순서가 반대면 "Cycle inside Runner" 빌드 오류가 납니다)

> 위젯을 길게 눌러 **위젯 편집 → 차량**에서 표시할 차량을 고릅니다.
>
> iOS 홈 화면에는 2×1 크기의 위젯이 없어서 **small(2×2)** 으로 같은 내용을 보여 주고,
> 잠금 화면용 가로형(**accessoryRectangular**)도 지원합니다.

## 3-1. 앱 아이콘

- `assets/icon/app_icon.png` : 파란 그라데이션 배경 + 흰 위치 핀 안의 **P** (iOS 및 일반 아이콘)
- `assets/icon/app_icon_foreground.png` : Android 적응형 아이콘 전경 (배경색 `#2F6BFF`)
- 원본은 같은 폴더의 `.svg` 파일입니다.
- GitHub 빌드에서는 자동으로 적용되고, 로컬에서는 `dart run flutter_launcher_icons`를 한 번 실행하면 됩니다.

## 4. 층 추천 원리

- 저장할 때마다 `GPS 좌표 + 고도 + 기압 + 층`을 추천용 기록으로 보관합니다 (차량 정보를 지워도 유지, 최대 300개).
- 주차 정보 입력 화면을 열면 현재 위치에서 **80m 안**에 이전 기록이 있는지 찾습니다.
- 있으면 다음 순서로 예상 층을 계산해 **회색 버튼**으로 표시합니다.
  1. **3시간 이내 기록**과의 기압 차 → 높이 차 → 층 수 (한 층 ≈ 3m)
  2. 그보다 오래된 기록이면 GPS 고도 차로 계산
  3. 둘 다 안 되면 그 주차장에서 가장 자주 세운 층
- 기압은 날씨에 따라 계속 변하기 때문에(시간당 최대 약 1hPa ≈ 8m), 며칠 전 기록과의 기압 비교는 믿기 어려워 3시간 제한을 두었습니다. 주차장 층고, 반경, 시간 제한은 `lib/services/floor_recommender.dart` 상단 상수로 조절할 수 있습니다.

## 5. 색상

| 상태 | 색 |
|---|---|
| 선택한 층 | 블루 `#2F6BFF` + 흰 글씨 |
| 추천 층 | 회색 `#E5E7EB` + 진회색 글씨, 진한 테두리, "추천" 라벨 |
| 기본 | 흰 배경 + 옅은 테두리 |

블루는 회색 추천과 대비가 가장 분명하고 라이트/다크 모드 모두에서 잘 보여서 골랐습니다. `lib/theme.dart`의 `AppColors`에서 바꿀 수 있습니다.

## 6. 파일 구조

```
lib/
 ├─ main.dart                     앱 시작, 위젯 터치 처리
 ├─ theme.dart                    색상 · 테마 · 입력창 스타일
 ├─ models/car.dart               Car, ParkingInfo, FloorSample
 ├─ services/
 │   ├─ car_store.dart            상태 관리 (추가/수정/삭제/주차 저장)
 │   ├─ storage_service.dart      shared_preferences 저장
 │   ├─ location_service.dart     GPS (권한, 지하 신호 약할 때 마지막 위치)
 │   ├─ floor_recommender.dart    층 추천 계산
 │   └─ widget_service.dart       홈 위젯 데이터 전달
 ├─ screens/
 │   ├─ home_screen.dart          제목 · 차량 추가 · 차량 목록
 │   └─ parking_input_screen.dart 주차 정보 입력
 ├─ widgets/
 │   ├─ car_card.dart             차량 카드 (수정/삭제/주차 정보 지우기)
 │   └─ car_dialog.dart           차량 추가/수정 시트
 └─ utils/ floor_utils.dart, format.dart
```
