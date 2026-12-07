-- 여행지 번역(docs/api.md "AI 번역"): 관리자 AI 가 만든 언어별 글을 저장합니다.
-- data/i18n/<lang>.json(파일) 위에 이 표가 덮어씁니다(표가 더 새것). 영어(기준)는 places 표에 있어 여기엔 없습니다.
-- 화면 공개 키로는 못 읽고, 서버(비밀 키)만 씁니다. ⚠ 배포 DB 에는 사용자 확인 뒤에 적용합니다.

create table if not exists public.place_i18n (
  place_id text not null check (place_id ~ '^[a-z0-9-]{2,60}$'),
  lang text not null check (lang in ('ko','ja','zh-Hans','zh-Hant','ru','ar','id','hi','mn')),
  data jsonb not null,                       -- { name, story, district, say }
  updated_at timestamptz not null default now(),
  primary key (place_id, lang)
);

alter table public.place_i18n enable row level security;
revoke all on table public.place_i18n from anon, authenticated;
