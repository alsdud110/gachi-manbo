# 같이만보 (gachi_manbo)

가족·친구와 그룹을 만들어 하루 목표 걸음(예: 10,000보)을 같이 확인하고, 못 채운 사람의 벌금을 계산해 보여주는 Flutter 앱.

- 패키지/번들 ID: `com.gachimanbo.app` (스토어에 올리면 바꿀 수 없다)
- 앱 표시 이름: 같이만보
- 플랫폼: Android, iOS (웹은 화면 확인용으로만 빌드)

## 저장소

- GitHub: https://github.com/alsdud110/gachi-manbo (private), 브랜치 `main`, 원격 `origin`.
- 이 폴더는 **독립 git 저장소**다. 상위 폴더(`D:\20210701\vscode`)에도 다른 프로젝트가 든 별도 저장소가 있으니, 반드시 이 폴더 안에서 git 명령을 실행한다.
- 커밋 작성자 이메일은 이 저장소에만 `alsdud110@naver.com` 으로 설정돼 있다(전역은 회사 메일이라 쓰지 않는다).
- **`git commit`/`git push` 는 Claude 가 실행할 수 없다.** 사용자가 직접 한다. 필요하면 실행할 명령을 알려 주기만 한다. 웹 업로드 등 다른 방법으로 우회하지 않는다.

## 확정한 결정

| 항목 | 결정 |
|---|---|
| 백엔드 | **Supabase** (Postgres + RLS + Edge Functions). 하루살이(`D:\20210701\vscode\basic\haru_sari`) 구조를 따른다 |
| 로그인 | **카카오 · 구글 · 애플**. Supabase 웹 로그인 + 애플은 ID 토큰. 하루살이 `lib/data/supabase_auth.dart` 가 참고 코드 |
| 걸음 연동 | `health` 패키지. 안드로이드 Health Connect, iOS HealthKit. 읽기 전용, 직접 입력한 걸음은 제외 |
| 푸시 | FCM(안드로이드) + APNs(iOS). 알림 4종: 아침 시작 / 저녁 현황 / 마감 2시간 전 / 자정 결과 |
| 정산 | **보여주기용 화면.** 앱은 돈을 보내거나 받거나 보관하지 않는다 (전자금융·사행성 규제 회피). 화면에도 그렇게 적어 둔다 |

## 아직 정하지 않은 것

- **Supabase 호스팅(운영) 위치.** 무료 플랜 활성 프로젝트 2개 한도에 걸려 새 프로젝트를 못 만들었다. 기존 두 프로젝트(`haru_sari`, `nagado`)는 **둘 다 출시된 앱이므로 절대 건드리지 않는다**(삭제·일시정지·스키마 추가 모두 금지). 출시용 위치는 나중에 정한다. 후보: Pro 업그레이드(사용자가 결제) 후 새 프로젝트 `gachi-manbo`(서울 ap-northeast-2).
- **개발은 로컬 Supabase(Docker)로 한다.** `supabase/migrations` 에 SQL 을 쌓고, 출시 직전에 호스팅 프로젝트에 올린다.
- 카카오 개발자 앱 등록(앱 키·패키지명·키 해시), 애플 개발자 설정(Sign in with Apple), 구글 SHA-1 등록.
- Firebase 프로젝트 `gachi-manbo` 는 이미 만들어 둠 (Spark 요금제, Firestore 서울 asia-northeast3 프로덕션 모드, 구글·애플 로그인 켜짐, 익명 로그인은 켜지 않음). Supabase 로 가면 Firestore·Auth 는 쓰지 않는다. FCM 용도로 남기거나 지운다(Firestore 위치는 바꿀 수 없다).
- 하루살이(`haru_sari`)는 카카오·구글을 앱에 SDK 없이 Supabase 웹 로그인으로, 애플은 ID 토큰으로 처리한다. 이 구조를 따른다. 단 하루살이의 `lib/config.dart` 같은 키 파일은 복사하지 않는다.

## 폴더 구조

```
lib/
  main.dart               앱 시작, Store 주입, 온보딩 게이트
  theme/tokens.dart       색·간격·글꼴 토큰 (화면에서 직접 색·크기를 쓰지 않는다)
  data/
    mock.dart             더미 그룹·정산·알림 문구
    store.dart            앱 상태(ChangeNotifier) + 입력 검사
    steps_service.dart    Health Connect / HealthKit 걸음 읽기
  ui/
    shell.dart            앱바 + 하단 탭 5개
    home_page.dart        오늘 걸음 + 나의 그룹
    group_page.dart       그룹 상세(멤버 현황)
    create_group_sheet.dart  그룹 만들기 시트
    settlement_page.dart  정산(보여주기용)
    notifications_page.dart  알림 4종 미리보기
    onboarding.dart       온보딩 3장
    common.dart           버튼·가는 선·진행선
    motion.dart           스낵바·토스트·팝업·시트·로딩
    text_anim.dart        텍스트 애니메이션 10종
    line_break.dart       한글 줄바꿈(keepAll, FlowText, BrokenText, FitLine)
test/mock_test.dart       단위·위젯 테스트
```

## 디자인 규칙 (app-polish)

