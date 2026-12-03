-- 원본 보고서를 삭제하면, 그 보고서로 만든 공유본도 함께 삭제
-- (공유본만 남아 리뷰 비교·공유 목록에 계속 보이던 문제 해결)
create or replace function public.ssbon_delete_shared_copies()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  delete from public.shared_review_analyses where source_id = old.id;
  return old;
end;
$$;

drop trigger if exists trg_ra_delete_shared on public.review_analyses;
create trigger trg_ra_delete_shared
  after delete on public.review_analyses
  for each row execute function public.ssbon_delete_shared_copies();

-- 이미 원본이 삭제된 공유본 정리 (1회)
delete from public.shared_review_analyses s
 where s.source_id is not null
   and not exists (select 1 from public.review_analyses a where a.id = s.source_id);
