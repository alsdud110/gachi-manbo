# 스토어 등록 자료 (2026-12-22)

> 기능·숫자는 코드에서 확인한 것만 쓴다(목표 1,000~50,000걸음, 그룹 이름 20자, 알림 4개, 자정 달성/미달 기록).
> 벌금·정산·내기는 없다. 문구에 넣지 않는다.

## 1. 공통

| 항목 | 값 |
|---|---|
| 카테고리 | 건강 및 피트니스 (iOS 보조: 라이프스타일) / Play: 건강/피트니스 |
| 가격 | 무료 (하단 배너 광고) |
| 지원 URL / 개인정보처리방침 URL / 마케팅 URL | `https://alsdud110.github.io/gachi-manbo/privacy/` |
| 계정 삭제 안내 | 앱 설정 → 계정 삭제, 웹 `https://alsdud110.github.io/gachi-manbo/privacy/#delete` |
| 문의 메일 | alsdudlove010@gmail.com |
| 저작권 | 2026 Minyeong Hwang |
| app-ads.txt | `https://alsdud110.github.io/app-ads.txt` (계정 공용, 할 일 없음) |

## 2. App Store (iOS)

**이름** (30자)
```
같이만보 - 함께 걷는 걸음 기록
```

**부제** (30자)
```
가족·친구와 오늘 걸음을 같이 확인해요
```

**키워드** (100바이트, 이름·부제 단어 제외)
```
만보기,걷기,산책,만보,챌린지,운동,그룹,건강,다이어트,습관,피트니스
```

**프로모션 텍스트** (170자)
```
오늘 몇 걸음 걸었는지, 가족과 친구도 같이 봐요. 그룹을 만들고 초대 코드를 보내면 바로 시작해요.
```

**설명**
```
혼자 걸으면 미루게 되는 하루 걸음, 같이 보면 달라져요.

같이만보는 가족·친구와 그룹을 만들어 서로 오늘 몇 걸음 걸었는지 확인하는 앱이에요.

■ 내 하루 목표
- 하루 목표 걸음을 1,000~50,000걸음 사이에서 정해요.
- 걸음은 건강 앱(HealthKit)에서 읽어 와요. 읽기만 하고 고치지 않아요.
- 직접 입력한 걸음은 빼고 셉니다.

■ 그룹으로 같이
- 그룹을 만들면 초대 코드가 생겨요. 코드를 보내면 가족·친구가 바로 들어와요.
- 그룹 멤버의 오늘 걸음을 한 화면에서 봐요.
- 밤 12시가 지나면 그날 목표를 채웠는지(달성/미달)만 기록해요.
- 혼자 써도 돼요. 그룹 없이 내 목표만 정해도 됩니다.

■ 하루 네 번 알림
아침 8시, 저녁 6시, 밤 10시, 자정에 휴대폰이 직접 알려줘요. 알림 탭에서 켜고 끌 수 있어요.

■ 간편 로그인
카카오, 구글, Apple로 시작해요. 설정에서 언제든 계정을 지울 수 있고, 지우면 걸음·그룹 기록도 같이 지워져요.

같이만보는 돈을 걸거나 주고받는 기능이 없어요. 걸음을 같이 보고 응원하는 앱이에요.
```

**심사 메모**
```
Sign in with Apple, Google, or Kakao is required to use the app. Please use Sign in with Apple — no demo account is needed.

How to test:
1. After login, tap "목표 정하기" (set goal) on the home screen and enter a daily step goal (e.g. 8000).
2. Tap "+ 만들기" to create a group. An invite code is shown on the group screen; another account can join with "코드로 들어가기".
3. Steps are read from HealthKit (read only). Tap "걸음 연동" on the home screen to allow access.
4. Account deletion: 설정 (Settings) tab → 계정 삭제 (Delete account).

The app does not handle money. There are no bets, penalties or payments. Ads: a single AdMob banner above the tab bar. No tracking (ATT is not requested).
```

## 3. Google Play

**앱 이름** (30자)
```
같이만보 - 함께 걷는 걸음 기록
```

**간단한 설명** (80자)
```
가족·친구와 그룹을 만들어 오늘 몇 걸음 걸었는지 같이 확인해요.
```

**자세한 설명** — App Store 설명과 같다. "건강 앱(HealthKit)" → "Health Connect" 로 바꿔 쓴다.

