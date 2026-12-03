-- 공유받은 사람도 그 보고서의 리뷰 원문(근거 리뷰)을 볼 수 있게
-- 읽기만 허용. 공유를 취소하거나 원본 보고서를 지우면 자동으로 다시 안 보임.

-- 1) 예전에 공유된 보고서를 원본 보고서와 연결 (제목·공유한 사람이 같은 것)
update public.shared_review_analyses s
   set source_id = a.id
  from public.review_analyses a
 where s.source_id is null and a.user_id = s.shared_by and a.title = s.title;

-- 2) 이 보고서의 원문을 읽을 수 있는지: 내 보고서이거나, 원본 주인이 나(또는 모든 팀원)에게 공유한 경우
create or replace function public.ssbon_can_read_analysis(aid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.review_analyses a where a.id = aid and a.user_id = auth.uid())
      or exists (select 1 from public.shared_review_analyses s
                   join public.review_analyses a on a.id = s.source_id
                  where s.source_id = aid
                    and s.shared_by = a.user_id
                    and (s.shared_with is null or auth.uid() = any(s.shared_with)));
$$;
revoke all on function public.ssbon_can_read_analysis(uuid) from public;
grant execute on function public.ssbon_can_read_analysis(uuid) to authenticated;

-- 3) 리뷰 원문 읽기 권한 추가 (기존 '내 것만 읽기/쓰기' 규칙은 그대로)
drop policy if exists rai_select_shared on public.review_analysis_items;
create policy rai_select_shared on public.review_analysis_items
  for select to authenticated using ( public.ssbon_can_read_analysis(analysis_id) );
