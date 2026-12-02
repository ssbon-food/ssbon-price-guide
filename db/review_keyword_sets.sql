-- =====================================================================
-- 키워드 사전(독립형) — 품목과 분리된, 이름 붙인 공유 키워드 세트
--   예: "죽류 공통", "떡갈비 공통" 사전을 여러 품목/제품에 동일하게 적용
--   저장자·일시 기록 → 다른 사람이 만든 사전을 불러와 같은 기준으로 분석
-- Supabase SQL Editor에 한 번 실행하세요. (여러 번 실행해도 안전)
-- =====================================================================

-- 관리자 확인 함수(이미 있으면 교체) — 삭제/수정 권한 판단용
create or replace function public.ssbon_is_admin()
  returns boolean language sql security definer stable set search_path = public as $$
  select exists (select 1 from public.users where id = auth.uid() and role in ('admin','master'));
$$;

create table if not exists public.review_keyword_sets (
  id              uuid primary key default gen_random_uuid(),
  name            text not null,
  pos             jsonb not null default '[]'::jsonb,   -- [{keyword, note}]
  neg             jsonb not null default '[]'::jsonb,
  created_by      uuid references auth.users(id),
  created_by_name text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index if not exists idx_rks_updated on public.review_keyword_sets(updated_at desc);

alter table public.review_keyword_sets enable row level security;
drop policy if exists rks_select on public.review_keyword_sets;
drop policy if exists rks_insert on public.review_keyword_sets;
drop policy if exists rks_modify on public.review_keyword_sets;
-- 모두 읽기(공유), 본인만 생성, 본인·관리자만 수정/삭제
create policy rks_select on public.review_keyword_sets for select to authenticated using (true);
create policy rks_insert on public.review_keyword_sets for insert to authenticated with check (created_by = auth.uid());
create policy rks_modify on public.review_keyword_sets for all to authenticated
  using (created_by = auth.uid() or public.ssbon_is_admin())
  with check (created_by = auth.uid() or public.ssbon_is_admin());

grant select, insert, update, delete on public.review_keyword_sets to authenticated;
