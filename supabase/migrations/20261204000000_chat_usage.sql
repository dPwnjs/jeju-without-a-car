-- 챗봇 사용량: 계정마다 평생 무료 횟수 · 한 사람 연속 질문 간격 · 서버 Gemini 키의 하루 한도.
-- 서버(api, 비밀 키 = service_role)만 아래 함수를 부릅니다. 화면(웹 · 앱)의 공개 키로는 표를 읽지도 고치지도 못하게
-- RLS 를 켜고 정책을 만들지 않으며, 함수 실행 권한도 service_role 에만 줍니다(무료 횟수를 화면에서 조작하지 못하게).
-- 적용: Supabase 관리 API 의 database/query 또는 `supabase db push`. 다시 실행해도 되게 if not exists / or replace.

create table if not exists public.chat_usage (
  user_id uuid primary key references auth.users (id) on delete cascade,
  used int not null default 0 check (used >= 0),  -- 지금까지 쓴 무료(서버 키) 질문 수
  last_at timestamptz                              -- 마지막 질문 시각(연속 질문 막기)
);

create table if not exists public.chat_daily (
  day date primary key,                 -- UTC 날짜
  count int not null default 0 check (count >= 0)  -- 그날 서버 키로 보낸 질문 수
);

alter table public.chat_usage enable row level security;
alter table public.chat_daily enable row level security;
revoke all on table public.chat_usage, public.chat_daily from anon, authenticated;

-- 질문을 시작해도 되는지 판단하고, 되면 그 자리에서 횟수를 올립니다(한 줄 잠금이라 동시에 눌러도 3번을 넘지 않음).
-- 돌려줌: {"status": "ok" | "too_fast" | "used_up" | "daily_limit", "free_left": n}
create or replace function public.begin_chat(p_user uuid, p_own_key boolean, p_free int, p_daily int, p_gap_seconds int)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.chat_usage;
  d int;
begin
  insert into public.chat_usage (user_id) values (p_user) on conflict do nothing;
  select * into r from public.chat_usage where user_id = p_user for update;

  if r.last_at is not null and now() - r.last_at < make_interval(secs => p_gap_seconds) then
    return jsonb_build_object('status', 'too_fast', 'free_left', greatest(p_free - r.used, 0));
  end if;

  if p_own_key then
    update public.chat_usage set last_at = now() where user_id = p_user;
    return jsonb_build_object('status', 'ok', 'free_left', greatest(p_free - r.used, 0));
  end if;

  if r.used >= p_free then
    return jsonb_build_object('status', 'used_up', 'free_left', 0);
  end if;

  insert into public.chat_daily (day) values ((now() at time zone 'utc')::date) on conflict do nothing;
  select count into d from public.chat_daily where day = (now() at time zone 'utc')::date for update;
  if d >= p_daily then
    return jsonb_build_object('status', 'daily_limit', 'free_left', p_free - r.used);
  end if;

  update public.chat_daily set count = count + 1 where day = (now() at time zone 'utc')::date;
  update public.chat_usage set used = used + 1, last_at = now() where user_id = p_user;
  return jsonb_build_object('status', 'ok', 'free_left', p_free - r.used - 1);
end;
$$;

-- Gemini 가 실패한 무료 질문은 세지 않도록 되돌립니다(사용자 탓이 아닌 실패로 무료 횟수를 잃지 않게).
create or replace function public.refund_chat(p_user uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.chat_usage set used = greatest(used - 1, 0), last_at = null where user_id = p_user;
  update public.chat_daily set count = greatest(count - 1, 0) where day = (now() at time zone 'utc')::date;
end;
$$;

-- 지금까지 쓴 무료 질문 수(없으면 0).
create or replace function public.free_used(p_user uuid)
returns int
language sql
security definer
set search_path = public
as $$
  select coalesce((select used from public.chat_usage where user_id = p_user), 0);
$$;

-- Supabase 는 public 의 새 함수에 anon · authenticated 실행 권한을 기본으로 주므로 직접 거둡니다.
revoke all on function public.begin_chat(uuid, boolean, int, int, int) from public, anon, authenticated;
revoke all on function public.refund_chat(uuid) from public, anon, authenticated;
revoke all on function public.free_used(uuid) from public, anon, authenticated;
grant execute on function public.begin_chat(uuid, boolean, int, int, int) to service_role;
grant execute on function public.refund_chat(uuid) to service_role;
grant execute on function public.free_used(uuid) to service_role;
