-- 관리자 모드(docs/api.md "관리자 주소"): 여행지를 파일 대신 표에 두고, 관리자가 고치고 숨길 수 있게.
-- 화면의 공개 키로는 읽지도 고치지도 못하게 RLS 를 켜고 정책을 만들지 않습니다. 서버(비밀 키 = service_role)만 씁니다.
-- 처음 채우기: api/tools/seed_places.py (api/data/places.json → 이 표, 이미 있는 id 는 건너뜀)
-- 다시 실행해도 되게 if not exists / or replace.

create table if not exists public.places (
  id text primary key check (id ~ '^[a-z0-9-]{2,60}$'),
  data jsonb not null,                       -- Place 모양 그대로(영어 글, 기준). 다른 언어는 api/data/i18n
  hidden boolean not null default false,     -- 지우는 대신 숨김: 되돌릴 수 있고 가리키는 자료가 깨지지 않음
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.places enable row level security;
revoke all on table public.places from anon, authenticated;

-- 관리자 사용자 목록: auth.users 는 REST 로 바로 못 읽어서 함수로 엽니다.
-- 커서 방식: 가입이 최근인 순, (created_at, id) 가 직전 마지막 것보다 앞인 것만. 쪽 번호와 달리 겹침 · 빠짐이 없음.
-- 검색은 like 대신 position 으로(사용자가 넣은 % _ 가 특수 문자로 읽히지 않게).
create or replace function public.admin_list_users(p_q text, p_after_created timestamptz, p_after_id uuid, p_limit int)
returns table (id uuid, email text, created_at timestamptz, last_sign_in_at timestamptz, banned_until timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select u.id, u.email::text, u.created_at, u.last_sign_in_at, u.banned_until
  from auth.users u
  where (p_q is null or p_q = '' or position(lower(p_q) in lower(coalesce(u.email, ''))) > 0)
    and (p_after_created is null or (u.created_at, u.id) < (p_after_created, p_after_id))
  order by u.created_at desc, u.id desc
  limit least(greatest(p_limit, 1), 51);
$$;

revoke all on function public.admin_list_users(text, timestamptz, uuid, int) from public, anon, authenticated;
grant execute on function public.admin_list_users(text, timestamptz, uuid, int) to service_role;
