-- =====================================================================
-- 리뷰 분석기 보강 SQL
--   ① 리뷰 전용 품목 테이블(review_products) — 가격정책(products)과 분리
--   ② 권한(GRANT) — "permission denied for table ..." 오류 해결
-- Supabase SQL Editor에 한 번 실행하세요. (여러 번 실행해도 안전)
-- =====================================================================

-- ① 리뷰 전용 품목 (가격정책과 분리, 신규 추가는 화면의 '+ 신규' 버튼)
create table if not exists public.review_products (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
-- 대소문자 무시 중복 방지
create unique index if not exists uq_review_products_name on public.review_products (lower(name));

alter table public.review_products enable row level security;
drop policy if exists rp_select on public.review_products;
drop policy if exists rp_write  on public.review_products;
create policy rp_select on public.review_products for select to authenticated using (true);
create policy rp_write  on public.review_products for all    to authenticated using (true) with check (true);

-- ② 권한(GRANT)
--    SQL Editor로 만든 테이블은 API 역할(authenticated)에 테이블 권한을
--    명시적으로 줘야 합니다. (RLS와 별개 — 없으면 "permission denied for table")
grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.review_products,
  public.review_keyword_dict,
  public.review_analyses,
  public.review_analysis_items,
  public.shared_review_analyses
to authenticated;
