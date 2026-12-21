-- 핵심 스키마 검사. 가짜 사용자 3명(A 주인, B 초대받은 멤버, C 남)으로 RLS·입력 검사·초대·자정 기록을 확인한다.
-- 한 트랜잭션 안에서 돌고 마지막에 rollback 하므로 데이터가 남지 않는다. 실패하면 그 자리에서 오류로 멈춘다.
-- 실행: Supabase SQL Editor 에 통째로 붙여 넣고 Run. 마지막 줄 결과가 'ALL PASSED' 면 통과.
begin;

-- 가짜 사용자
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', '{"name":"주인A"}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', '{"nickname":"멤버B"}'),
  ('00000000-0000-0000-0000-00000000000c', 'c@test.local', '{}');

do $$ begin
  assert (select nickname from public.profiles where id = '00000000-0000-0000-0000-00000000000a') = '주인A', '프로필 자동 생성(이름)';
  assert (select nickname from public.profiles where id = '00000000-0000-0000-0000-00000000000c') = '걷는 사람', '프로필 기본 닉네임';
end $$;

-- ── A: 그룹 만들기
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);

do $$
declare gid uuid; code text;
begin
  insert into public.groups (name, goal_steps) values ('테스트 만보방', 10000)
  returning id, invite_code into gid, code;
  perform set_config('test.gid', gid::text, true);
  perform set_config('test.code', code, true);
  assert code ~ '^[A-HJKMNP-Z2-9]{8}$', '초대 코드 형식';
  assert (select count(*) from public.group_members where group_id = gid) = 1, '주인 자동 가입';

  begin insert into public.groups (name, goal_steps) values (repeat('가', 21), 10000);
        raise exception 'FAIL: 21자 이름이 들어감'; exception when check_violation then null; end;
  begin insert into public.groups (name, goal_steps) values ('목표', 999);
        raise exception 'FAIL: 목표 999 가 들어감'; exception when check_violation then null; end;
  begin insert into public.groups (name, goal_steps, owner_id) values ('남의 이름', 10000, '00000000-0000-0000-0000-00000000000b');
        raise exception 'FAIL: 남을 주인으로 그룹 생성'; exception when insufficient_privilege then null; end;

  insert into public.daily_steps (day, steps) values (public.kst_today(), 3000);
end $$;

-- ── B: 코드 받기 전엔 못 보고, 코드로 들어오면 본다
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
do $$
declare gid uuid := current_setting('test.gid')::uuid;
begin
  assert (select count(*) from public.groups where id = gid) = 0, 'B 가입 전 그룹 안 보임';
  assert public.join_group(lower(current_setting('test.code'))) = gid, '초대 코드로 가입(소문자도 됨)';
  assert (select count(*) from public.groups where id = gid) = 1, 'B 가입 후 그룹 보임';
  assert (select count(*) from public.group_members where group_id = gid) = 2, 'B 가 멤버 2명 봄';
  assert (select count(*) from public.profiles) = 2, 'B 는 같은 그룹 프로필만 봄(A, B)';

  insert into public.daily_steps (day, steps) values (public.kst_today(), 12000);
  begin insert into public.daily_steps (day, steps) values (public.kst_today() - 10, 5000);
        raise exception 'FAIL: 10일 전 걸음이 들어감'; exception when invalid_parameter_value then null; end;
  begin insert into public.daily_steps (user_id, day, steps) values ('00000000-0000-0000-0000-00000000000a', public.kst_today() - 1, 99999);
        raise exception 'FAIL: 남의 걸음을 씀'; exception when insufficient_privilege then null; end;
  begin perform public.join_group('ZZZZZZZZ');
        raise exception 'FAIL: 없는 코드로 가입'; exception when no_data_found then null; end;
  begin perform public.rotate_invite_code(gid);
        raise exception 'FAIL: 주인 아닌데 코드 바꿈'; exception when insufficient_privilege then null; end;
  assert (select count(*) from public.daily_steps) = 2, 'B 는 같은 그룹 걸음(A, B)을 봄';
  update public.groups set name = '탈취' where id = gid;
  assert (select name from public.groups where id = gid) = '테스트 만보방', '멤버는 그룹 이름 못 바꿈';
end $$;

-- ── C: 남은 아무것도 못 본다
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
do $$
begin
  assert (select count(*) from public.groups) = 0, 'C 는 그룹 못 봄';
  assert (select count(*) from public.group_members) = 0, 'C 는 멤버 못 봄';
  assert (select count(*) from public.daily_steps) = 0, 'C 는 남의 걸음 못 봄';
  assert (select count(*) from public.profiles) = 1, 'C 는 자기 프로필만 봄';
  begin perform public.settle_day(public.kst_today());
        raise exception 'FAIL: 앱에서 정산 함수를 부름'; exception when insufficient_privilege then null; end;
end $$;

-- ── 자정 기록(서버 권한): A 3,000보 → 미달, B 12,000보 → 달성
reset role;
do $$
declare gid uuid := current_setting('test.gid')::uuid;
begin
  assert public.settle_day(public.kst_today()) = 2, '정산 2명';
  assert public.settle_day(public.kst_today()) = 0, '같은 날 두 번 정산 안 함';
  assert (select met from public.settlements where group_id = gid and user_id = '00000000-0000-0000-0000-00000000000a') = false, 'A 미달';
  assert (select met from public.settlements where group_id = gid and user_id = '00000000-0000-0000-0000-00000000000b') = true, 'B 달성';
end $$;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
do $$ begin assert (select count(*) from public.settlements) = 0, 'C 는 정산 못 봄'; end $$;

-- ── 로그인 전(anon)은 테이블 접근 자체가 막힘
set local role anon;
do $$ begin
  begin perform 1 from public.groups; raise exception 'FAIL: anon 이 groups 를 읽음';
  exception when insufficient_privilege then null; end;
end $$;

reset role;
rollback;
-- 위에서 하나라도 실패하면 여기까지 오지 않는다.
select 'ALL PASSED' as result;
