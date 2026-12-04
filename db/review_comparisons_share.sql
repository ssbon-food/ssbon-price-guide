-- 리뷰 비교 보고서 공유
alter table public.review_comparisons add column if not exists is_shared   boolean not null default false;
alter table public.review_comparisons add column if not exists shared_with uuid[];          -- null = 모든 팀원
alter table public.review_comparisons add column if not exists owner_name  text;
alter table public.review_comparisons add column if not exists snap        jsonb;           -- 비교에 쓴 보고서 요약(받은 사람이 볼 수 있게)

-- 받은 사람은 읽기만
drop policy if exists rc_shared_select on public.review_comparisons;
create policy rc_shared_select on public.review_comparisons
  for select to authenticated
  using (is_shared and (shared_with is null or auth.uid() = any(shared_with)));

-- 공유받은 비교에 포함된 보고서의 리뷰 원문도 읽을 수 있게
create or replace function public.ssbon_can_read_analysis(aid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.review_analyses a where a.id = aid and a.user_id = auth.uid())
      or exists (select 1 from public.shared_review_analyses s
                   join public.review_analyses a on a.id = s.source_id
                  where s.source_id = aid
                    and s.shared_by = a.user_id
                    and (s.shared_with is null or auth.uid() = any(s.shared_with)))
      or exists (select 1 from public.review_comparisons c
                  where c.is_shared
                    and (c.shared_with is null or auth.uid() = any(c.shared_with))
                    and c.snap @> jsonb_build_array(jsonb_build_object('aid', aid::text)));
$$;
revoke all on function public.ssbon_can_read_analysis(uuid) from public;
grant execute on function public.ssbon_can_read_analysis(uuid) to authenticated;
