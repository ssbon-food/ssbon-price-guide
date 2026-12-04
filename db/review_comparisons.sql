-- 리뷰 비교 저장: 비교한 보고서 조합, 자사 지정, 키워드 통합 결과, AI 비교 인사이트
create table if not exists public.review_comparisons (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade default auth.uid(),
  title       text not null,
  refs        jsonb not null,          -- [{"k":"own|shared","id":"보고서 id"}]
  base_idx    int  not null default -1,
  groups      jsonb,                   -- 비슷한 키워드 통합 결과
  insights    jsonb,                   -- AI 비교 인사이트
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists review_comparisons_user_idx on public.review_comparisons(user_id, created_at desc);

alter table public.review_comparisons enable row level security;
grant select, insert, update, delete on public.review_comparisons to authenticated;

drop policy if exists rc_own on public.review_comparisons;
create policy rc_own on public.review_comparisons
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
