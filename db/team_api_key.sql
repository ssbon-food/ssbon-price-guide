-- 팀 공용 Anthropic API 키
-- 관리자만 등록/변경/삭제, 승인된(활성·승인 대기 아님) 사용자는 분석 시 함수로 조회
create table if not exists public.app_settings (
  k text primary key,
  v text,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

alter table public.app_settings enable row level security;
-- 새 표는 기본 권한이 자동 부여되지 않는 프로젝트가 있어 명시 (실제 접근은 아래 RLS가 관리자만 허용)
grant select, insert, update, delete on public.app_settings to authenticated;

drop policy if exists app_settings_admin_all on public.app_settings;
create policy app_settings_admin_all on public.app_settings
  for all to authenticated
  using (public.ssbon_is_admin())
  with check (public.ssbon_is_admin());

-- 승인된 사용자만 팀 키를 받아갈 수 있음
create or replace function public.ssbon_team_api_key()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select s.v
  from public.app_settings s
  where s.k = 'anthropic_api_key'
    and exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_active and u.role <> 'pending'
    );
$$;

revoke all on function public.ssbon_team_api_key() from public, anon;
grant execute on function public.ssbon_team_api_key() to authenticated;
