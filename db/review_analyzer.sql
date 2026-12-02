-- =====================================================================
-- 리뷰분석기 1단계 · Supabase 스키마
-- 기존 ssbon-price-guide 프로젝트(ngvgzfhvjaowwhnmmpex)에 추가 실행합니다.
-- 기존 scenarios / shared_scenarios / users 패턴을 그대로 따릅니다.
--
-- 실행: Supabase 대시보드 → SQL Editor → 아래 전체 붙여넣기 → Run
-- (여러 번 실행해도 안전하도록 IF NOT EXISTS / DROP POLICY IF EXISTS 사용)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) 품목별 키워드사전  (요구 4: 같은 품목 = 같은 키워드 체계)
--    팀 공용 참조 테이블. 분석 시 해당 품목의 사전을 프롬프트에 주입한다.
-- ---------------------------------------------------------------------
create table if not exists public.review_keyword_dict (
  id           uuid primary key default gen_random_uuid(),
  product_id   uuid,                         -- products.id (느슨한 참조, 삭제 대비 denormalize)
  product_name text,
  keyword      text not null,                -- 대표 키워드 (예: "비린맛")
  polarity     text not null check (polarity in ('pos','neg')),
  synonyms     text[] not null default '{}', -- 동의어 (형태소 단위 탐색용)
  excludes     text[] not null default '{}', -- 오탐 제외 표현 (예: "비린맛없이")
  note         text,
  created_by   uuid references auth.users(id),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (product_id, keyword)
);
create index if not exists idx_rkd_product on public.review_keyword_dict(product_id);

-- ---------------------------------------------------------------------
-- 2) 분석 기록 (개인)  (요구 3)
--    한 번의 분석 = 한 행. 상세 리뷰별 결과는 review_analysis_items.
-- ---------------------------------------------------------------------
create table if not exists public.review_analyses (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id),
  title         text not null,
  product_id    uuid,
  product_name  text,
  channel       text,
  review_count  int  not null default 0,
  pos_count     int  not null default 0,
  neg_count     int  not null default 0,
  summary       jsonb not null default '{}'::jsonb,  -- {pos:[{keyword,count}], neg:[...]}
  model         text,
  created_at    timestamptz not null default now()
);
create index if not exists idx_ra_user    on public.review_analyses(user_id);
create index if not exists idx_ra_product on public.review_analyses(product_id);

-- ---------------------------------------------------------------------
-- 3) 리뷰별 분류 결과 (근거 인용)  — 분석 품질 추적
-- ---------------------------------------------------------------------
create table if not exists public.review_analysis_items (
  id           uuid primary key default gen_random_uuid(),
  analysis_id  uuid not null references public.review_analyses(id) on delete cascade,
  row_no       int,                 -- 원본 리뷰 행번호 (근거)
  review_text  text,
  rating       numeric,
  polarity     text,                -- 'pos' | 'neg' | 'none'
  keyword      text,
  evidence     text,                -- 발췌 (근거)
  created_at   timestamptz not null default now()
);
create index if not exists idx_rai_analysis on public.review_analysis_items(analysis_id);

-- ---------------------------------------------------------------------
-- 4) 공유 분석 (전 직원)  — shared_scenarios 패턴. 요약 수준 복사본.
-- ---------------------------------------------------------------------
create table if not exists public.shared_review_analyses (
  id             uuid primary key default gen_random_uuid(),
  source_id      uuid,                         -- 원본 review_analyses.id (참고용)
  shared_by      uuid not null references auth.users(id),
  shared_by_name text,
  title          text not null,
  product_id     uuid,
  product_name   text,
  channel        text,
  review_count   int  not null default 0,
  pos_count      int  not null default 0,
  neg_count      int  not null default 0,
  summary        jsonb not null default '{}'::jsonb,
  model          text,
  shared_at      timestamptz not null default now()
);
create index if not exists idx_sra_product on public.shared_review_analyses(product_id);

-- =====================================================================
-- RLS (행 수준 보안)  — 기존 테이블과 같은 사고방식
--   · 로그인(authenticated)한 사용자만 접근
--   · 분석기록: 본인 것만 쓰기/삭제
--   · 공유분석: 본인 또는 admin/master 삭제
--   · 키워드사전: 팀 공용 → 로그인 사용자 모두 읽기/쓰기
--   ※ 기존 테이블의 정책 명명/권한과 다르면 맞춰 조정하세요.
-- =====================================================================
alter table public.review_keyword_dict     enable row level security;
alter table public.review_analyses         enable row level security;
alter table public.review_analysis_items   enable row level security;
alter table public.shared_review_analyses  enable row level security;

-- 키워드사전: 팀 공용 참조 (모두 읽기/쓰기)
drop policy if exists rkd_select on public.review_keyword_dict;
drop policy if exists rkd_write  on public.review_keyword_dict;
create policy rkd_select on public.review_keyword_dict
  for select to authenticated using (true);
create policy rkd_write  on public.review_keyword_dict
  for all to authenticated using (true) with check (true);

-- 분석기록(개인): 본인만
drop policy if exists ra_select on public.review_analyses;
drop policy if exists ra_insert on public.review_analyses;
drop policy if exists ra_modify on public.review_analyses;
create policy ra_select on public.review_analyses
  for select to authenticated using (user_id = auth.uid());
create policy ra_insert on public.review_analyses
  for insert to authenticated with check (user_id = auth.uid());
create policy ra_modify on public.review_analyses
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 리뷰별 결과: 소속 분석의 소유자만
drop policy if exists rai_all on public.review_analysis_items;
create policy rai_all on public.review_analysis_items
  for all to authenticated
  using (exists (select 1 from public.review_analyses a
                 where a.id = analysis_id and a.user_id = auth.uid()))
  with check (exists (select 1 from public.review_analyses a
                 where a.id = analysis_id and a.user_id = auth.uid()));

-- 공유분석: 모두 읽기 / 본인 쓰기 / 본인·관리자 삭제
drop policy if exists sra_select on public.shared_review_analyses;
drop policy if exists sra_insert on public.shared_review_analyses;
drop policy if exists sra_delete on public.shared_review_analyses;
create policy sra_select on public.shared_review_analyses
  for select to authenticated using (true);
create policy sra_insert on public.shared_review_analyses
  for insert to authenticated with check (shared_by = auth.uid());
create policy sra_delete on public.shared_review_analyses
  for delete to authenticated using (
    shared_by = auth.uid()
    or exists (select 1 from public.users u
               where u.id = auth.uid() and u.role in ('admin','master'))
  );
