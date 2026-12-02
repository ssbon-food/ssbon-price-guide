# 리뷰 분석기 (1단계)

기존 가격도구 사이트에 추가된 리뷰 키워드 분석 페이지입니다.
로그인/승인(`users`)과 Supabase 연결을 그대로 재사용합니다.

## 구성 파일
- `review-analyzer.html` — 분석 페이지 (업로드 → Sonnet 분류 → 결과 → 저장/공유)
- `db/review_analyzer.sql` — 전용 테이블 + RLS
- 기존 6개 페이지 상단 메뉴에 "리뷰 분석기" 링크 추가

## 설치 (한 번만)
1. **DB**: Supabase 대시보드 → SQL Editor → `db/review_analyzer.sql` 전체 실행.
   - 새 테이블: `review_keyword_dict`, `review_analyses`, `review_analysis_items`, `shared_review_analyses`
   - ※ RLS 정책 명명/권한이 기존 테이블과 다르면 맞춰 조정.
2. **배포**: 기존과 동일(GitHub Pages). 파일만 추가하면 됩니다.

## 사용 (v2 · 2단계 방식)
1. 품목 선택 → 리뷰 붙여넣기(추출 포맷/한 줄 모두 인식) → "리뷰 인식" → 전처리 요약(전체/내용있음/체험단/기간)
2. "AI 키워드 자동 도출" → 긍정 10~15 / 부정 5~10 키워드 자동 생성 → 사용자가 추가·수정·삭제 → "사전으로 저장"(품목별)
3. "이 키워드로 정량 분석" → 확정 키워드로만 분류(근거 인용·오분류 방지) → 키워드별 건수·비율 집계 보고서
4. 내 보관함 저장 / 전 직원 공유 / 키워드사전 반영

## 사용
1. 로그인 후 상단 메뉴 **리뷰 분석기**.
2. **① 설정**: 품목 선택 → (1단계) 개인 Anthropic API 키 입력·저장.
   - 키 발급: https://console.anthropic.com/settings/keys
   - 키는 사용자 브라우저(localStorage)에만 저장됩니다.
3. **② 리뷰 입력**: 한 줄 = 한 리뷰로 붙여넣기(또는 CSV/TXT 업로드) → "리뷰 인식".
4. **③ 분석**: "키워드 분석 시작". 저장된 품목 키워드사전이 있으면 자동 주입되어 같은 체계로 분류됩니다.
5. **④ 결과**: 긍/부정 키워드 집계 + 리뷰별 근거. 내 보관함 저장 / 전 직원 공유 / 키워드사전 반영.

## 분석 품질 규칙 (프롬프트에 내장)
- 100% LLM 문맥 분류, 행번호+발췌 **근거 인용**, 추정 금지
- **형태소 단위** 탐색 + 제외표현(excludes) 반영 ("비린맛없이" 등 오탐 방지)
- 대량 정확도 저하 방지를 위해 30개 단위 **청킹**

## A → B 전환 (정식 배포 전)
개인 키(A) → 공유 키+프록시(B)로 바꾸는 작업은 `review-analyzer.html`의
`API` 객체 **한 곳**만 수정합니다.
```js
const API = {
  mode: 'proxy',                 // 'personal' → 'proxy'
  model: 'claude-sonnet-5-5',
  proxyUrl: 'https://<워커-또는-함수-URL>',  // 공유키를 숨긴 서버리스 함수
  ...
};
```
프록시(예: Cloudflare Workers / Vercel Functions)는 회사 키를 서버에만 두고,
`{system, user, model}`을 받아 Anthropic API로 중계한 뒤 `{text}`를 돌려주면 됩니다.
화면·DB·분석 로직은 그대로입니다.

## 모델
- 기본값 `claude-sonnet-5-5`. 콘솔에서 사용 가능한 최신 Sonnet ID로 교체 가능
  (`API.model` 한 곳).
