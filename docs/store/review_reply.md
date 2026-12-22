# App Review 답장 (2026-12-22, Guideline 2.1 Information Needed)

Resolution Center 답장과 App Review 정보의 메모 칸에 같은 내용을 넣는다. 영상은 답장에 첨부한다.

```
Thank you for the review. Here is the requested information.

1. Screen recording
Attached in App Review Information (gachimanbo-demo-build4.mp4): recorded on a physical iPhone (latest iOS) with build 1.0 (4). It starts from launching the app and shows onboarding, Sign in with Apple, setting a daily step goal, allowing Health access (steps, read only), creating a group and its invite code, the Notifications tab, changing the display name, and account deletion (Settings > 계정 삭제 / Delete account).

2. Purpose and audience
같이만보 (Gachi Manbo) is a walking app for families and friends in Korea. Users create a small group, share an invite code, and see each other's step count for today. At midnight the app records only whether each member reached the daily goal (met / not met). It helps people keep a daily walking habit by walking "together". There is no money, betting, penalty or purchase in the app. Audience: adults and teens (13+).

3. How to use / login
- Sign in with Apple works for review. A demo account is also provided in the Sign-In Information field (email + password). To use it, long-press the green "같이만보" label above the title on the login screen; a sign-in sheet opens.
- After login: tap "목표 정하기" to set a daily goal (1,000–50,000 steps), tap "+ 만들기" to create a group, open the group to see the invite code and members. Another account can join with "코드로 들어가기".
- Steps are read from HealthKit (read only). Tap "걸음 연동" on the home screen to allow access.
- Account deletion: Settings tab > 계정 삭제. This deletes the account and all step and group records.

4. External services
- Supabase (database and authentication)
- Sign in with Apple, Google Sign-In, Kakao Login (authentication)
- Apple HealthKit (reading step count, read only)
- Google AdMob (one banner ad, no tracking; ATT is not requested)

5. Regional differences
None. The app works the same in all regions where it is available (Korea, United States). The UI is in Korean.

6. Regulated industry / third-party material
Not applicable. The app is not a medical device and gives no medical advice. It does not include protected third-party content.

7. In-App Purchase
None. The app has no purchases.
```
