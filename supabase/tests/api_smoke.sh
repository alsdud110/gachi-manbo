#!/usr/bin/env bash
# 앱(lib/data/groups.dart)이 보내는 요청을 호스팅 서버에 그대로 보내 본다.
# 임시 익명 계정 2개(주인 A, 초대받는 B)를 만들고, 끝나면 delete_account 로 지운다(그룹·걸음도 같이 지워짐).
# 실행: bash supabase/tests/api_smoke.sh   (익명 로그인이 켜져 있어야 한다)
set -euo pipefail
cd "$(dirname "$0")/../.."
URL=$(sed -n "s/.*static const url = '\(.*\)';/\1/p" lib/config.dart)
KEY=$(sed -n "s/.*static const publishableKey = '\(.*\)';/\1/p" lib/config.dart)
DAY=$(TZ=Asia/Seoul date +%F)
fail=0
ok()  { echo "  OK   $1"; }
bad() { echo "  FAIL $1"; fail=1; }
j()   { python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

signup() { curl -sf -X POST "$URL/auth/v1/signup" -H "apikey: $KEY" -H "Content-Type: application/json" -d '{}' | j "d['access_token']"; }
api() {  # api 토큰 메서드 경로 [본문] [추가 헤더]
  curl -s -X "$2" "$URL/rest/v1/$3" -H "apikey: $KEY" -H "Authorization: Bearer $1" \
    -H "Content-Type: application/json" ${5:+-H "$5"} ${4:+-d "$4"}
}
A=$(signup); B=$(signup)
cleanup() { for t in "$A" "$B"; do api "$t" POST rpc/delete_account '{}' >/dev/null || true; done; }
trap cleanup EXIT

echo "1) A: 그룹 만들기 (insert ... returning)"
g=$(api "$A" POST groups '{"name":"스모크 테스트방","goal_steps":10000}' 'Prefer: return=representation')
GID=$(printf '%s' "$g" | j "d[0]['id']" 2>/dev/null) && ok "그룹 생성" || { bad "그룹 생성: $g"; exit 1; }
CODE=$(printf '%s' "$g" | j "d[0]['invite_code']")

echo "2) 입력 검사(서버)"
r=$(api "$A" POST groups '{"name":"x","goal_steps":999}')
[[ "$r" == *23514* ]] && ok "목표 999보 거절" || bad "목표 999보가 들어감: $r"

echo "3) A: 오늘 걸음 올리기 (upsert 두 번)"
uid_a=$(curl -sf "$URL/auth/v1/user" -H "apikey: $KEY" -H "Authorization: Bearer $A" | j "d['id']")
for n in 3000 3500; do
  r=$(api "$A" POST 'daily_steps?on_conflict=user_id,day' "{\"user_id\":\"$uid_a\",\"day\":\"$DAY\",\"steps\":$n}" 'Prefer: resolution=merge-duplicates')
  [ -z "$r" ] || bad "걸음 올리기($n): $r"
done
ok "걸음 upsert"

echo "4) B: 코드 받기 전엔 안 보이고, 코드로 들어가면 보인다"
[ "$(api "$B" GET "groups?select=id&id=eq.$GID")" = "[]" ] && ok "가입 전 안 보임" || bad "가입 전에 보임"
r=$(api "$B" POST rpc/join_group "{\"code\":\"$(echo "$CODE" | tr A-Z a-z)\"}")
[ "$r" = "\"$GID\"" ] && ok "초대 코드로 가입(소문자)" || bad "가입 실패: $r"
r=$(api "$B" POST rpc/join_group '{"code":"ZZZZZZZZ"}')
[[ "$r" == *P0002* ]] && ok "없는 코드 거절" || bad "없는 코드: $r"

echo "5) B: 앱의 그룹 목록 요청 그대로"
r=$(api "$B" GET 'groups?select=id,name,goal_steps,invite_code,owner_id,group_members(user_id,profiles(nickname))&order=created_at')
n=$(printf '%s' "$r" | j "len(d[0]['group_members'])" 2>/dev/null || echo "?")
[ "$n" = "2" ] && ok "그룹 1개, 멤버 2명, 닉네임 포함" || bad "그룹 목록: $r"
r=$(api "$B" GET "daily_steps?select=user_id,steps&day=eq.$DAY")
[[ "$r" == *3500* ]] && ok "A 의 오늘 걸음 3,500 보임" || bad "걸음 목록: $r"

echo "6) 남의 걸음 쓰기 막힘"
r=$(api "$B" POST daily_steps "{\"user_id\":\"$uid_a\",\"day\":\"$DAY\",\"steps\":99999}")
[[ "$r" == *42501* ]] && ok "B 가 A 걸음 못 씀" || bad "남의 걸음 씀: $r"

echo "7) 이름 바꾸기·어제 결과 읽기"
uid_b=$(curl -sf "$URL/auth/v1/user" -H "apikey: $KEY" -H "Authorization: Bearer $B" | j "d['id']")
r=$(api "$B" PATCH "profiles?id=eq.$uid_b" '{"nickname":"스모크B"}' 'Prefer: return=representation')
[[ "$r" == *스모크B* ]] && ok "내 이름 바꿈" || bad "이름 바꾸기: $r"
r=$(api "$B" PATCH "profiles?id=eq.$uid_a" '{"nickname":"탈취"}' 'Prefer: return=representation')
[ "$r" = "[]" ] && ok "남의 이름은 못 바꿈" || bad "남의 이름 바뀜: $r"
r=$(api "$B" PATCH "profiles?id=eq.$uid_b" '{"nickname":"가가가가가가가가가가가가가가가가가가가가가"}')
[[ "$r" == *23514* ]] && ok "21자 이름 거절" || bad "21자 이름: $r"
r=$(api "$B" PATCH "profiles?id=eq.$uid_b" '{"goal_steps":7000}' 'Prefer: return=representation')
[[ "$r" == *7000* ]] && ok "개인 목표 7,000 저장" || bad "개인 목표: $r"
r=$(api "$B" PATCH "profiles?id=eq.$uid_b" '{"goal_steps":999}')
[[ "$r" == *23514* ]] && ok "개인 목표 999 거절" || bad "개인 목표 999: $r"
r=$(api "$B" GET "settlements?select=group_id,user_id,met&day=eq.$(TZ=Asia/Seoul date -v-1d +%F)")
[ "$r" = "[]" ] && ok "어제 결과 읽기(아직 없음)" || bad "어제 결과: $r"

echo "8) B: 그룹 나가기 → A: 그룹 삭제"
r=$(api "$B" DELETE "group_members?group_id=eq.$GID&user_id=eq.$uid_b" '' 'Prefer: return=representation')
[[ "$r" == *"$uid_b"* ]] && ok "B 나가기" || bad "B 나가기: $r"
[ "$(api "$B" GET "groups?select=id&id=eq.$GID")" = "[]" ] && ok "나간 뒤 그룹 안 보임" || bad "나간 뒤에도 보임"
r=$(api "$B" DELETE "groups?id=eq.$GID" '' 'Prefer: return=representation')
[ "$r" = "[]" ] && ok "주인 아니면 그룹 못 지움" || bad "남이 그룹 지움: $r"
r=$(api "$A" DELETE "groups?id=eq.$GID" '' 'Prefer: return=representation')
[[ "$r" == *"$GID"* ]] && ok "주인이 그룹 지움" || bad "그룹 삭제: $r"

[ $fail = 0 ] && echo "모두 통과 (임시 계정은 지움)" || { echo "실패 항목 있음"; exit 1; }
