-- 원본 rawdata 저장 + 분석항목 채널 컬럼
alter table review_analyses add column if not exists raw_text text;
alter table review_analysis_items add column if not exists channel text;
