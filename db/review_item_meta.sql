-- 리뷰 원문 옆에 구매일자·구매옵션을 보여주기 위한 컬럼 (별점은 기존 rating 컬럼 사용)
alter table review_analysis_items add column if not exists review_date text;
alter table review_analysis_items add column if not exists purchase_option text;
