-- 계정 삭제 (설정 → 계정 삭제). 로그인한 본인 계정만 지운다.
-- 다른 테이블은 user_id 에 on delete cascade 를 걸어 같이 지워지게 한다.
create or replace function public.delete_account()
returns void language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid();
begin
  if uid is null then raise exception 'not signed in'; end if;
  delete from auth.users where id = uid;
end $$;

revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
