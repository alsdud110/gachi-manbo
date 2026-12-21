-- 개인 하루 목표(그룹 없이 혼자 쓸 때도 쓴다). 정하기 전에는 null.
-- 범위는 그룹 목표와 같다: 1,000~50,000보. 본인만 고칠 수 있다(profiles_update 정책).
alter table public.profiles add column if not exists goal_steps int
  check (goal_steps is null or goal_steps between 1000 and 50000);
