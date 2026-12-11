# 무비가챠 (MovieGacha)

필터를 고른 뒤 떠 있는 **뽑기** 버튼을 누르면, 조건에 맞는 영화 **한 편**이 나옵니다. 마음에 들 때까지 다시 뽑을 수 있고, 같은 세션에서 이미 본 영화는 다시 나오지 않습니다.

Android, iOS용 Flutter 앱입니다. 화면 언어는 한국어입니다.

## 기능

- 장르(여러 개, 하나라도 포함), 제작 국가, 원어, 감독, 출연, 개봉 연도, 최소 TMDB 평점, 최소 투표 수
- 감독과 출연은 이름으로 검색한 뒤 사람 ID로 필터합니다
- 필터는 기기에 저장됩니다 (`shared_preferences`)
- 결과 카드: 포스터, 제목(한국어와 원제), 연도, 러닝타임, 장르, 감독, 주요 출연, 줄거리
- 평점: TMDB, 그리고 OMDb를 통한 IMDb / Rotten Tomatoes / Metacritic
- 사용자 리뷰: TMDB reviews
- 평론 한줄: 지금은 TMDB 리뷰 발췌와 Metacritic 점수. `CriticQuoteProvider`로 다른 출처를 붙일 수 있습니다
- 한국에서 볼 수 있는 스트리밍 / 대여 / 구매. 로고를 누르면 확인된 서비스의 제목 검색으로 이동하고, 나머지는 TMDB 시청 페이지로 이동합니다. 시청 정보 옆에 JustWatch 표기
- 정보 화면에 TMDB 고지 문구
- **내 OTT에서만 뽑기**: 구독 중인 서비스를 여러 개 고르면, 그중 한 곳이라도 한국에서 구독(정액제)으로 볼 수 있는 영화만 뽑습니다. 선택은 기기에 저장됩니다.
- **러닝타임 필터**: 최소/최대 분 범위 슬라이더(0-240분, 10분 단위)와 "90분 이하", "2시간 이하", "2시간 반 이하", "2시간 이상" 프리셋
- **등급 연출**: 평점을 종합해 SSR / SR / R / N 등급을 매기고, 카드가 나올 때 등급별 효과를 보여 줍니다. 배지를 누르면 계산 내역이 나옵니다.
- **봤어요 · 평가하기**: 결과 카드의 "봤어요 · 평가하기"로 0.5-5점(반 개 단위) 내 별점과 한줄 메모를 함께 기기에 저장합니다. 상단 "내 영화" 화면의 "봤어요" 탭에서 별점별로 묶거나 거르고, 최근 순/별점 순으로 정렬하고, 수정·삭제할 수 있습니다.
- **보고 싶어요(위시리스트)**: 결과 카드의 "보고 싶어요"로 담고(다시 누르면 빼기), "내 영화" 화면의 "보고 싶어요" 탭에서 최근 담은 순으로 봅니다. 항목의 "봤어요 · 평가하기"로 별점을 매기면 "봤어요"로 옮겨집니다. 카드에서 평가해도 위시리스트에서 빠집니다. Hive 박스 `wishlist_v1`에 기기에만 저장합니다.
- **한국어 번역**: 한국어 줄거리나 한줄 문구가 없으면 영어 원문을 가져와 기계 번역하고, 영어 리뷰와 평론 한줄(리뷰 발췌)도 번역합니다. "Metacritic 96/100" 같은 점수 문구는 번역하지 않습니다. 번역문에는 "자동 번역" 표시가 붙고, 글마다 "원문 보기" / "번역 보기"로 바꿀 수 있습니다. 정보 화면의 "영어 글 자동 번역" 스위치로 끌 수 있고(기본 켜짐) 기기에 저장됩니다.
- **국내 평점·평론 바로가기**: 네이버, 왓챠피디아, 씨네21의 검색 결과를 외부 앱/브라우저로 엽니다. 점수는 가져오지 않습니다.
- **한 줄 필터 요약**: 고른 조건은 화면 맨 위에 작은 칩 한 줄로 가로 스크롤됩니다. 맨 앞 "필터 N" 칩을 누르면 필터 화면이 열리고, 오른쪽 화살표로 모든 칩을 펼칠 수 있습니다(기본은 접힘). 필터가 없으면 "전체 영화에서 뽑기" 칩 하나만 보입니다. 뽑기 기록 초기화는 상단의 되돌리기 아이콘으로 옮겼습니다.
- **떠 있는 뽑기 버튼**: 화면 아래 가운데에 알약 모양(아이콘 + "뽑기")으로 떠 있고, 아래로 스크롤하면 아이콘만 있는 동그란 버튼으로 줄었다가 위로 스크롤하거나 맨 위에 오면 다시 펼쳐집니다. 처음과 새 영화가 나온 직후에 은은한 빛 효과가 세 번만 재생되고(시스템의 "애니메이션 줄이기"가 켜져 있으면 생략), 뽑는 중에는 스피너, 필터를 불러오는 중에는 흐린 비활성 상태입니다. 스크롤 내용 아래에는 버튼만큼 여백을 둬서 가려지지 않습니다.
- **뽑으면 맨 위로**: 새 영화가 나오면 카드가 부드럽게 맨 위로 스크롤되고, 등급 연출은 카드가 맨 위에 올라온 뒤에 시작합니다.
- **본 영화 제외**(기본 켜짐): 아카이브에 있는 영화는 뽑지 않습니다. 끄면 다시 나올 수 있고, 카드에 내 별점이 함께 보입니다.

