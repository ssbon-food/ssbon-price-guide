-- =====================================================================
-- 사용자 관리 · 삭제 기능용 RLS 정책
-- 관리자(admin/master)가 '본인 외' 사용자 행(users)을 삭제할 수 있게 함.
-- Supabase SQL Editor에 한 번 실행하세요.
--
-- ※ users 테이블 정책 안에서 users를 다시 조회하면 "무한 재귀" 오류가 날 수 있어,
--    SECURITY DEFINER 함수로 역할을 확인합니다(재귀 회피 표준 방식).
-- =====================================================================

create or replace function public.ssbon_is_admin()
  returns boolean
  language sql
  security definer
  stable
  set search_path = public
as $$
  select exists (
    select 1 from public.users
    where id = auth.uid() and role in ('admin','master')
  );
$$;

drop policy if exists users_admin_delete on public.users;
create policy users_admin_delete on public.users
  for delete to authenticated
  using ( id <> auth.uid() and public.ssbon_is_admin() );

-- 참고: 이 정책은 public.users(프로필/접근권한) 행을 삭제합니다.
-- 로그인 계정 자체(Authentication → Users)는 Supabase 대시보드에서 별도 삭제해야
-- 완전히 제거됩니다. 프로필 행만 지워도 해당 사용자는 접근이 차단됩니다
-- (로그인 시 '승인 대기' 상태로 떨어짐).