## 4. 등록 기록 (2026-12-22)

| 항목 | 값 |
|---|---|
| App Store Connect 앱 ID | 6850619794 (SKU gachimanbo-ios-001, 한국·미국, 무료, 건강 및 피트니스/라이프스타일) |
| iOS 1.0 | 빌드 1 심사 제출 → 2.1 정보 요청 반려(실기기 녹화·7개 답변 요구) → 답장 + 녹화(gachimanbo-demo-build4.mp4) 첨부, **빌드 4로 재제출(2026-12-22 23:03)**. 로그인 정보 review@gachimanbo.app(비밀번호는 대표가 입력). 답장 원문 `docs/store/review_reply.md`. TestFlight 내부 그룹 `testflight`(alsdudlove010@gmail.com) |
| iOS 1.0.1 | 1.0 은 판매 중. 1.0.1(빌드 5) 버전 f2a15465-255d-48c7-8fe0-5cb72de70991, 심사 제출 2026-12-25(reviewSubmission cb56c1eb-…), 승인 후 자동 출시. 새 기능: 홈 화면 그룹 위젯·그룹 편집·애플 이름 수정. 심사 정보·데모 계정은 1.0 것 그대로 |
| iOS 규정 준수 | 규제 대상 의료 기기 "아니요"(건강 카테고리라 필수) |
| Play 앱 ID | 4973117340800223330 (건강/운동) |
| Play 내부 테스트 | 2 (1.0.0) 출시됨(심사용 로그인 포함, 2026-12-22), 테스터 목록 "테스터"(4명). 참여 https://play.google.com/apps/testing/com.gachimanbo.app |
| Play 앱 콘텐츠 | 11개 선언 모두 완료(로그인 세부정보: Review account / review@gachimanbo.app, 비밀번호는 대표만 앎). 타겟층 13세 이상, 콘텐츠 등급 전체이용가 |
| Play 비공개 테스트(Alpha) | 4 (1.0.0)(2026-12-22 교체·검토 제출, 스크린샷 4장 교체 포함), 대한민국, 테스터 "테스트1127"(57) + "테스터"(4), 의견 alsdudlove010@gmail.com. **2026-12-22 검토 제출**. 12명 이상 참여 상태로 14일 지나면 프로덕션 신청 가능 |
| Play 비공개 테스트 1.0.1 | 5 (1.0.1) Alpha 새 버전(출시 노트 ko-KR 3줄), **2026-12-25 검토 제출**. release APK 에뮬레이터 실행·위젯 배치에서 FATAL 없음 확인 |
| 심사용 로그인 | 로그인 화면의 '같이만보' 글자를 **길게 누르면** 이메일·비밀번호 시트. 계정은 대표가 Supabase → Authentication → Users → Add user(Auto Confirm)로 만든 1개. 비밀번호는 Play 로그인 세부정보에 대표가 직접 입력(문서·채팅에 적지 않는다) |
| Play 앱 서명 키 SHA-1 | 35:A6:EC:1D:E9:9B:D2:CD:54:C0:AA:6F:0C:12:6F:FE:F6:74:27:6F |
| AdMob | Android ~1853024058 · iOS ~1322541017, 배너 /8987765273 · /3471714716 |
| Google 로그인 클라이언트 | 웹 recl7v8…, iOS ut4vf4t…, Android 업로드 키 8p26u7e…(75:92:…:7C:25), 디버그 키 6cgcrvm…(02:62:…:D6:49), Play 앱 서명 키 9fhekq1…(35:A6:…:27:6F) |
| 업로드 키 | `android/upload-keystore.jks` + `android/key.properties` (git 제외, **대표가 따로 백업**) |

### 다시 올리는 법
- pubspec `version` 빌드 번호(+N)를 올린다.
- iOS: `flutter build ipa --release` → `xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive -exportOptionsPlist <ExportUpload.plist: app-store-connect / upload / 5G27CPCN56 / automatic> -allowProvisioningUpdates`.
- Android: `flutter build appbundle --release` → Play Console 트랙에 업로드(10MB 넘으면 release-app 스킬의 분할 업로드).
- 스크린샷: `integration_test/store_test.dart` + release-app 스킬 `capture.sh`·`frame.py`(배경 #1B211C, 글자 #F1F0EA, 강조 #B8F04A, 글꼴 LINE Seed KR).
