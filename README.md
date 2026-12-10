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

## API 키

키는 소스에 넣지 마세요. `--dart-define`으로만 넘깁니다.

| 이름 | 설명 |
| --- | --- |
| `TMDB_ACCESS_TOKEN` | TMDB v4 Read Access Token. v3 호출의 `Authorization: Bearer`로 사용합니다 |
| `OMDB_API_KEY` | OMDb 키. 없으면 IMDb / Rotten Tomatoes / Metacritic만 빠집니다 |
| `DEMO_MODE` | `true`면 키가 있어도 샘플 데이터로 동작합니다 |

TMDB 토큰이 비어 있으면 자동으로 데모 모드입니다. 데모 모드에서도 필터, 뽑기, 세션 중복 제거, 카드 UI를 확인할 수 있습니다.

### TMDB 키

1. [TMDB](https://www.themoviedb.org/) 계정을 만듭니다.
2. [API 설정](https://www.themoviedb.org/settings/api)에서 앱을 등록합니다.
3. **API Read Access Token**(v4)을 복사합니다. v3 API Key 문자열이 아닙니다.
4. 이 앱은 공식 API만 사용합니다. 약관에 따라 정보 화면에 아래 문장을 그대로 보여 줍니다.

`This product uses the TMDB API but is not endorsed or certified by TMDB.`

### OMDb 키

1. [OMDb API Key](https://www.omdbapi.com/apikey.aspx)에서 무료 키를 신청합니다.
2. 무료 키는 하루 호출 한도가 있습니다. 영화를 뽑을 때마다 IMDb ID로 한 번 조회합니다.

## 실행

```bash
flutter pub get
flutter run \
  --dart-define=TMDB_ACCESS_TOKEN=여기에_TMDB_토큰 \
  --dart-define=OMDB_API_KEY=여기에_OMDB_키
```

키 없이 데모로 실행:

```bash
flutter run
```

데모를 강제로 고정:

```bash
flutter run --dart-define=DEMO_MODE=true
```

## 빌드

Android 릴리스 APK. 저장소의 Gradle 설정은 Flutter 기본값처럼 디버그 키로 서명하므로, 기기에 설치해 보는 용도입니다. Play 스토어 제출용 서명이 아닙니다.

```bash
flutter build apk --release \
  --dart-define=TMDB_ACCESS_TOKEN=여기에_TMDB_토큰 \
  --dart-define=OMDB_API_KEY=여기에_OMDB_키
```

결과: `build/app/outputs/flutter-apk/app-release.apk`

iOS 프로젝트(`ios/`)는 포함되어 있습니다. 서명과 빌드는 Mac의 Xcode가 필요합니다. 번들 ID는 `com.kimst.moviegacha`입니다.

```bash
flutter build ios --release \
  --dart-define=TMDB_ACCESS_TOKEN=여기에_TMDB_토큰 \
  --dart-define=OMDB_API_KEY=여기에_OMDB_키
```

`--dart-define` 값은 앱 바이너리에 들어갑니다. 저장소에는 커밋하지 말고, 배포용 APK를 아무 곳에나 올리지 마세요.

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
- `data`: TMDB / OMDb / 데모 카탈로그 / 필터 저장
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
- OMDb 무료 키는 하루 1,000회 한도가 있습니다. 영화(IMDb ID)마다 받은 점수는 기기에 저장해 다시 요청하지 않습니다. 한도를 넘기면 저장된 점수를 쓰고, 없으면 TMDB 평점만 보여 준 뒤 앱을 다시 열기 전까지 새 OMDb 호출을 멈춥니다.
