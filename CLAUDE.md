# 같이만보 (gachi_manbo)

가족·친구와 그룹을 만들어 서로 오늘 몇 보 걸었는지 보고, 밤 12시가 지나면 그날 목표를 채웠는지(달성/미달)만 기록하는 Flutter 앱. 벌금·정산은 없다(2026-12-21 대표 결정).

- 패키지/번들 ID: `com.gachimanbo.app` (스토어에 올리면 바꿀 수 없다)
- 앱 표시 이름: 같이만보
- 플랫폼: Android, iOS (웹은 화면 확인용으로만 빌드)

## 저장소

- GitHub: https://github.com/alsdud110/gachi-manbo (private), 브랜치 `main`, 원격 `origin`.
- 이 폴더는 **독립 git 저장소**다. 상위 폴더(`D:\20210701\vscode`)에도 다른 프로젝트가 든 별도 저장소가 있으니, 반드시 이 폴더 안에서 git 명령을 실행한다.
- 커밋 작성자 이메일은 이 저장소에만 `alsdud110@naver.com` 으로 설정돼 있다(전역은 회사 메일이라 쓰지 않는다).
- **`git commit`/`git push` 는 대표가 시키면 Claude 가 직접 한다**(2026-12-21 대표 결정으로 바꿈). 이 폴더 안에서 `main` 에, 저장소 로컬 작성자(alsdud110@naver.com)로 한다. 강제 푸시(`--force`)·히스토리 고쳐쓰기는 하지 않는다. 커밋 전에 비밀값(키·토큰·`supabase/.env`)이 섞이지 않았는지 확인한다.

## 확정한 결정

| 항목 | 결정 |
|---|---|
| 백엔드 | **Supabase** (Postgres + RLS + Edge Functions). 하루살이(`D:\20210701\vscode\basic\haru_sari`) 구조를 따른다 |
| 로그인 | **카카오 · 구글 · 애플**. Supabase 웹 로그인 + 애플은 ID 토큰. 하루살이 `lib/data/supabase_auth.dart` 가 참고 코드 |
| 걸음 연동 | `health` 패키지. 안드로이드 Health Connect, iOS HealthKit. 읽기 전용, 직접 입력한 걸음은 제외 |
| 광고 | AdMob **표준 배너(320×50) 1개**, 하단 탭바 바로 위(홈·그룹·알림·설정). 디버그는 늘 Google 테스트 광고. 실제 ID: `lib/config.dart` `AdConfig`(배너 단위 Android /8987765273 · iOS /3471714716) + AndroidManifest·Info.plist(앱 ID Android ~1853024058 · iOS ~1322541017). AdMob 앱은 스토어 연결 전이라 '검토 필요' — 출시 후 AdMob 에서 스토어를 연결해야 광고 제한이 풀린다. 하루살이와 같은 구성(2026-12-22) |
| 알림 | **서버 푸시 없음.** `flutter_local_notifications` 로 이 휴대폰이 매일 08:00·18:00·22:00·00:00 에 직접 띄운다(문구는 내 목표·그룹 수로 만들고, 앱을 열 때마다 다시 예약). 알림 탭에서 켜고 끈다(2026-12-21 대표 결정) |
| 벌금 | **없음.** 그룹은 이름·목표 걸음만. 자정에 달성/미달만 기록(`settlements.met`) |

## 아직 정하지 않은 것

