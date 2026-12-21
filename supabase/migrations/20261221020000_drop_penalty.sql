-- 벌금을 뺀다. 그룹은 이름·목표 걸음만, 자정 기록은 달성/미달만 남긴다.
-- 여러 번 실행해도 안전하다.

alter table public.groups drop column if exists penalty;
alter table public.settlements drop column if exists amount;

-- 하루 기록: 그날(한국 날짜) 기준으로 그룹마다 멤버의 걸음과 달성 여부를 남긴다. 이미 기록한 날은 건너뛴다.
-- 올라온 걸음이 없으면 0보로 본다. 그날이 끝난 뒤 들어온 멤버는 넣지 않는다.
create or replace function public.settle_day(d date)
returns int language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  insert into public.settlements (group_id, user_id, day, steps, goal_steps, met)
  select g.id, m.user_id, d, coalesce(s.steps, 0), g.goal_steps, coalesce(s.steps, 0) >= g.goal_steps
  from public.groups g
  join public.group_members m on m.group_id = g.id
  left join public.daily_steps s on s.user_id = m.user_id and s.day = d
  where (m.joined_at at time zone 'Asia/Seoul')::date <= d
  on conflict (group_id, user_id, day) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;

revoke all on function public.settle_day(date) from public, anon, authenticated;