- 방향: **새벽 운동장.** 먹색 바탕 + 형광 연두 포인트 1색, 카드 대신 가는 선, 그림자 없음, 모서리 4~8.
- 벌금 금액만 `AppColors.penalty`(주황). 다른 데 쓰지 않는다.
- 글꼴 2개: LINE Seed KR(문장) + Bricolage(숫자 전용, 한글에 쓰지 않는다). 크기는 12·14·16·20·24·28·48·72·96 만.
- 간격은 4의 배수, 화면 코드에서 색·크기 리터럴 금지.
- 이모지 장식·그라데이션·글래스 금지.
- 문구는 **해요체**로 통일. 느낌표·"~해 보세요!" 같은 상투어 금지. 오류 문구는 무엇이 안 됐는지 + 다음 행동.
- 본문은 `FlowText`, 제목은 `BrokenText`, 버튼·숫자는 `FitLine` 으로 줄바꿈을 지킨다. 목록 제목에는 `maxLines` + `ellipsis`.
- **스낵바·토스트는 앱바 바로 아래**에 뜬다(화면 중앙 아님). 스낵바 약 1.5초, 토스트 약 1.2초.
- 연동 전 걸음은 "예시"라고 화면에 밝힌다.

## 명령

```powershell
flutter pub get
flutter analyze        # 0건이어야 한다
flutter test           # 전부 통과해야 한다
flutter run
flutter build apk --debug
```

- `android/gradle.properties` 에 `kotlin.incremental=false` 가 있다. 프로젝트(D:)와 pub 캐시(C:)가 다른 드라이브라 Kotlin 증분 캐시가 깨지기 때문이다. 지우지 않는다.
- 안드로이드 `compileSdk 37`, `minSdk 26` (Health Connect 요구사항).
- iOS 는 Windows 에서 빌드할 수 없다. Mac 에서 Xcode 로 열어 서명 팀을 지정하고, Signing & Capabilities 에 HealthKit 이 켜져 있는지 확인한다. 최소 iOS 15.0.
- 웹 화면 확인은 프로젝트를 건드리지 않게 스크래치패드에 복사해서 빌드한다.

## 보안 지침 (조직 정책 — 항상 지킨다)

- **SQL 인젝션:** 항상 파라미터 바인딩. 사용자 입력을 SQL 문자열에 이어 붙이지 않는다. (Supabase RPC/SQL 함수에서도 `format(%L)`·바인딩만 쓴다.)
- **접근 제어:** 모든 테이블에 **RLS** 를 켜고, 소유자·그룹 멤버인지 서버(DB)에서 검증한다. ID 를 안다는 이유로 다른 사람 데이터를 읽을 수 없어야 한다.
- **입력 검증:** 클라이언트 검증과 별개로 **서버(DB 제약·함수)에서도** 길이·범위·형식을 검증한다. 앱의 `Store.groupError` 규칙(이름 20자, 목표 1,000~50,000, 벌금 0~100,000)을 DB 제약과 같게 맞춘다.
- **XSS/출력 이스케이프:** 사용자 입력(그룹 이름, 닉네임)을 HTML(메일·웹 페이지·푸시 본문 템플릿)에 넣을 때 이스케이프한다.
- **비밀정보:** API 키·서비스 키·토큰은 소스에 넣지 않는다. 환경변수·시크릿 매니저·git 제외 파일로 주입한다. **Supabase `service_role` 키는 앱에 절대 넣지 않는다.** (anon 키만 앱에 둔다.)
- **오류 노출:** 사용자 화면에는 일반화된 문구만. 스택·SQL·내부 경로는 `debugPrint`/서버 로그에만.
- **로깅:** 토큰·개인정보를 평문으로 남기지 않는다(마스킹).
- **세션:** 로그인 시 세션 갱신, 로그아웃·삭제 시 세션 정리.
- **오픈 리다이렉트:** 딥링크·로그인 `redirectTo` 는 허용 목록(고정 값)만.
- **응답 보안 헤더:** 웹/Edge Function 응답에 CSP, X-Frame-Options, X-Content-Type-Options, Referrer-Policy 를 공통 코드로 설정한다.
- **CSRF/파일 업로드/역직렬화:** 상태 변경 요청은 인증 토큰 필수, 업로드는 확장자 화이트리스트·용량 제한, 신뢰할 수 없는 데이터는 JSON 외 역직렬화 금지.

## 작업 원칙

- `git commit`/`git push` 는 조직 정책상 Claude 가 하지 않는다. 사용자가 직접 한다.
- 결제·약관 동의·계정 생성·비밀번호/인증 코드 입력은 사용자가 직접 한다. (Supabase Pro, Firebase Blaze, 카카오·애플 개발자 계정 등)
- 다른 앱(하루살이, nagado)의 프로젝트·DB 는 사용자 확인 없이 바꾸거나 지우지 않는다.
- 알려진 한계: 그룹 멤버의 걸음은 아직 더미, 내 걸음만 실기기에서 실제 값. 안드로이드 Health Connect 권한 창과 iOS 빌드는 실기기·Mac 에서 확인 전.

## 다음 할 일

1. Supabase 호스팅 위치 결정(위 "아직 정하지 않은 것").
2. 테이블 설계 + RLS: 프로필, 그룹, 멤버, 일별 걸음, 정산 기록.
3. 로그인 화면(카카오·구글·애플) + `supabase_flutter` 연동 (하루살이 코드를 같이만보 디자인에 맞춰 이식).
4. 자정 정산(pg_cron) + 푸시 4종(FCM).
5. 그룹 초대 코드, 그룹 멤버 걸음 서버 동기화.
