-- 같이만보 핵심 스키마: 프로필 · 그룹 · 멤버 · 일별 걸음 · 정산 기록 + RLS + 초대 코드 + 자정 정산.
-- 여러 번 실행해도 안전하게 썼다(create if not exists / create or replace / drop ... if exists).
-- 입력 규칙은 앱의 Store.groupError 와 같다: 그룹 이름 1~20자, 목표 1,000~50,000보, 벌금 0~100,000원.
-- 정산은 보여주기용이다. 금액을 계산해 기록만 하고, 돈을 보내거나 보관하지 않는다.

-- ───────────── 초대 코드 ─────────────
-- 헷갈리는 글자(0 O 1 I L)를 뺀 8자.
create or replace function public.new_invite_code()
returns text language sql volatile set search_path = '' as $$
  select string_agg(substr('ABCDEFGHJKMNPQRSTUVWXYZ23456789', 1 + floor(random() * 31)::int, 1), '')
  from generate_series(1, 8);
$$;

-- ───────────── 테이블 ─────────────

create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  nickname   text not null default '걷는 사람' check (char_length(btrim(nickname)) between 1 and 20),
  created_at timestamptz not null default now()
);

create table if not exists public.groups (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(btrim(name)) between 1 and 20),
  goal_steps  int  not null check (goal_steps between 1000 and 50000),
  penalty     int  not null check (penalty between 0 and 100000),
  invite_code text not null unique default public.new_invite_code() check (invite_code ~ '^[A-HJKMNP-Z2-9]{8}$'),
  owner_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now()
);