### 화면 하단과 안드로이드 내비게이션 바

targetSdk 36(Flutter 3.50 기본값)이라 Android 15 이상에서는 앱이 화면 전체를 쓰는 edge-to-edge가 강제되고, 앱도 `SystemUiMode.edgeToEdge`로 시작합니다. 그래서 내비게이션 바 아래까지 화면이 그려지므로, 화면 맨 아래에 닿는 내용은 `bottomSafeInset(context)`(= `max(viewInsets, viewPadding, systemGestureInsets)`의 아래쪽)만큼 비웁니다. 3버튼 내비게이션(바 약 48dp)과 제스처 내비게이션(얇은 바) 모두 같은 값으로 처리됩니다. 적용 위치: 결과 카드 스크롤 여백, 필터/아카이브/정보 화면, 별점 바텀 시트(`useSafeArea`), 안내 상태 화면, 뽑기 버튼(`centerFloat`이 시스템 바 위로 올려 줌), 스낵바(플로팅). 내비게이션 바는 투명하게 두고 아이콘 색만 테마에 맞춥니다.

### 한국어 번역


- 우선순위: TMDB `ko-KR` 텍스트 → 비어 있으면 `en-US` 텍스트(줄거리, 한줄 문구) → 기계 번역. 영어 리뷰는 항상 번역 대상입니다. 한글이 충분한 글은 번역하지 않습니다.
- 번역은 프록시의 `POST /translate`가 [Workers AI](https://developers.cloudflare.com/workers-ai/) `@cf/google/gemma-4-26b-a4b-it`(추론 끔)로 합니다. 번역 전용 프롬프트이고 리뷰 속 지시문은 따르지 않도록 했습니다.
- **리뷰는 화면에 나올 때만 번역합니다.** 리뷰는 처음에 2개만 보이고 나머지는 "더 보기"를 눌러야 번역을 요청합니다. 번역 대상은 카드에 보이는 앞부분(400자)입니다.
- 번역에 실패하면(하루 무료 한도 초과, 네트워크, 서버 오류) 원문을 그대로 보여 주고 이유와 "다시 시도"를 붙입니다.
- 앱은 같은 글을 두 번 요청하지 않고(기기 메모리), 프록시도 같은 글을 두 번 번역하지 않습니다(아래 참고).
- 데모 모드에서는 번역을 쓰지 않습니다.

### 국내 평점·평론 바로가기와 OTT 링크

외부 링크는 모두 같은 순서로 엽니다(`lib/ui/core/watch/external_url_opener.dart`): **Custom Tab(`LaunchMode.inAppBrowserView`) → 외부 브라우저(`externalApplication`) → `platformDefault`**.
예전에는 `externalApplication`만 써서, 네이버·왓챠피디아·Netflix처럼 자기 도메인을 App Link로 가져가는 앱이 깔려 있으면 그 앱이 주소를 받아 검색어 없이 첫 화면만 열렸습니다. Custom Tab은 주소를 브라우저 탭에서 그대로 엽니다. Android 11+ 패키지 가시성 때문에 AndroidManifest `<queries>`에 https VIEW와 `android.support.customtabs.action.CustomTabsService`를 선언했습니다.

- 네이버: `https://m.search.naver.com/search.naver?query=제목 연도 영화` (curl 200, 결과 확인)
- 왓챠피디아: `https://pedia.watcha.com/ko-KR/search?query=제목` (브라우저 헤더로 curl 200, 결과 확인)
- 씨네21: `https://cine21.com/search?query=제목` (curl 200, 결과 확인)
- OTT 로고: TMDB 시청 페이지(`themoviedb.org/movie/{id}/watch?locale=KR`)를 먼저 엽니다. 이 페이지의 서비스 로고는 JustWatch를 거쳐 그 작품 페이지(예: netflix.com/title/…)로 바로 갑니다. TMDB 링크가 없거나 열리지 않으면 로그인 없이 결과가 나오는 웹 검색(Watcha, Apple TV, Prime Video, Google Play)을 씁니다. Netflix·TVING(로그인/온보딩으로 리다이렉트), Disney+(검색 주소 404), Wavve·쿠팡플레이(자바스크립트 앱이라 확인 불가)는 검색 주소를 쓰지 않습니다.

### 내 OTT 필터

- 목록은 TMDB `/3/watch/providers/movie?watch_region=KR&language=ko-KR`에서 받습니다. 넷플릭스, 디즈니+, 티빙, 웨이브, 왓챠, Apple TV+, 프라임 비디오를 맨 앞에 보여 주고 나머지는 "다른 서비스"에 접어 둡니다.
- 2026-12-11 기준 TMDB KR provider_id: 넷플릭스 8, 디즈니+ 337, 티빙 1883, 웨이브 356, 왓챠 97, Apple TV(+) 350, 프라임 비디오 119. (넷플릭스 광고형 1796은 "다른 서비스"에 있습니다.)
- 쿠팡플레이는 TMDB KR 목록에 없어서 고를 수 없습니다. TMDB에 생기면 이름으로 찾아 자동으로 앞쪽에 붙습니다.
- 하나라도 고르면 discover에 `watch_region=KR`, `with_watch_providers=8|1883`(`|`는 OR), `with_watch_monetization_types=flatrate`를 붙입니다. 아무것도 고르지 않으면 이전과 같습니다.
- 시청 정보는 TMDB가 JustWatch에서 받아 오는 데이터라 실제 서비스와 차이가 있거나 늦게 반영될 수 있습니다.

### 등급 계산

평점을 단순 평균하면 한 플랫폼에 표가 적은 높은 점수 하나만 있어도 SSR이 나옵니다. 그래서 다음처럼 계산합니다(`lib/domain/grading/movie_grade.dart`).

1. 출처별 점수를 0-100으로 바꿉니다: IMDb·TMDB ×10, Rotten Tomatoes %, Metacritic 그대로.
2. **베이지안 평균(축소)**: 사용자 평점은 `(n·x + m·C) / (n + m)`으로, 표 수 n이 적을수록 플랫폼 평균 C 쪽으로 당깁니다. IMDb Top 250이 쓰던 가중 평점 `WR = v/(v+m)·R + m/(v+m)·C`와 같은 꼴입니다.
   - TMDB: C = 65, m = 300 (n = TMDB vote_count)
   - IMDb: C = 63 (IMDb 가중 평점 중앙값 6.3), m = 3,000 (n = OMDb imdbVotes)
   - Rotten Tomatoes: C = 60(Fresh 기준), Metacritic: C = 58. OMDb가 리뷰 수를 주지 않아 원래 점수를 75%만 반영합니다.
   - 사용자 평점인데 표 수를 모르면 50%만 반영합니다.
3. 보정한 점수를 같은 비중으로 평균합니다.
4. **출처 수 상한**: 출처 1개면 최대 R, 2개면 최대 SR, SSR은 3개 이상일 때만.
5. **평가 부족**: 출처가 1개이거나 사용자 표 합이 100 미만이면 배지 옆에 "평가 부족"을 붙입니다.

| 등급 | 종합 점수 |
| --- | --- |
| SSR | 85 이상 (출처 3개 이상) |
| SR | 75 이상 85 미만 (출처 2개 이상) |
| R | 65 이상 75 미만 |
| N | 65 미만 |

배지나 "평가 부족"을 누르면 출처별 원래 점수 → 보정 점수, 상한 적용 여부, 계산 방법이 나옵니다.
플랫폼별 분포 정규화(z-score·백분위)는 플랫폼 전체 분포 자료가 공개된 형태로 없어 넣지 않고, 대신 플랫폼별 사전 평균 C로 위치 차이를 반영했습니다.

참고: Bayesian average(https://en.wikipedia.org/wiki/Bayesian_average), Evan Miller "Bayesian Average Ratings"(https://www.evanmiller.org/bayesian-average-ratings.html), IMDb 평점 FAQ(https://help.imdb.com/article/imdb/track-movies-tv/ratings-faq/G67Y87TFYYP6TWAV), IMDb 평점 분포(https://distributionofthings.com/imdb-movie-ratings/), Rotten Tomatoes(https://www.rottentomatoes.com/about), Metacritic 최소 리뷰 4개(https://metacritichelp.zendesk.com/hc/en-us/articles/14482677385367-What-does-tbd-mean).

### 아카이브 저장

[Hive CE](https://pub.dev/packages/hive_ce) 박스(`watched_archive_v1`)에 TMDB id, 한국어/원제, 포스터 주소, 연도, 내 별점, 메모, 저장 날짜, 종합 점수, 등급을 저장합니다. 서버로 보내지 않고 기기에만 있습니다. 앱을 지우면 함께 지워집니다.

## 디자인 (v2: "심야 극장에서 뽑은 골든 티켓")

디자인 시스템(`moviegacha-design` 명세)을 기존 구조에 맞춰 옮겼습니다. 다크가 기본이고 티켓 퍼포레이션/노치, 가챠 포일 카드 느낌을 냅니다.

- **테마**: `lib/ui/core/theme/` — `app_tokens.dart`(4pt 간격, 반경, 그림자), `app_text.dart`(타이포), `app_colors.dart`(다크/라이트 ColorScheme), `theme_extensions.dart`(`GradeColors`·`RatingAccents`·`GachaFabColors` ThemeExtension), `app_theme.dart`(컴포넌트 테마). 등급은 도메인의 `GradeTier`에 그대로 붙입니다.
- **다크 기본**: 정보 화면의 "화면"에서 다크 / 라이트 / 기기 설정을 고를 수 있고 기기에 저장됩니다(기본 다크).
- **등급**: SSR/SR/R/N 배지(sm 24 · md 28 · lg 36, 같은 색 계열 1dp 밝은 테두리)와 등급별 카드 프레임·글로우. 등급 연출은 새 색으로 다시 맞췄습니다.
- **결과 카드**: 히어로(TMDB backdrop, 없으면 포스터 블러, 그것도 없으면 그라데이션) + 겹친 포스터, 점선 티켓 구분선, 2×2 점수 타일(출처 색 막대), 5줄 줄거리 + "더보기", 액센트 막대 섹션 헤더. 외부 링크(국내 평점, OTT)만 아웃라인 버튼입니다.
- **스크롤**: 아래 여백 112dp와 하단 스크림, 기존 "스크롤하면 뽑기 버튼 축소"와 `bottomSafeInset`은 그대로. 카드 제목이 화면 위로 지나가면 앱바가 "영화 제목 + 등급 배지"로 바뀝니다.
- **뽑기 버튼**: 그라데이션 #4F46E5 → #7C3AED → #9333EA (기본 136×56, 뽑는 중 156×56, 축소 56×56).

### 폰트와 라이선스

- 화면 글꼴은 **Pretendard** 하나입니다(400/500/600/700, 원본 OTF 4개, `assets/fonts/`). 제목에도 Pretendard Bold를 씁니다. Gmarket Sans는 라이선스 근거가 약해 넣지 않았습니다.
- Pretendard © 2021 Kil Hyung-jin, **SIL Open Font License 1.1** (https://github.com/orioncactus/pretendard). 라이선스 전문은 `assets/fonts/LICENSE-Pretendard.txt`에 있고, 앱 시작 때 `LicenseRegistry`에 올려 정보 화면의 "오픈소스 라이선스"에 나옵니다.
- OFL의 Reserved Font Name 때문에 서브셋(수정본)은 이름을 바꿔야 하고, 임의의 영화 제목에 필요한 한글이 빠질 위험이 있어 원본 그대로 넣었습니다.

### 알려진 차이

- 필터 줄은 스크롤해도 사라지지 않고 항상 보입니다(명세의 floating 앱바 숨김은 넣지 않음).
- 아카이브 화면은 명세에 화면 단위 설계가 없어서, 열린 질문의 권장안(등급 배지 sm + 제목 + ★ 별점 한 줄)을 따랐습니다.

## API 키와 프록시 서버

앱에는 API 키가 들어가지 않습니다. 앱은 Cloudflare Workers에 올린 무비가챠 프록시(`worker/`)만 호출하고, TMDB 토큰과 OMDb 키는 Worker 비밀 값(secret)으로만 보관합니다. APK를 뜯어봐도 키는 나오지 않습니다.

| `--dart-define` | 설명 |
| --- | --- |
| `API_BASE_URL` | 프록시 주소. 기본값은 `https://moviegacha-api.moviegacha.workers.dev` |
| `DEMO_MODE` | `true`면 샘플 데이터로 동작합니다 |

`API_BASE_URL`을 빈 값으로 빌드해도 데모 모드입니다. 데모 모드에서도 필터, 뽑기, 세션 중복 제거, 카드 UI를 확인할 수 있습니다. 프록시에 연결하지 못하면 데모로 바꾸지 않고 네트워크 오류를 보여 줍니다.

### 프록시 (`worker/`)

| 경로 | 설명 | 엣지 캐시 |
| --- | --- | --- |
| `GET /tmdb/3/discover/movie` | discover | 1시간 |
| `GET /tmdb/3/movie/{id}` | 상세. `append_to_response`는 `credits,reviews,external_ids,watch/providers`만 허용 | 1일, `watch/providers`를 붙이면 6시간 |
| `GET /tmdb/3/movie/{id}/reviews`, `/credits` | 리뷰, 출연 | 1일 |
| `GET /tmdb/3/movie/{id}/external_ids` | IMDb ID | 7일 |
| `GET /tmdb/3/movie/{id}/watch/providers` | 시청 가능 서비스 | 6시간 |
| `GET /tmdb/3/genre/movie/list` | 장르 | 7일 |
| `GET /tmdb/3/search/person` | 감독, 배우 검색 | 1일 |
| `GET /tmdb/3/watch/providers/movie` | 내 OTT 필터의 서비스 목록 (`watch_region=KR`) | 1일 |
| `POST /translate` | 영어 → 한국어 번역. 본문 `{"text": "...", "target": "ko"}`, 최대 6,000자 | 같은 글(조각)은 30일 |
| `GET /omdb?i=tt...` | IMDb ID로 OMDb 조회. `i` 외 파라미터는 버립니다 | 7일 (정상 응답만) |
| `GET /health` | 상태 확인 | 없음 |

- 목록에 없는 TMDB 경로는 404, GET이 아니면 405입니다.
- 클라이언트가 보낸 `api_key`, `apikey` 같은 키 파라미터는 버리고 Worker가 자기 키를 붙입니다.
- `X-App: moviegacha` 헤더가 없으면 403입니다. 앱 식별용일 뿐 보안 장치는 아닙니다.
- [Workers Rate Limiting](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) 바인딩으로 IP(IPv6는 /64)당 60초에 120회까지 받고, 넘으면 429입니다. Cloudflare 위치마다 따로 세는 근사치라 조금 넘을 수 있습니다.
- `POST /translate`: 성공하면 `{text, cached, model, chunks}`, 입력이 잘못되면 400/413, 하루 무료 한도를 넘기면 `503 {"error":"translate_unavailable","reason":"quota"}`, 그 밖의 오류는 `reason: "error"`입니다. 번역 전용 요청 제한은 IP당 60초에 30회(기본 120회 제한과 함께 적용)입니다.
- 번역 캐시: 1,200자 이하 조각마다 `SHA-256(모델 + 프롬프트 버전 + 대상 언어 + 조각)`을 키로 `caches.default`에 30일 저장합니다. 모델이나 프롬프트가 바뀌면 키가 달라집니다. 한도 초과가 나면 5분 동안 새 번역 호출을 멈춥니다(캐시된 글은 계속 나옵니다).
- Workers AI 한도: 무료 플랜은 하루 10,000 Neuron([가격 문서](https://developers.cloudflare.com/workers-ai/platform/pricing/))이고 매일 00:00 UTC(한국 시간 오전 9시)에 초기화됩니다. 이 모델은 입력 100만 토큰당 9,091, 출력 100만 토큰당 27,273 Neuron입니다. 모든 사용자가 이 한도를 나눠 씁니다.
- 캐시는 Cloudflare Cache API(`caches.default`)이고 위치(데이터센터)마다 따로 쌓입니다. 응답의 `X-Cache` 헤더가 `HIT` 또는 `MISS`입니다.

배포 (Node 20 이상):

```bash
cd worker
npm install
export CLOUDFLARE_API_TOKEN=...   # "Edit Cloudflare Workers" 템플릿 토큰
export CLOUDFLARE_ACCOUNT_ID=...
npx wrangler deploy
npx wrangler secret put TMDB_TOKEN   # TMDB v4 Read Access Token
npx wrangler secret put OMDB_KEY     # OMDb API 키
```

비밀 값은 저장소에 커밋하지 마세요. 로컬 `wrangler dev`용 `.dev.vars`는 `.gitignore`에 있습니다. Worker 테스트는 `npm test`, 타입 검사는 `npm run typecheck`입니다.

Cloudflare Workers 무료 플랜은 하루 10만 요청, 요청당 CPU 10ms 한도가 있습니다. 한도를 넘으면 과금되지 않고 요청이 거절됩니다.

### TMDB 키

1. [TMDB](https://www.themoviedb.org/) 계정을 만듭니다.
2. [API 설정](https://www.themoviedb.org/settings/api)에서 앱을 등록합니다.
3. **API Read Access Token**(v4)을 복사해 Worker의 `TMDB_TOKEN`에 넣습니다. v3 API Key 문자열이 아닙니다.
4. 이 앱은 공식 API만 사용합니다. 약관에 따라 정보 화면에 아래 문장을 그대로 보여 줍니다.

`This product uses the TMDB API but is not endorsed or certified by TMDB.`

### OMDb 키

1. [OMDb API Key](https://www.omdbapi.com/apikey.aspx)에서 무료 키를 신청해 Worker의 `OMDB_KEY`에 넣습니다.
2. 무료 키는 하루 1,000회 한도가 있고, 모든 사용자가 이 한도를 나눠 씁니다. Worker가 IMDb ID별로 7일 캐시하고, 앱도 기기에 저장해 다시 요청하지 않습니다.

## 실행

```bash
flutter pub get
flutter run
```

다른 프록시 주소로 실행:

```bash
flutter run --dart-define=API_BASE_URL=https://내-worker.workers.dev
```

데모로 실행:

```bash
flutter run --dart-define=DEMO_MODE=true
```

## 빌드

Android 릴리스 APK. 저장소의 Gradle 설정은 Flutter 기본값처럼 디버그 키로 서명하므로, 기기에 설치해 보는 용도입니다. Play 스토어 제출용 서명이 아닙니다.

```bash
flutter build apk --release --split-per-abi
```

결과: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (일반 안드로이드폰), `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk`

iOS 프로젝트(`ios/`)는 포함되어 있습니다. 서명과 빌드는 Mac의 Xcode가 필요합니다. 번들 ID는 `com.kimst.moviegacha`입니다.

```bash
flutter build ios --release
```

## 테스트

```bash
flutter analyze
flutter test
```

- 무작위 페이지 선택(TMDB page 상한 500)과 세션 중복 제거
- discover 쿼리 조합
- 데모 카탈로그 필터
- 메인 화면 위젯 테스트(목 데이터)
- 디자인 시스템 스모크 테스트(다크/라이트), 등급 임계값, 배지 크기, 점수 그리드, 테마 설정, 폰트 라이선스 등록

## 구조

- `domain`: 모델, 저장소 인터페이스, discover 쿼리, 무작위 선택
- `data`: TMDB / OMDb(프록시 경유) / 데모 카탈로그 / 필터 저장
- `worker`: Cloudflare Workers 프록시 (TypeScript)
- `ui`: Riverpod ViewModel과 화면

평론 한줄을 추가하려면 `CriticQuoteProvider`를 구현하고 `lib/ui/app_providers.dart`의 `criticQuoteProvider` 목록에 넣으면 됩니다.

## 한계

- 평론 원문을 주는 공식 무료 API가 없습니다. 네이버, 왓챠, Rotten Tomatoes 페이지는 긁지 않습니다.
- 시청 로고의 직접 검색은 Netflix, Watcha, Wavve, Apple TV, Apple TV+, Google Play Movies만 연결했습니다. Disney+는 공개 검색 주소를 확인하지 못했고, TVING과 쿠팡플레이는 검색 주소는 있으나 TMDB provider_id를 확인하지 못해 TMDB 시청 링크로 엽니다.
- TMDB `with_crew`는 감독 직군만이 아니라 그 사람이 크루로 참여한 작품입니다.
- discover의 `page`는 500이 한계입니다. 그 뒤 결과는 API가 주지 않습니다.
- 한 번의 뽑기는 최대 8페이지만 살펴봅니다. 큰 목록에서 그 페이지가 이미 본 영화뿐이면, 목록이 끝났다고 단정하지 않고 한 번 더 뽑으라고 안내합니다.
- 페이지 안 개수가 다른 마지막 페이지 때문에 완전한 균등 무작위는 아닙니다.
- 장르를 여러 개 고르면 OR(`|`)입니다. 고른 장르를 모두 포함한 영화만 원하지 않습니다.
- 한국어 제목이나 줄거리가 비어 있으면 영어 텍스트로 채우고, 그 영어 글은 기계 번역합니다. 기계 번역이라 어색하거나 틀릴 수 있어 원문 보기를 둡니다.
- 번역 한도는 모든 사용자가 하루 10,000 Neuron을 나눠 씁니다. 짧은 줄거리·한줄 문구는 글 하나에 몇 Neuron, 400자 리뷰는 4~5 Neuron 안팎이라 캐시가 없을 때 영화 몇백 편 분량입니다(추정). 넘으면 원문이 보입니다.
- "평론 한줄" 칸의 영어 리뷰 발췌는 번역하지 않습니다(사용자 리뷰 영역만 번역).
- 왓챠피디아는 자동 요청(curl 등)에는 403을 주는 경우가 있습니다. 앱은 사용자의 브라우저/앱으로 여니 일반 접속에는 영향이 없지만, 사이트 쪽 변경으로 주소 형식이 바뀔 수 있습니다.
- 데모 인물 ID는 샘플 카탈로그용입니다. 실데이터에서는 검색 결과의 TMDB 사람 ID를 씁니다.
- OMDb 무료 키는 하루 1,000회 한도가 있고, 프록시 뒤에서 모든 사용자가 나눠 씁니다. 영화(IMDb ID)마다 받은 점수는 기기에 저장해 다시 요청하지 않습니다. 한도를 넘기면 저장된 점수를 쓰고, 없으면 TMDB 평점만 보여 준 뒤 앱을 다시 열기 전까지 새 OMDb 호출을 멈춥니다.
