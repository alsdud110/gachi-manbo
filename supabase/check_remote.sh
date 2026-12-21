#!/usr/bin/env bash
# 호스팅 Supabase(같이만보)가 supabase/config.jsonc·migrations 와 같은 상태인지 확인한다. 아무것도 바꾸지 않는다(읽기만).
# 공개용 publishable 키만 쓴다. 실행: bash supabase/check_remote.sh
set -euo pipefail
cd "$(dirname "$0")/.."

URL=$(sed -n "s/.*static const url = '\(.*\)';/\1/p" lib/config.dart)
KEY=$(sed -n "s/.*static const publishableKey = '\(.*\)';/\1/p" lib/config.dart)
fail=0
# 응답의 오류 코드만 뽑는다. 목록(배열)이 오면 OPEN, 빈 응답이면 NO_RESPONSE.
code_of() { python3 -c "
import json, sys
try: d = json.load(sys.stdin)
except Exception: print('NO_RESPONSE'); sys.exit()
print(d.get('code', '') if isinstance(d, dict) else 'OPEN')"; }
ok()  { echo "  OK   $1"; }
bad() { echo "  FAIL $1"; fail=1; }

echo "1) config.jsonc 형식"
python3 - <<'PY' && ok "config.jsonc 를 읽을 수 있음" || bad "config.jsonc 형식 오류"
import json, re
lines = [l for l in open('supabase/config.jsonc') if not l.strip().startswith('//')]
text = re.sub(r',(\s*[}\]])', r'\1', ''.join(lines))
c = json.loads(text)
ext = c['auth']['external']
assert c['auth']['enable_anonymous_sign_ins'] is True
assert 'com.gachimanbo.app://login-callback' in c['auth']['additional_redirect_urls']
assert all(ext[p]['enabled'] for p in ('kakao', 'google', 'apple'))
PY

echo "2) 호스팅 로그인 설정 ($URL)"
settings=$(curl -sf "$URL/auth/v1/settings" -H "apikey: $KEY") || { bad "설정을 읽지 못함"; settings='{}'; }
for p in kakao google apple anonymous_users; do
  v=$(printf '%s' "$settings" | python3 -c "import json,sys; print(json.load(sys.stdin).get('external',{}).get('$p'))")
  [ "$v" = "True" ] && ok "$p 켜짐" || bad "$p 꺼짐 ($v)"
done

echo "3) 마이그레이션이 호스팅에 적용됐는지"
# delete_account 는 로그인한 사람만 부를 수 있다. 익명 키로 부르면 '권한 없음'이 와야 하고, '함수 없음'이면 미적용이다.
code=$(curl -s -X POST "$URL/rest/v1/rpc/delete_account" -H "apikey: $KEY" -H "Content-Type: application/json" -d '{}' \
  | code_of)
case "$code" in
  42501) ok "delete_account 있음 (익명 호출은 막힘)" ;;
  PGRST202) bad "delete_account 없음 → supabase/migrations/20261221000000_delete_account.sql 실행 필요" ;;
  *) bad "delete_account 확인 실패 (code=$code)" ;;
esac

echo "4) 핵심 테이블·함수 (20261221010000_core_schema.sql)"
# 로그인 전(anon)은 모든 테이블이 막혀 있어야 한다: '권한 없음'(42501)이면 있음+막힘, PGRST205 면 테이블 없음.
for t in profiles groups group_members daily_steps settlements; do
  code=$(curl -s "$URL/rest/v1/$t?select=*&limit=1" -H "apikey: $KEY" \
    | code_of)
  case "$code" in
    42501) ok "$t 있음 (로그인 전 접근 막힘)" ;;
    OPEN) bad "$t 가 로그인 없이 읽힘" ;;
    *) bad "$t 확인 실패 (code=$code)" ;;
  esac
done
# 함수는 맞는 인자로 불러야 찾아진다. 로그인 전이면 '권한 없음'(42501), 함수가 없으면 PGRST202.
for call in 'join_group|{"code":"AAAAAAAA"}' 'rotate_invite_code|{"gid":"00000000-0000-0000-0000-000000000000"}'; do
  f=${call%%|*}; body=${call#*|}
  code=$(curl -s -X POST "$URL/rest/v1/rpc/$f" -H "apikey: $KEY" -H "Content-Type: application/json" -d "$body" \
    | code_of)
  [ "$code" = "42501" ] && ok "$f 있음 (로그인 전 호출 막힘)" || bad "$f 확인 실패 (code=$code)"
done
# 정산 규칙·RLS 전체 검사는 supabase/tests/core_schema_test.sql 을 SQL Editor 에서 실행한다(마지막 줄 ALL PASSED).

[ $fail = 0 ] && echo "모두 통과" || { echo "실패 항목 있음"; exit 1; }