- **Supabase 프로젝트:** `gachi-manbo` (ref `qszvzlijbyrovyfpookm`) 를 만들었다. URL·publishable 키는 `lib/config.dart`. Redirect URL `com.gachimanbo.app://login-callback` 등록, 익명 로그인(개발 빌드 전용 버튼) 켜짐, `delete_account` 함수 적용됨.
- ~~Supabase 호스팅(운영) 위치.~~ (위 프로젝트로 결정) 무료 플랜 활성 프로젝트 2개 한도에 걸려 새 프로젝트를 못 만들었다. 기존 두 프로젝트(`haru_sari`, `nagado`)는 **둘 다 출시된 앱이므로 절대 건드리지 않는다**(삭제·일시정지·스키마 추가 모두 금지). 출시용 위치는 나중에 정한다. 후보: Pro 업그레이드(사용자가 결제) 후 새 프로젝트 `gachi-manbo`(서울 ap-northeast-2).
- **개발은 로컬 Supabase(Docker)로 한다.** `supabase/migrations` 에 SQL 을 쌓고, 출시 직전에 호스팅 프로젝트에 올린다.
- 카카오 개발자 앱 등록(앱 키·패키지명·키 해시), 애플 개발자 설정(Sign in with Apple), 구글 SHA-1 등록.
- Firebase 프로젝트 `gachi-manbo` 는 이미 만들어 둠 (Spark 요금제, Firestore 서울 asia-northeast3 프로덕션 모드, 구글·애플 로그인 켜짐, 익명 로그인은 켜지 않음). Supabase 로 가면 Firestore·Auth 는 쓰지 않는다. FCM 용도로 남기거나 지운다(Firestore 위치는 바꿀 수 없다).
- 하루살이(`haru_sari`)는 카카오·구글을 앱에 SDK 없이 Supabase 웹 로그인으로, 애플은 ID 토큰으로 처리한다. 이 구조를 따른다. 단 하루살이의 `lib/config.dart` 같은 키 파일은 복사하지 않는다.

## 개인정보 처리방침

- `docs/privacy/index.html`(한·영) → GitHub Pages `https://alsdud110.github.io/gachi-manbo/privacy/` (main, /docs). 계정 삭제 안내는 `#delete`.
- 앱 설정 탭 맨 아래 링크(`AppLinks.privacy`, `lib/config.dart`). 스토어 등록에도 같은 주소.
- 처리 항목(걸음 수·그룹·알림 등)이 바뀌면 이 페이지와 시행일을 같이 고친다. 페이지에 없는 기능을 적지 않는다.

## 폴더 구조

```
lib/
  main.dart               앱 시작, Store 주입, 온보딩 게이트
  theme/tokens.dart       색·간격·글꼴 토큰 (화면에서 직접 색·크기를 쓰지 않는다)
  config.dart             Supabase URL·publishable 키(공개값), 로그인 복귀 주소
  data/
    auth.dart             로그인(카카오·구글 웹 로그인, 애플 ID 토큰, 개발용 익명) + 로그아웃·계정 삭제
    groups.dart           그룹·멤버 모델 + 서버(GroupRepo: 그룹 목록·만들기·초대 코드·걸음 올리기)
    mock.dart             숫자 표기(comma)
    reminders.dart        하루 알림 4개 문구(dailyNotes) + 이 휴대폰에서 예약(LocalReminders)
    store.dart            앱 상태(ChangeNotifier) + 입력 검사. 앱을 열 때·돌아올 때 걸음 올리기 → 그룹 받기
    steps_service.dart    Health Connect / HealthKit 걸음 읽기
    home_widgets.dart     홈 화면 그룹 위젯에 넘기는 값(home_widget, 앱 그룹 group.com.gachimanbo.app, 키 gachi). 앱을 열 때 갱신
  ui/
    shell.dart            앱바 + 하단 탭 3개(홈·알림·설정)
    home_page.dart        오늘 걸음 + 나의 그룹
    group_page.dart       그룹 상세(주인은 앱바 "편집"으로 이름·목표 변경, 초대 코드 복사, 어제 달성/미달, 멤버 오늘 걸음, 나가기·주인은 삭제)
    create_group_sheet.dart  그룹 만들기 · 코드로 들어가기 · 내 하루 목표 시트
    login_page.dart       로그인(하루살이와 같은 브랜드 버튼)
    settings_page.dart    내 이름 바꾸기, 걸음 연동 상태, 계정(로그아웃·계정 삭제)
    notifications_page.dart  알림 켜기·끄기 + 4개 문구 미리보기
    onboarding.dart       온보딩 3장
    coach_guide.dart      처음 홈에서 실제 버튼을 하나씩 짚어주는 사용법 안내(기기마다 한 번, prefs `guide_seen`)
    banner_slot.dart      하단 AdMob 표준 배너 320×50(광고 단위 없거나 못 불러오면 자리 없음)
    common.dart           버튼·가는 선·진행선
    motion.dart           스낵바·토스트·팝업·시트·로딩
    text_anim.dart        텍스트 애니메이션 10종
    line_break.dart       한글 줄바꿈(keepAll, FlowText, BrokenText, FitLine)
ios/GroupWidget/          iOS 위젯 확장(GroupWidgetExtension, iOS 17+, 위젯 편집에서 그룹 고르기)
android/.../GroupWidgetProvider.kt · GroupWidgetConfigActivity.kt  안드로이드 위젯(놓을 때 그룹 고르기)
test/mock_test.dart       단위·위젯 테스트
```

