# 무비가챠 (MovieGacha)

필터를 고른 뒤 **가챠 돌리기**를 누르면, 조건에 맞는 영화 **한 편**이 나옵니다. 마음에 들 때까지 다시 뽑을 수 있고, 같은 세션에서 이미 본 영화는 다시 나오지 않습니다.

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
| `GET /omdb?i=tt...` | IMDb ID로 OMDb 조회. `i` 외 파라미터는 버립니다 | 7일 (정상 응답만) |
| `GET /health` | 상태 확인 | 없음 |

- 목록에 없는 TMDB 경로는 404, GET이 아니면 405입니다.
- 클라이언트가 보낸 `api_key`, `apikey` 같은 키 파라미터는 버리고 Worker가 자기 키를 붙입니다.
- `X-App: moviegacha` 헤더가 없으면 403입니다. 앱 식별용일 뿐 보안 장치는 아닙니다.
- [Workers Rate Limiting](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) 바인딩으로 IP(IPv6는 /64)당 60초에 120회까지 받고, 넘으면 429입니다. Cloudflare 위치마다 따로 세는 근사치라 조금 넘을 수 있습니다.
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
- 한국어 제목이나 줄거리가 비어 있으면 영어 텍스트로 채웁니다.
- 데모 인물 ID는 샘플 카탈로그용입니다. 실데이터에서는 검색 결과의 TMDB 사람 ID를 씁니다.
- OMDb 무료 키는 하루 1,000회 한도가 있고, 프록시 뒤에서 모든 사용자가 나눠 씁니다. 영화(IMDb ID)마다 받은 점수는 기기에 저장해 다시 요청하지 않습니다. 한도를 넘기면 저장된 점수를 쓰고, 없으면 TMDB 평점만 보여 준 뒤 앱을 다시 열기 전까지 새 OMDb 호출을 멈춥니다.
