-- 드라마 여러 개(docs/api.md "Drama" · "드라마 /admin/dramas"): 관리자가 촬영지 드라마를 자유롭게 더합니다.
-- places 와 같은 모양(id · data · hidden). 화면 공개 키로는 못 읽고, 서버(비밀 키)만 씁니다.
-- 여행지 쪽은 places.data 의 "dramas": [id] 로 연결합니다(옛 줄의 "drama": true 는 서버가 읽을 때 폭싹 속았수다로 바꿈).
-- 처음 채우기: api/tools/seed_places.py (api/data/dramas.json → 이 표)

create table if not exists public.dramas (
  id text primary key check (id ~ '^[a-z0-9-]{2,60}$'),
  data jsonb not null,                       -- { title_en, title_ko, titles?: { 언어: 이름 } }
  hidden boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.dramas enable row level security;
revoke all on table public.dramas from anon, authenticated;