## 디자인 규칙 (app-polish)

- 방향: **새벽 운동장.** 먹색 바탕 + 형광 연두 포인트 1색, 카드 대신 가는 선, 그림자 없음, 모서리 4~8.
- 글꼴 2개: LINE Seed KR(문장) + Bricolage(숫자 전용, 한글에 쓰지 않는다). 크기는 12·14·16·20·24·28·48·72·96 만.
- 간격은 4의 배수, 화면 코드에서 색·크기 리터럴 금지.
- 이모지 장식·그라데이션·글래스 금지.
- 문구는 **해요체**로 통일. 느낌표·"~해 보세요!" 같은 상투어 금지. 오류 문구는 무엇이 안 됐는지 + 다음 행동.
- 본문은 `FlowText`, 제목은 `BrokenText`, 버튼·숫자는 `FitLine` 으로 줄바꿈을 지킨다. 목록 제목에는 `maxLines` + `ellipsis`.
- **스낵바·토스트는 앱바 바로 아래**에 뜬다(화면 중앙 아님). 스낵바 약 1.5초, 토스트 약 1.2초.
- 걸음 연동 전에는 0보로 보이고 "걸음 연동 전"이라고 밝힌다. 화면에 지어낸 숫자(예시 걸음·기본 목표)를 넣지 않는다.

## 명령

```powershell
flutter pub get
flutter analyze        # 0건이어야 한다
flutter test           # 전부 통과해야 한다
flutter run
flutter build apk --debug
```

- `bash supabase/check_remote.sh` — 호스팅 Supabase 가 `supabase/config.jsonc`(로그인 설정)·migrations 와 같은지 읽기만 해서 확인한다. 대시보드에서 설정을 바꾸면 config.jsonc 도 같이 고친다. 비밀값은 `supabase/.env`(git 제외, `.env.example` 참고).
- `android/gradle.properties` 에 `kotlin.incremental=false` 가 있다. 프로젝트(D:)와 pub 캐시(C:)가 다른 드라이브라 Kotlin 증분 캐시가 깨지기 때문이다. 지우지 않는다.
- 안드로이드 `compileSdk 37`, `minSdk 26` (Health Connect 요구사항).
- iOS 는 Windows 에서 빌드할 수 없다. Mac 에서 Xcode 로 열어 서명 팀을 지정하고, Signing & Capabilities 에 HealthKit 이 켜져 있는지 확인한다. 최소 iOS 15.0.
- 웹 화면 확인은 프로젝트를 건드리지 않게 스크래치패드에 복사해서 빌드한다.

## 보안 지침 (조직 정책 — 항상 지킨다)

- **SQL 인젝션:** 항상 파라미터 바인딩. 사용자 입력을 SQL 문자열에 이어 붙이지 않는다. (Supabase RPC/SQL 함수에서도 `format(%L)`·바인딩만 쓴다.)
- **접근 제어:** 모든 테이블에 **RLS** 를 켜고, 소유자·그룹 멤버인지 서버(DB)에서 검증한다. ID 를 안다는 이유로 다른 사람 데이터를 읽을 수 없어야 한다.
- **입력 검증:** 클라이언트 검증과 별개로 **서버(DB 제약·함수)에서도** 길이·범위·형식을 검증한다. 앱의 `Store.groupError` 규칙(이름 20자, 목표 1,000~50,000)을 DB 제약과 같게 맞춘다.
- **XSS/출력 이스케이프:** 사용자 입력(그룹 이름, 닉네임)을 HTML(메일·웹 페이지·푸시 본문 템플릿)에 넣을 때 이스케이프한다.
- **비밀정보:** API 키·서비스 키·토큰은 소스에 넣지 않는다. 환경변수·시크릿 매니저·git 제외 파일로 주입한다. **Supabase `service_role` 키는 앱에 절대 넣지 않는다.** (anon 키만 앱에 둔다.)
- **오류 노출:** 사용자 화면에는 일반화된 문구만. 스택·SQL·내부 경로는 `debugPrint`/서버 로그에만.
- **로깅:** 토큰·개인정보를 평문으로 남기지 않는다(마스킹).
- **세션:** 로그인 시 세션 갱신, 로그아웃·삭제 시 세션 정리.
- **오픈 리다이렉트:** 딥링크·로그인 `redirectTo` 는 허용 목록(고정 값)만.
- **응답 보안 헤더:** 웹/Edge Function 응답에 CSP, X-Frame-Options, X-Content-Type-Options, Referrer-Policy 를 공통 코드로 설정한다.
- **CSRF/파일 업로드/역직렬화:** 상태 변경 요청은 인증 토큰 필수, 업로드는 확장자 화이트리스트·용량 제한, 신뢰할 수 없는 데이터는 JSON 외 역직렬화 금지.

