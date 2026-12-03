-- 공유 대상 지정: 지정한 사람(+보낸 사람, 관리자·편집자)만 공유 보고서를 볼 수 있게
-- shared_with: 받을 사람 id 목록. null이면 모든 팀원(이전에 공유된 보고서 포함)

alter table public.shared_review_analyses add column if not exists shared_with uuid[];

-- 공유 대상 고르기용: 승인된 활성 사용자 목록(이름·이메일만)
create or replace function public.ssbon_share_candidates()
returns table(id uuid, name text, email text)
language sql stable security definer set search_path = public as $$
  select u.id, u.name, u.email from public.users u
  where coalesce(u.is_active, true) and u.role in ('user','master','admin')
  order by coalesce(nullif(u.name,''), u.email);
$$;
revoke all on function public.ssbon_share_candidates() from public;
grant execute on function public.ssbon_share_candidates() to authenticated;

-- 읽기 권한: 보낸 사람 / 받는 사람 / 모든 팀원 공유 / 관리자·편집자
drop policy if exists sra_select on public.shared_review_analyses;
create policy sra_select on public.shared_review_analyses
  for select to authenticated using (
    shared_by = auth.uid()
    or shared_with is null
    or auth.uid() = any(shared_with)
    or public.ssbon_is_admin()
  );