create table if not exists public.group_members (
  group_id  uuid not null references public.groups (id) on delete cascade,
  user_id   uuid not null references public.profiles (id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
create index if not exists group_members_user_idx on public.group_members (user_id);

create table if not exists public.daily_steps (
  user_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  day        date not null,
  steps      int  not null check (steps between 0 and 200000),
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

-- 자정 정산 결과. 서버 함수(settle_day)만 쓴다.
create table if not exists public.settlements (
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  day        date not null,
  steps      int  not null,
  goal_steps int  not null,
  met        boolean not null,
  amount     int  not null check (amount >= 0),
  created_at timestamptz not null default now(),
  primary key (group_id, user_id, day)
);

-- ───────────── 도우미 ─────────────

-- 한국 날짜 기준 오늘
create or replace function public.kst_today()
returns date language sql stable set search_path = '' as $$
  select (now() at time zone 'Asia/Seoul')::date;
$$;

-- RLS 안에서 쓰는 멤버 확인. security definer 라 group_members 의 RLS 를 다시 타지 않는다(무한 재귀 방지).
create or replace function public.is_group_member(gid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.group_members where group_id = gid and user_id = auth.uid());
$$;

-- 나와 같은 그룹에 있는 사람인지 (본인 포함)
create or replace function public.shares_group(other uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select other = auth.uid() or exists (
    select 1 from public.group_members a
    join public.group_members b on b.group_id = a.group_id
    where a.user_id = auth.uid() and b.user_id = other
  );
$$;

-- ───────────── 트리거 ─────────────

-- 가입하면 프로필을 만든다. 닉네임은 소셜 계정 이름(20자까지), 없으면 기본값.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare nick text;
begin
  nick := left(btrim(coalesce(
    new.raw_user_meta_data ->> 'nickname',
    new.raw_user_meta_data ->> 'name',
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'user_name', '')), 20);
  insert into public.profiles (id, nickname)
  values (new.id, coalesce(nullif(nick, ''), '걷는 사람'))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 이미 가입한 사람(오늘 테스트한 계정)도 프로필을 채운다.
insert into public.profiles (id, nickname)
select u.id, coalesce(nullif(left(btrim(coalesce(
         u.raw_user_meta_data ->> 'nickname', u.raw_user_meta_data ->> 'name',
         u.raw_user_meta_data ->> 'full_name', '')), 20), ''), '걷는 사람')
from auth.users u
on conflict (id) do nothing;

-- 그룹을 만든 사람은 바로 멤버가 된다.
create or replace function public.handle_new_group()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.group_members (group_id, user_id) values (new.id, new.owner_id)
  on conflict do nothing;
  return new;
end $$;

drop trigger if exists on_group_created on public.groups;
create trigger on_group_created after insert on public.groups
  for each row execute function public.handle_new_group();

-- 걸음은 오늘·어제(한국 날짜)만 쓰고 고칠 수 있다. 지난 날을 몰래 채우는 것을 막는다.
create or replace function public.check_steps_day()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.day not between public.kst_today() - 1 and public.kst_today() then
    raise exception 'steps day out of range' using errcode = '22023';
  end if;
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists daily_steps_day_check on public.daily_steps;
create trigger daily_steps_day_check before insert or update on public.daily_steps
  for each row execute function public.check_steps_day();

-- ───────────── RLS ─────────────

alter table public.profiles      enable row level security;
alter table public.groups        enable row level security;
alter table public.group_members enable row level security;
alter table public.daily_steps   enable row level security;
alter table public.settlements   enable row level security;

-- 프로필: 나와 같은 그룹 사람만 본다. 고치는 건 내 것만.
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (public.shares_group(id));
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- 그룹: 멤버만 본다. 만들 때 주인은 나. 고치고 지우는 건 주인만.
drop policy if exists groups_select on public.groups;
-- 주인 조건이 있어야 insert ... returning(앱의 그룹 만들기)이 통과한다. 주인을 멤버로 넣는 트리거보다 이 검사가 먼저 돈다.
create policy groups_select on public.groups for select to authenticated using (owner_id = auth.uid() or public.is_group_member(id));
drop policy if exists groups_insert on public.groups;
create policy groups_insert on public.groups for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists groups_update on public.groups;
create policy groups_update on public.groups for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists groups_delete on public.groups;
create policy groups_delete on public.groups for delete to authenticated using (owner_id = auth.uid());

-- 멤버: 같은 그룹 멤버 목록만 본다. 들어오는 건 join_group 함수로만. 나가기는 본인, 내보내기는 주인.
drop policy if exists members_select on public.group_members;
create policy members_select on public.group_members for select to authenticated using (public.is_group_member(group_id));
drop policy if exists members_delete on public.group_members;
create policy members_delete on public.group_members for delete to authenticated using (
  user_id = auth.uid()
  or exists (select 1 from public.groups g where g.id = group_id and g.owner_id = auth.uid())
);

-- 걸음: 같은 그룹 사람 것만 본다. 쓰는 건 내 것만.
drop policy if exists steps_select on public.daily_steps;
create policy steps_select on public.daily_steps for select to authenticated using (public.shares_group(user_id));
drop policy if exists steps_insert on public.daily_steps;
create policy steps_insert on public.daily_steps for insert to authenticated with check (user_id = auth.uid());
drop policy if exists steps_update on public.daily_steps;
create policy steps_update on public.daily_steps for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 정산: 그룹 멤버만 본다. 쓰기 정책 없음(서버 함수만 쓴다).
drop policy if exists settlements_select on public.settlements;
create policy settlements_select on public.settlements for select to authenticated using (public.is_group_member(group_id));

-- 익명 키(로그인 전)는 아무 테이블도 못 건드린다.
revoke all on public.profiles, public.groups, public.group_members, public.daily_steps, public.settlements from anon;

-- ───────────── 함수(RPC) ─────────────

-- 초대 코드로 그룹에 들어간다. 그룹 id 를 돌려준다. 한 그룹 최대 50명.
create or replace function public.join_group(code text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare gid uuid; cnt int;
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '42501'; end if;
  select id into gid from public.groups where invite_code = upper(btrim(code));
  if gid is null then raise exception 'invite code not found' using errcode = 'P0002'; end if;
  select count(*) into cnt from public.group_members where group_id = gid;
  if cnt >= 50 then raise exception 'group is full' using errcode = '23514'; end if;
  insert into public.group_members (group_id, user_id) values (gid, auth.uid()) on conflict do nothing;
  return gid;
end $$;

-- 초대 코드를 새로 만든다(주인만). 예전 코드는 더 이상 못 쓴다.
create or replace function public.rotate_invite_code(gid uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare code text;
begin
  update public.groups set invite_code = public.new_invite_code()
  where id = gid and owner_id = auth.uid()
  returning invite_code into code;
  if code is null then raise exception 'not group owner' using errcode = '42501'; end if;
  return code;
end $$;

-- 하루 정산: 그날 기준으로 그룹마다 멤버의 걸음과 벌금을 기록한다. 이미 기록한 날은 건너뛴다.
-- 기록 안 된 걸음은 0보로 본다. 그날이 끝난 뒤 가입한 멤버는 넣지 않는다.
create or replace function public.settle_day(d date)
returns int language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  insert into public.settlements (group_id, user_id, day, steps, goal_steps, met, amount)
  select g.id, m.user_id, d, coalesce(s.steps, 0), g.goal_steps,
         coalesce(s.steps, 0) >= g.goal_steps,
         case when coalesce(s.steps, 0) >= g.goal_steps then 0 else g.penalty end
  from public.groups g
  join public.group_members m on m.group_id = g.id
  left join public.daily_steps s on s.user_id = m.user_id and s.day = d
  where (m.joined_at at time zone 'Asia/Seoul')::date <= d
  on conflict (group_id, user_id, day) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;

revoke all on function public.join_group(text), public.rotate_invite_code(uuid) from public, anon;
grant execute on function public.join_group(text), public.rotate_invite_code(uuid) to authenticated;
-- 정산은 앱에서 부를 수 없다(cron 만).
revoke all on function public.settle_day(date) from public, anon, authenticated;
revoke all on function public.is_group_member(uuid), public.shares_group(uuid) from public, anon;
grant execute on function public.is_group_member(uuid), public.shares_group(uuid) to authenticated;

-- ───────────── 자정 정산 예약 ─────────────
-- 매일 한국 시간 00:05(UTC 15:05)에 어제(한국 날짜)를 정산한다.
create extension if not exists pg_cron;
select cron.unschedule(jobid) from cron.job where jobname = 'gachi-settle-daily';
select cron.schedule('gachi-settle-daily', '5 15 * * *', $$select public.settle_day(public.kst_today() - 1)$$);
