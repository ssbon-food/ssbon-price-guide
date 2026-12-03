-- AI(Claude API) 사용량 기록: 작업(정량 분석·키워드 도출·인사이트 등) 1건당 1줄
create table if not exists public.api_usage (
  id            bigserial primary key,
  user_id       uuid references auth.users(id) on delete set null default auth.uid(),
  kind          text not null,             -- 정량 분석 / 키워드 도출 / AI 인사이트 / 비교 인사이트 ...
  label         text,                      -- 품목·보고서 이름 등
  calls         int  not null default 0,   -- API 호출 수
  input_tokens  int  not null default 0,
  output_tokens int  not null default 0,
  cost_krw      numeric(12,1) not null default 0,
  created_at    timestamptz not null default now()
);
create index if not exists api_usage_created_idx on public.api_usage(created_at desc);
create index if not exists api_usage_user_idx on public.api_usage(user_id, created_at desc);

alter table public.api_usage enable row level security;
grant select, insert on public.api_usage to authenticated;
grant usage, select on sequence public.api_usage_id_seq to authenticated;

-- 본인 기록만 추가
drop policy if exists api_usage_insert_own on public.api_usage;
create policy api_usage_insert_own on public.api_usage
  for insert to authenticated with check (user_id = auth.uid());

-- 본인 기록 조회, 관리자는 전체 조회
drop policy if exists api_usage_select on public.api_usage;
create policy api_usage_select on public.api_usage
  for select to authenticated using (user_id = auth.uid() or public.ssbon_is_admin());