## 작업 원칙

- `git commit`/`git push` 는 대표가 시킬 때 Claude 가 한다(위 '저장소' 참고). 시키지 않았으면 하지 않는다.
- 결제·약관 동의·계정 생성·비밀번호/인증 코드 입력은 사용자가 직접 한다. (Supabase Pro, Firebase Blaze, 카카오·애플 개발자 계정 등)
- 다른 앱(하루살이, nagado)의 프로젝트·DB 는 사용자 확인 없이 바꾸거나 지우지 않는다.
- 알려진 한계: 멤버 걸음은 각자 앱을 열 때 올라간다(백그라운드 동기화 없음). 안드로이드 Health Connect 권한 창과 iOS 빌드는 실기기·Mac 에서 확인 전.

## 출시 상태 (2026-12-25)

- iOS 1.0(빌드 4) 판매 중. **1.0.1(빌드 5)** 심사 대기(2026-12-25 제출, 승인 후 자동 출시) — 홈 화면 그룹 위젯, 그룹 편집, 애플 로그인 이름 수정.
- Android 1.0.1(5) 비공개 테스트(Alpha) 검토 제출(2026-12-25). 1.0.0(4)은 비공개 테스터에게 배포 중. 자세한 값·다시 올리는 법은 `docs/store/listing.md`.
- iOS 위젯 확장(`com.gachimanbo.app.GroupWidget`)과 앱 그룹 `group.com.gachimanbo.app` 은 Xcode 자동 서명으로 등록됐다(archive·업로드 성공).
- Google 로그인은 앱 기본 방식(`google_sign_in` + `signInWithIdToken`, nonce 포함)으로 바꿨다. Android 는 업로드 키·디버그 키·Play 앱 서명 키 SHA-1 클라이언트가 각각 Google Cloud 에 있다.
- 스토어 심사용 로그인: 로그인 화면 '같이만보' 글자 길게 누르기 → 이메일·비밀번호(`AuthService.signInReview`). 가입 화면은 없고 계정은 Supabase 에서 만든 것만.
- 출시 서명: `android/key.properties` + `android/upload-keystore.jks`(git 제외). 잃어버리면 Play 업데이트를 못 올린다.

## 다음 할 일

1. Play 비공개 테스트 검토 통과 확인 → 테스터 12명 이상 참여 상태로 14일(2027-01-05 이후) → 프로덕션 액세스 신청.
2. 출시 뒤 AdMob 에서 두 앱에 스토어 연결(그 전엔 광고 제한).

서버(호스팅 `qszvzlijbyrovyfpookm`)에 적용 완료: `supabase/migrations/` 네 파일(계정 삭제, 개인 목표 profiles.goal_steps, 핵심 스키마 — 프로필·그룹·멤버·일별 걸음·자정 기록 + RLS + 초대 코드 + 매일 KST 00:05 달성/미달 기록 pg_cron, 벌금 제거). 검사: `bash supabase/check_remote.sh`(읽기 전용), `bash supabase/tests/api_smoke.sh`(앱이 보내는 요청 그대로, 임시 익명 계정 만들고 지움), `supabase/tests/core_schema_test.sql`(SQL Editor 에서 실행, rollback 이라 데이터 안 남음, 결과 ALL PASSED).
