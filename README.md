# MovieLog

영화를 기록하는 Flutter 앱. UMC 11th 워크북 과제 프로젝트입니다.

영화 원본 정보(제목·포스터·장르·`movieId`)는 **TMDB** 가 담당하고,
회원·평점·즐겨찾기는 **MovieLog 자체 백엔드**가 담당합니다.
두 서버는 baseUrl 과 인증 방식이 다르므로 Dio Client 를 끝까지 분리합니다.

## 시작하기

```bash
# 1) TMDB Read Access Token 넣기
cp .env.example .env
#   .env 를 열어 TMDB_ACCESS_TOKEN= 뒤에 발급받은 Token 을 붙여넣습니다.
#   (짧은 API Key 가 아니라 긴 문자열인 API Read Access Token 입니다)

# 2) 실행
flutter pub get
flutter run
```

`.env` 는 `.gitignore` 에 등록되어 커밋되지 않습니다.
Token 을 캡처·커밋 메시지·채팅에 그대로 붙여넣지 않습니다. 노출됐다면 폐기하고 새로 발급합니다.

> Flutter asset 에 포함된 값은 배포 앱에서 완전한 비밀로 보호되지 않습니다.
> 실제 운영 서비스에서는 백엔드 Proxy 를 두고 Token 을 서버에만 보관해야 합니다.

8주차부터 앱은 **로그인**으로 시작합니다. 로그인하면 서버가 Access Token(JWT)을 주고,
그 Token 을 `flutter_secure_storage` 에 저장해 앱을 껐다 켜도 로그인 상태를 이어갑니다.
보호 API 는 요청 Header 의 Token 으로 요청자를 식별하므로, **요청 어디에도 memberId 를
보내지 않습니다.**

```bash
# 계정이 없으면 로그인 화면의 '회원가입' 으로 먼저 가입합니다. (v6 POST /v6/members)
# 가입은 로그인이 아니므로, 가입 뒤에는 로그인 화면으로 돌아가 로그인합니다.
```

비밀번호는 어디에도 저장하지 않습니다. 저장하는 것은 Access Token 하나(보안 저장소)와,
"이메일 저장" 을 체크한 경우의 **이메일**(`shared_preferences`)뿐입니다.
JWT·Authorization Header 는 로그·PR·스크린샷에 남기지 않습니다.
(`ApiLoggingInterceptor` 가 Header 와 응답 body 의 `accessToken` 을 `***` 로 가립니다)

## 구조 — UI Layer 와 Data Layer 분리

```
lib/
├─ main.dart                      — .env 로드 후 runApp
├─ movie_log_app.dart             — MultiProvider + MaterialApp.router
├─ router/app_router.dart         — Route 마다 ChangeNotifierProvider 로 ViewModel 생성
│
├─ core/                          [Data Layer] 앱 전역 설정
│  ├─ config/tmdb_config.dart            — .env 에서 Token 을 읽는 한 곳
│  ├─ storage/token_storage.dart         — Access Token 보안 저장소      (8주차)
│  └─ network/
│     ├─ tmdb_client.dart                — TMDB 전용 Dio Client
│     ├─ movie_log_client.dart           — 공개용 + 보호용 Client 2개     (8주차)
│     ├─ auth_interceptor.dart           — 보호 경로에만 Bearer 부착      (8주차)
│     ├─ api_error.dart                  — 실패 응답의 code/message 추출  (8주차)
│     └─ api_logging_interceptor.dart    — 요청·응답·오류 로그 (Token 마스킹)
│
├─ data/                          [Data Layer]
│  ├─ models/
│  │  ├─ tmdb_movie_dto.dart             — TMDB 응답 DTO
│  │  ├─ tmdb_movie_page_dto.dart
│  │  ├─ tmdb_genre_dto.dart
│  │  ├─ check_result.dart               — {"available": bool}        (6주차)
│  │  ├─ rating_dto.dart                 — 평점 한 건                  (6주차)
│  │  ├─ rating_with_movie.dart          — 평점 + TMDB 영화 한 쌍       (6주차)
│  │  ├─ common_response.dart            — v6 공통 응답 Wrapper<T>     (7주차)
│  │  ├─ create_member_request.dart      — 회원가입 요청 body          (7주차)
│  │  ├─ sign_up_models.dart             — 가입 성공 result            (7주차)
│  │  ├─ rating_request.dart             — 평점 등록·수정 요청 body     (7주차)
│  │  ├─ login_models.dart               — 로그인 요청/result          (8주차)
│  │  └─ member_info.dart                — GET me 의 내 정보           (8주차)
│  ├─ services/
│  │  ├─ tmdb_movie_service.dart         — HTTP 요청과 DTO 변환만 담당
│  │  ├─ sign_up_service.dart            — 중복 확인 + 회원가입 POST    (7주차)
│  │  ├─ rating_api_service.dart         — 공개 조회 + 보호 쓰기 (2 Client) (8주차)
│  │  ├─ auth_api_service.dart           — 로그인 (공개 Client)         (8주차)
│  │  └─ member_api_service.dart         — 내 정보 조회·수정 (보호 Client) (8주차)
│  └─ preferences/
│     ├─ genre_preference.dart           — 마지막으로 고른 장르 ID 저장
│     └─ saved_email_preference.dart     — '이메일 저장' 체크 값         (8주차)
│
├─ view_models/                   [UI Layer] 화면(페이지)마다 하나
│  ├─ movie_home_view_model.dart         — 인기 영화 5개
│  ├─ movie_list_view_model.dart         — 최대 30개 수집, 장르 필터
│  ├─ sign_up_view_model.dart            — 중복 확인 + 회원가입 제출     (7주차)
│  ├─ movie_detail_view_model.dart       — 평점 등록                   (7주차)
│  ├─ my_ratings_view_model.dart         — 평점 조회·수정·삭제          (7주차)
│  ├─ auth_view_model.dart               — 로그인·세션 복원·로그아웃     (8주차)
│  ├─ edit_profile_view_model.dart       — 닉네임 수정                 (8주차)
│  ├─ session_rating_store.dart          — 이번 세션에 등록한 평점       (8주차)
│  ├─ learning_member_session.dart       — 가입 응답의 memberId (앱 전역)
│  └─ submit_status.dart                 — idle/submitting/success/error
│
├─ screens/                       [UI Layer] View
│  ├─ login/login_screen.dart            — 로그인 + 만료 안내 Snackbar   (8주차)
│  ├─ profile/
│  │  ├─ profile_screen.dart             — GET me 기반 마이페이지        (8주차)
│  │  └─ edit_profile_screen.dart        — 닉네임 수정                  (8주차)
│  ├─ movie_detail/
│  │  ├─ movie_detail_loader.dart        — extra 가 없으면 TMDB 재조회   (7주차)
│  │  └─ movie_detail_screen.dart        — 평점 등록
│  └─ my_ratings/                        — 조회·수정·삭제·다중 삭제      (7주차)
└─ widgets/                       [UI Layer] 공통 Widget
   ├─ tmdb_poster_image.dart
   ├─ movie_log_text_form_field.dart     — errorText·오른쪽 버튼 자리를 받는다
   ├─ movie_log_button.dart              — 기본·통신 중·비활성 버튼     (6주차)
   ├─ movie_rating_input.dart            — 1~5 정수 별점                (7주차)
   ├─ rating_dialog.dart                 — 별점 + 코멘트 입력 Dialog     (7주차)
   └─ loading_overlay.dart               — 화면 위 진행 오버레이         (7주차)
```

### 책임 분리

| 계층 | 하는 일 | 하지 않는 일 |
| --- | --- | --- |
| View (screens, widgets) | 상태를 읽어 그리고, 입력을 ViewModel 에 전달 | API 호출, JSON 파싱 |
| ViewModel | Loading/Empty/Error/Success 관리, **화면 정책**(5개·30개·선택 장르) | HTTP, DTO 변환 |
| Service | HTTP 요청, 응답 JSON → DTO | 개수 제한, 필터링 |
| Model (DTO) | 값만 담는다 | 자신이 어떻게 그려지는지 모른다 |

`TmdbMovieService` 는 상태를 갖지 않으므로(stateless) 여러 ViewModel 이
`MultiProvider` 에 등록된 **같은 인스턴스 하나**를 공유합니다.
화면별 ViewModel 은 각 Route 안의 `ChangeNotifierProvider` 가 만들고 dispose 까지 맡습니다.

> `MultiProvider` 는 `MaterialApp.router` 를 감싸는 최상단에 두어야 합니다.
> GoRouter 는 화면을 옮길 때마다 그 Route 의 Widget Tree 를 새로 만들기 때문에,
> Provider 가 특정 화면 하위에만 있으면 다른 Route 로 이동한 화면은
> `context.read` 로 그 Provider 를 찾지 못하고 오류가 납니다.

### context.watch 와 Consumer

화면 전체가 아니라 목록 영역만 다시 그리면 되므로 이 프로젝트는 `Consumer` 를 씁니다.
`context.watch` 는 호출한 Widget 의 `build()` 전체를 다시 실행하지만,
`Consumer` 는 자신의 `builder` 범위만 다시 실행합니다.
버튼 탭·재시도처럼 한 번만 메서드를 부를 때는 `context.read` 를 씁니다.

## 사용하는 TMDB API

| 용도 | Method | URL | 주요 Query |
| --- | --- | --- | --- |
| 인기 영화 | GET | `/movie/popular` | `language=ko-KR`, `page` |
| 영화 탐색 | GET | `/discover/movie` | `language`, `page`, `sort_by=popularity.desc`, `include_adult=false`, `include_video=false`, `with_genres` |
| 장르 목록 | GET | `/genre/movie/list` | `language=ko` |
| 영화 상세 | GET | `/movie/{movie_id}` | `language=ko-KR` |

포스터는 `poster_path` 가 파일 경로만 내려오므로
`https://image.tmdb.org/t/p/w500` + `poster_path` 로 조합합니다. (`TmdbPosterImage`)

## 사용하는 MovieLog 백엔드 API (v8)

baseUrl 은 `https://workbook.devnoco.com` 입니다. 9주차에 **모든 경로를 `v8` 로** 올리고
즐겨찾기 API 를 더했습니다. 가입·중복 확인까지 포함해 계약 내용은 그대로고 경로만
바뀌었습니다. (v8 Swagger 로 확인했습니다)

### 공개 API — Token 을 보내지 않습니다

| 용도 | Method | URL | 성공 응답 |
| --- | --- | --- | --- |
| 닉네임 중복 확인 | GET | `/v8/members/nickname/{nickname}` | 200 + `{"available": true}` |
| 이메일 중복 확인 | GET | `/v8/members/email/{email}` | 200 + `{"available": true}` |
| 회원가입 | POST | `/v8/members` | 201 + 공통 응답(`result` = 회원 정보) |
| 로그인 | POST | `/v8/auth/login` | 200 + 공통 응답(`result` = nickname, accessToken) |
| 유저별 평점 조회 | GET | `/v8/members/{memberId}/ratings` | 200 + 평점 배열 (없으면 `[]`) |

### 보호 API — `Authorization: Bearer {accessToken}` 이 필요합니다

| 용도 | Method | URL | 성공 응답 |
| --- | --- | --- | --- |
| 내 정보 조회 | GET | `/v8/members/me` | 200 + 공통 응답(`result` = 이메일·닉네임·가입일) |
| 내 정보 수정 | PATCH | `/v8/members/me` | 200 + 공통 응답(`result` = 수정된 내 정보) |
| 평점 등록 | POST | `/v8/ratings` | 201 + 공통 응답(`result` = **Rating 객체**) |
| 평점 수정 | PATCH | `/v8/ratings/{ratingId}` | 200 + 공통 응답(`result` = Rating 객체) |
| 평점 삭제 | DELETE | `/v8/ratings/{ratingId}` | **200** + `result: null` |
| **즐겨찾기 등록** | POST | `/v8/favorites` | 201 + 공통 응답(`result` = Favorite 객체) |
| **내 즐겨찾기 목록** | GET | `/v8/favorites` | 200 + 공통 응답(`result` = 배열, 없으면 `[]`) |
| **즐겨찾기 여부** | GET | `/v8/favorites/{movieId}` | 200 + 공통 응답(`result` = `{isFavorite}`) |
| **즐겨찾기 해제** | DELETE | `/v8/favorites/{movieId}` | **200** + `result: null` |

즐겨찾기 경로의 `{movieId}` 는 favoriteId 가 **아니라 TMDB 영화 id** 입니다. 상세 화면이
들고 있는 값이 그것이기 때문입니다. 이 API 들에는 page 파라미터가 없습니다.
페이지네이션은 TMDB Discover/Search 쪽 이야기입니다.

### v7 → v8 은 경로만 바뀌었습니다

8주차에 연동한 API 는 v8 에서도 계약이 같아서 경로의 `/v7` 을 `/v8` 로 바꾸는 것이
전부였습니다. 대신 `AuthInterceptor` 의 보호 경로 판정에 **Method 가 들어왔습니다.**
즐겨찾기는 같은 경로라도 Method 에 따라 명세에 없는 요청이 있기 때문입니다.

```dart
final favorites =
    (path == '/v8/favorites' && (method == 'GET' || method == 'POST')) ||
        (_favoriteItem.hasMatch(path) &&      // ^/v8/favorites/[1-9]\d*$
            (method == 'GET' || method == 'DELETE'));
```

`{movieId}` 자리를 양의 정수로 제한한 이유는, `/v8/favorites/latest` 같은 오타가 보호
경로로 오인돼 Token 이 실려 나가지 않게 하기 위해서입니다.

### v6 → v7 로 무엇이 바뀌었나 (8주차 기록)

URL 수정만이 아닙니다. Authorization Header, 성공 status, result 타입, 오류 code 가
**함께** 바뀝니다. 하나만 고치면 "성공한 삭제가 실패로 보이는" 상태가 됩니다.

| 동작 | v6 | v7 |
| --- | --- | --- |
| 등록 path | `/v6/members/{memberId}/ratings` | `/v7/ratings` |
| 수정·삭제 path | 같은 경로 + `{ratingId}` | `/v7/ratings/{ratingId}` |
| 사용자 식별 | path 의 memberId | `Authorization: Bearer ...` |
| 등록 result | ID? / null (계약 불확실) | Rating 객체 |
| 수정 result | null | Rating 객체 |
| 삭제 성공 | 204, 본문 없음 | 200, Wrapper + `result: null` |
| 도메인 오류 | `COMMON4xx` 중심 | `AUTH` / `MEMBER` / `RATING` 계열 |

**memberId 를 body 나 query 로 옮기지 않았습니다.** v7 보호 요청에는 보낼 자리가 없습니다.
값을 받지 않는 것이 그 값을 조작당하지 않는 방법입니다.

v7 이 result 를 돌려주므로 **등록·수정 뒤에 목록을 다시 조회하지 않습니다.** v6 에서는
result 가 null 이라 저장 뒤 GET 을 한 번 더 보냈고, 그 GET 이 실패하면 "저장은 됐는데
화면은 실패" 로 보이는 문제가 있었습니다. (7주차 트러블슈팅 No.8)

### 오류 code 를 어떻게 나누는가

v7 은 code 가 도메인별로 갈라져 **status 만으로는 처리를 정할 수 없습니다.**
같은 401 이 로그인 입력 오류일 수도, 보호 요청의 Token 만료일 수도 있습니다.

| code | 상태 | 어디에 보여주고 무엇을 하는가 |
| --- | --- | --- |
| `AUTH401_1` | 401 | 로그인 Form 오류 문구. **세션을 정리하지 않습니다.** |
| `AUTH401_2/3/4` | 401 | Token 없음·무효·만료 → 세션 정리 후 `/login` + 만료 Snackbar |
| `RATING403_1` | 403 | 안내만. 인가 실패이므로 **로그아웃하지 않습니다.** |
| `RATING409_1` | 409 | "이미 평점을 남겼어요" 안내. 기존 기록을 확인하게 합니다. |
| `RATING404_1` | 404 | 목록이 서버와 어긋났다는 신호 → 안내 + 목록 새로고침 |
| `MEMBER409_1` | 409 | 닉네임 입력칸 아래 errorText. **입력값을 유지합니다.** |
| `COMMON400` | 400 | 서버 `message` 를 그대로 입력칸 아래에 씁니다. |
| (code 없음) | — | 네트워크·타임아웃. 재시도 안내. **401 이 아닙니다.** |

`isSessionExpiredCode()` 가 "세션을 정리할 401" 셋만 골라냅니다. 401 을 전부 한 처리로
묶으면 로그인 실패 한 번에 "로그인이 만료됐어요" Snackbar 가 뜨고, 403 한 번에
로그아웃됩니다.

## 인증 흐름

### 두 가지 로그인 경로를 구분합니다

```
신규 로그인   POST /v7/auth/login → Token 저장 → signedIn → MainShell 이 GET me
앱 재시작    저장소에서 Token 읽기 → GET me 로 서버 검증 → 성공 뒤에만 signedIn
```

**Token 문자열이 있다는 이유만으로 signedIn 으로 넘어가지 않습니다.** 이미 만료된
Token 으로 홈에 들어가면, 뒤늦게 보호 화면에서 401 을 받고 사용자가 영문도 모른 채
로그인 화면으로 튕깁니다. 그래서 재시작 흐름은 GET me 로 서버에 물어본 뒤 확정합니다.

반대로 신규 로그인은 방금 서버가 발급한 Token 이므로 같은 요청을 한 번 더 보내지
않습니다. 내 정보는 세 탭을 감싸는 `MainShell` 이 한 번 불러옵니다.
(홈 `initState` 에서 부르면, 로그인 후 바로 `/my` 로 들어가는 경우 member 가 빕니다)

### 세션 확인 실패와 Token 무효를 구분합니다

| 상황 | 상태 | Token |
| --- | --- | --- |
| `AUTH401_2/3/4` (서버의 확답) | `signedOut` + 만료 Snackbar | **삭제** |
| 네트워크·타임아웃 | `retryRequired` (스플래시 + 다시 시도) | **유지** |
| 기기 저장소 읽기 실패 | `retryRequired` | **유지** |

지하철에서 앱을 켰다고 로그인 정보를 잃으면 안 됩니다.

### Client 를 둘로 나눕니다

```
TMDB Client            Authorization: Bearer {TMDB_READ_ACCESS_TOKEN}
MovieLog 공개 Client    Header 없음        — 로그인, 중복 확인, 공개 평점 조회
MovieLog 보호 Client    Authorization: Bearer {MOVIELOG_JWT}  ← AuthInterceptor
```

Interceptor 는 클래스를 만드는 것만으로 동작하지 않습니다. 붙이는 대상은 화면도,
개별 API 메서드도 아니라 **Client(Dio 인스턴스) 하나**입니다.

`AuthInterceptor` 는 등록 위치와 별도로 host·path 를 한 번 더 확인합니다. 절대 URL 로
요청하면 baseUrl 이 무시되므로, 보호용 Client 로 TMDB 나 이미지 CDN 을 부르는 코드가
생기면 **우리 Token 이 남의 서버로 새 나갑니다.** 등록 위치만으로는 그것을 막을 수
없습니다. (`test/auth_interceptor_test.dart` 가 이 경계를 고정합니다)

`RatingApiService` 는 Dio 를 **두 개** 받습니다. 쓰기는 보호 API 로 바뀌었지만 유저별
평점 조회는 공개 API 로 남았기 때문입니다. 어떤 Client 로 보낼지는 Service 가 메서드별로
정하므로 ViewModel 코드는 바뀌지 않았습니다.

### 화면 이동은 Router 하나가 정합니다

로그인 화면은 `AuthViewModel.login()` 만 부르고 `context.go('/home')` 을 하지 않습니다.
상태가 `signedIn` 으로 바뀌면 GoRouter 의 `redirect` 가 홈으로 보냅니다.

```dart
AuthStatus.initializing || AuthStatus.retryRequired => atStart ? null : '/',
AuthStatus.signedOut    || AuthStatus.authenticating => atPublic ? null : '/login',
AuthStatus.signedIn                                  => (atStart || atPublic) ? '/home' : null,
```

이렇게 하면 로그인·로그아웃·Token 만료가 **같은 규칙 한 곳**을 지나갑니다. 세 곳에
흩어 놓으면 하나만 빠뜨려도 로그아웃한 뒤 보호 화면이 그대로 남습니다.

`redirect` 는 이동할 때만 호출되므로 `refreshListenable: authViewModel` 을 걸어
상태 변경에도 다시 검사하게 했습니다. 그래서 Router 를 `final appRouter = GoRouter(...)`
상수에서 `createRouter(authViewModel)` 함수로 바꿨습니다.

### 늦게 도착한 응답이 새 세션을 덮지 않습니다

`AuthViewModel.sessionVersion` 은 로그아웃·회원 전환·만료마다 올라갑니다. 응답을 반영하기
전에 요청 시작 시점의 버전과 비교해, 다르면 그 응답을 버립니다. 이것이 없으면 이전
세션의 늦은 401 이 **방금 만든 새 세션을 지웁니다.**

### 저장소를 무엇으로 나누는가

| 저장하는 값 | 어디에 | 왜 |
| --- | --- | --- |
| Access Token | `flutter_secure_storage` (iOS Keychain / Android Keystore) | 노출되면 계정이 넘어간다 |
| 이메일 (Challenge) | `shared_preferences` | 노출돼도 계정이 넘어가지 않는 편의값 |
| 마지막 장르 필터 | `shared_preferences` | 민감하지 않다 |
| **비밀번호** | **저장하지 않는다** | 저장할 이유가 없다 |

기준은 "노출됐을 때 무슨 일이 벌어지는가" 입니다. `shared_preferences` 는 값을 평문으로
저장하며, 패키지 공식 문서도 중요한 데이터 저장 용도로는 쓰지 말라고 안내합니다.

## 즐겨찾기 — 사용자별 데이터를 다루는 규칙 (9주차)

### 한 화면이 서버 두 곳을 씁니다

즐겨찾기 응답에는 `favoriteId`, `movieId`, `createdAt` 뿐이고 **제목과 포스터가 없습니다.**
그래서 내 즐겨찾기 화면은 MovieLog 에서 목록을 받고, 그 `movieId` 로 TMDB 를 한 번 더
조회해 둘을 합칩니다.

실패도 두 종류로 나눕니다.

| 무엇이 실패했나 | 화면 |
| --- | --- |
| 즐겨찾기 목록 조회(MovieLog) | 보여줄 게 없다 → 오류 화면 + 다시 시도 |
| 영화 한 건의 TMDB 정보 | **그 카드만** `영화 #550` placeholder + 정보 재조회 |

둘을 같은 실패로 묶으면, TMDB 에서 영화 하나가 사라졌다는 이유로 즐겨찾기 전체가 빈
화면이 됩니다.

보충 조회는 `mapBounded(values, 5, ...)` 로 **동시에 5개까지만** 보냅니다. 즐겨찾기가
50건이면 `Future.wait` 는 요청 50개를 한 번에 쏘아 429 를 부르고, 하나씩 보내면 50번을
기다립니다. 결과는 입력 순서대로 돌려주므로 목록 정렬이 뒤섞이지 않습니다.

### 세션을 계정까지 묶어서 봅니다 — SessionGuard

8주차의 `AuthViewModel.sessionVersion` 은 "인증 상태가 몇 번째인가" 만 압니다. 즐겨찾기는
**누구의 것인가**까지 맞아야 화면에 반영할 수 있습니다. 그래서 세션 번호와 계정(email)을
함께 들고 판정하는 `SessionGuard` 를 두었습니다.

```dart
bool isCurrent(int generation, String accountId) =>
    _generation == generation && _accountId == accountId;
```

`AuthSessionBridge` 가 `AuthViewModel` 의 변화를 Guard 에 전달합니다. **AuthViewModel 을
대체하지 않습니다.** 인증 상태의 기준은 그대로 8주차 ViewModel 이고, Bridge 는 연결만
합니다. 계정 식별자로는 서버가 확인해 준 `GET /v8/members/me` 의 email 을 씁니다.
memberId 를 JWT 에서 추측하지 않습니다.

Route 는 `ValueKey('$email:$generation')` 로 ViewModel 을 묶습니다. 계정이 바뀌거나 같은
계정으로 다시 로그인하면 **새 ViewModel** 이 만들어져, 이전 계정의 목록이 화면에 남지
않습니다.

### 서버 성공을 확인한 뒤에 북마크를 바꿉니다

누르자마자 아이콘을 바꾸는 방식(optimistic update)은 쓰지 않았습니다. 빨라 보이지만
요청이 실패했을 때 되돌리는 사이 사용자는 이미 "등록됐다" 고 믿습니다.

409(`FAVORITE409_1`)·404(`FAVORITE404_1`)는 **요청이 틀렸다는 뜻이 아니라 화면이 서버와
어긋났다는 신호**입니다. 그래서 같은 요청을 다시 보내지 않고 `GET /v8/favorites/{movieId}`
로 현재 여부를 물어 화면을 서버 쪽으로 맞춥니다. 이전 POST 가 timeout 으로 응답만 못 받고
서버에는 저장됐을 수 있기 때문입니다.

## 페이지네이션과 검색 (9주차)

### 최대 30개 수집 → 더 보기

5주차의 `fetchUpToLimit` 은 Discover 를 여러 번 불러 30개를 **미리** 모았습니다. 9주차에는
`PagedMoviesViewModel` 이 첫 page 만 받고, "더 보기" 를 누를 때마다 한 page 씩 붙입니다.

| 상태값 | 역할 |
| --- | --- |
| `phase` | idle / loading / ready / empty / error (`LoadPhase`) |
| `nextPage` | **다음에 요청할** page. 성공했을 때만 올린다 |
| `totalPages` | 서버 `total_pages` 와 TMDB 상한 500 중 작은 값 |
| `isLoadingMore` | 다음 page 요청 중. 이때 기존 목록은 지우지 않는다 |
| `loadMoreError` | 하단에만 보여줄 오류. 목록은 그대로 둔다 |

요청을 보내기 **전에** `nextPage` 를 올리면 실패한 번호가 그대로 넘어가 한 page 가 빠진 채
다음 page 가 붙습니다. 그래서 성공한 응답을 반영할 때만 `page + 1` 로 올리고, 실패하면
같은 page 를 다시 요청합니다.

TMDB 는 page 가 바뀌어도 같은 영화를 다시 내려줄 수 있어서, 붙이기 전에 이미 가진 id 를
Set 으로 걸러냅니다.

### 목록과 검색이 같은 클래스를 씁니다

영화 목록과 검색 화면은 `PagedMoviesViewModel` 을 **서로 다른 인스턴스로** 씁니다. 둘의
차이는 조건 하나뿐입니다. 검색어가 있으면 Search API, 없으면 Discover API 입니다. 한
인스턴스를 공유하면 검색 결과가 영화 탭에도 남습니다.

`MovieListViewModel` 은 9주차에 역할이 좁아졌습니다. 영화 page 조회는 위 ViewModel 이
맡고, 이쪽은 **장르**(목록·선택·기기 저장)와 화면 상태 변환만 맡습니다.

### 조건이 바뀌면 이전 응답을 버립니다

장르 변경·검색어 제출·새로고침은 모두 `loadInitial()` 로 들어와 목록·page·추가 로딩
상태·오류를 **전부** 초기화합니다. 하나라도 남기면 이전 조건의 하단 spinner 나 오류
문구가 새 목록에 붙어 있습니다. 그리고 요청마다 `generation` 을 올려, 늦게 도착한 이전
조건의 응답은 버립니다.

## 알려진 계약 한계 — 내 평점 전체 복원

v7 에는 **Token 기반 '내 평점 전체 GET' 이 없습니다.** 공개 유저별 평점 조회는
`/v7/members/{memberId}/ratings` 로 memberId 를 요구하는데, v7 로그인·내 정보 응답에는
memberId 가 없습니다. JWT payload 를 디코딩하거나 명세에 없는 field 를 추정하면 서버가
claim 이름을 바꾸는 순간 앱이 깨지므로, 그 길은 택하지 않았습니다.

그래서 "내가 등록한 평점" 화면의 출처가 둘로 갈립니다.

| 상황 | 출처 | 보이는 것 |
| --- | --- | --- |
| 이번 세션에 **회원가입까지** 한 회원 | 공개 조회 (`memberId` 를 안다) | 전체 목록 |
| 그 밖의 경우 (재시작 포함) | `SessionRatingStore` | 이번 세션에 등록한 평점만 |

가입 응답의 memberId 는 **이메일과 함께** 기억하고, 지금 로그인한 회원의 이메일과 같을
때만 씁니다(`LearningMemberSession.memberIdFor`). 다른 계정으로 로그인했을 때 남의
memberId 로 조회해 그 사람의 평점을 내 평점으로 보여주는 일을 막습니다.

후자일 때는 목록 위에 그 사실을 적습니다. **재시작 뒤 내 평점 전체 복원은 계약이
확인되기 전까지 완료 기능으로 표시하지 않습니다.** 수정·삭제는 두 경우 모두 v7 보호
API 로 하므로 동작이 같습니다.

디스크에 평점 목록을 캐시해 두는 선택지도 있었지만 택하지 않았습니다. 서버 상태와
어긋난 목록을 사용자가 자기 평점이라고 믿게 되는 쪽이 더 나쁩니다.

## 화면 정책

- **홈** — Popular 첫 페이지 결과의 **앞 5개**. `take(5)` 를 쓰므로 5개보다 적게 와도
  범위 오류가 나지 않습니다. 추천 카드 1개 + Grid 4개로 보여줍니다.
- **영화 목록** — Discover 를 page 1 부터 호출하며 **TMDB `id` 기준으로 중복을 제거**해
  최대 30개를 모읍니다. 한 페이지의 개수(TMDB 는 20개)를 하드코딩하지 않고,
  30개가 되거나 `page >= total_pages` 가 될 때까지 요청합니다.
- **장르** — Genre API 결과로 Chip 과 BottomSheet 를 채웁니다. 장르를 고르면
  이미 받아 둔 30개를 로컬에서 거르지 않고 `with_genres` 로 **page 1 부터 다시 조회**합니다.
  "전체" 는 `with_genres` 를 보내지 않습니다. 요청 중에는 장르를 바꿀 수 없습니다.
- **영화 상세·평점** — 경로에 **TMDB `id`** 가 들어가고, 이 값이 자체 백엔드의
  `movieId` 입니다. 배열 index 를 쓰면 정렬·필터가 바뀔 때 다른 영화를 가리키게 됩니다.
  목록에서 들어오면 영화 DTO 를 `extra` 로 받아 다시 요청하지 않고, URL 로 바로
  들어오면 `MovieDetailLoader` 가 경로의 id 로 TMDB 상세를 한 번 조회합니다.
- **쓰기 권한의 출처** — 평점 쓰기 경로에 들어가는 memberId 는 **회원가입 응답에서
  받은 값**이며 `LearningMemberSession` 이 앱 전역에 보관합니다. 6주차의 고정 상수 1 을
  새 회원의 id 처럼 쓰지 않습니다. 메모리에만 있으므로 앱을 다시 시작하면 사라지고,
  **memberId 를 안다는 것은 인증이 아닙니다.** 가입 전에는 평점 버튼을 잠급니다.
- **회원가입 제출** — 닉네임·이메일 중복 확인이 **모두 `available`** 이어야 가입하기
  버튼이 켜집니다. 확인 직후에도 다른 사용자가 같은 값을 등록할 수 있으므로
  **POST 의 409 가 최종 중복 결과**입니다. 실패는 목적지로 나눕니다 — 비밀번호 형식
  400 은 입력칸 `errorText`, 그 밖의 400·409 는 화면 Snackbar. 제출 중에는 버튼을
  잠그고 `PopScope` 로 화면 이탈까지 막습니다.
- **평점 입력** — 서버 score 가 1~5 정수라서 3주차의 반 점 입력을 받아 두고 `toInt()`
  로 깎지 않고, `allowHalfRating: false` 로 **입력 단계에서** 막습니다. 별점을 고르기
  전에는 코멘트를 썼더라도 확인 버튼이 켜지지 않습니다. 코멘트는 선택이며 최대 500자,
  비어 있으면 빈 문자열이 아니라 **key 를 생략**해 보냅니다.
- **수정은 comment 를 항상 보냅니다** — PATCH 는 `comment` 를 생략하면 기존 후기를
  null 로 덮습니다. 그래서 `UpdateRatingRequest` 는 유지든 삭제든 의도를 명시해
  score 와 comment 를 **함께** 보냅니다.
- **저장 성공과 재조회 실패는 다른 상태** — 쓰기가 끝나면 목록을 다시 읽습니다. 이때
  GET 만 실패하면 Dialog 는 저장 성공으로 닫고 화면에 "저장은 완료됐지만 목록을
  불러오지 못했습니다" 안내만 띄웁니다. 저장 실패로 되돌리면 사용자가 같은 요청을
  다시 보내 409 를 만나게 됩니다.
- **삭제는 확인 Dialog 를 거칩니다** — 취소하면 요청을 보내지 않습니다. 단일 삭제는
  요청이 끝날 때까지 Dialog 를 유지하고, 다중 삭제는 Dialog 를 먼저 닫고 화면 위
  `LoadingOverlay` 로 진행을 보여줍니다.
- **회원가입 중복 확인** — 닉네임·이메일 입력창 **바깥 오른쪽**에 `MovieLogButton` 을
  8px 간격으로 두고, 결과를 입력창의 `errorText` 에 연결합니다. 두 필드는 상태를
  합치지 않고 각각(`nicknameCheckStatus` / `emailCheckStatus`) 관리합니다.
  입력이 바뀌면 이전 결과를 `idle` 로 무효화하고, 기다리던 응답은 버립니다.
  통신 실패(`DioException`)와 정상 중복 응답(`available: false`)은 다른 문구입니다.
- **내가 등록한 평점** — 마이페이지에서 `context.push('/my/ratings')` 로 열리는
  자식 화면입니다. 조회 대상은 가입 결과를 담아 둔 `LearningMemberSession.memberId`
  이며, 그 값이 없으면 "학습용 회원가입이 필요합니다." 를 보여줍니다.
  빈 배열은 Empty, `DioException` 만 Error 로 구분합니다. 내가 쓴 평점만 보이는
  화면이므로 카드마다 수정·삭제 버튼을 두고, 서버도 남의 평점은 403 으로 막습니다.
- **두 서버를 한 화면에서** — 평점의 주인은 자체 백엔드이므로 TMDB 영화 조회가
  실패해도 평점 목록을 지우지 않고 제목·포스터만 placeholder 로 보여줍니다.
  같은 `movieId` 는 한 번만 조회해 캐시하고, 404(없는 영화)는 null 로 캐시하지만
  일시적인 네트워크 실패는 캐시하지 않아 다음 로딩에서 다시 시도합니다.

- **영화 상세 즐겨찾기 (9주차)** — 제목 오른쪽의 북마크. 화면이 열릴 때 서버에 여부를
  한 번 묻고(`initState` 의 postFrameCallback), 요청 중에는 **북마크 자리에만**
  인디케이터를 둡니다. 화면 전체를 덮으면 평점 남기기까지 막힙니다. 여부를 모르는
  상태(첫 조회 실패)에서는 버튼을 누를 수 없고 "여부 다시 확인" 만 보여줍니다.
- **내 즐겨찾기 (9주차)** — 마이페이지 "내가 등록한 평점" 아래 행. 상세로 갔다가
  **돌아올 때마다 다시 조회**합니다. 거기서 해제했을 수 있는데, 무엇을 했는지 이 화면이
  추측하지 않기 위해 서버에 다시 묻습니다. 당겨서 새로고침도 같은 경로입니다.
- **영화 목록 더 보기 (9주차)** — Grid 와 footer 가 **한 스크롤** 안에 있습니다. 화면
  아래에 고정하면 카드가 그 뒤로 숨습니다. footer 는 더 보기 / 다시 시도 / "더 이상
  불러올 영화가 없어요." 세 가지가 같은 자리를 씁니다.
- **영화 검색 (9주차)** — 아직 검색하지 않은 상태(idle)와 결과가 없는 상태(empty)를
  구분합니다. 빈 검색어는 서버로 보내지 않습니다. TMDB 는 `query` 가 비면 422 를
  돌려주는데, 그 422 를 "검색 실패" 로 보여주면 사용자는 서버 탓이라고 오해합니다.
- **내 즐겨찾기·검색 화면의 경계 (9주차)** — 둘 다 `rootNavigatorKey` 위에 push 해
  하단 NavigationBar 를 덮습니다. AppBar 는 가운데 제목 + 왼쪽 뒤로가기입니다.

## 공용 버튼의 상태와 너비

`MovieLogButton` 하나가 기본 · 통신 중 · 비활성 세 상태를 모두 표현합니다.
화면은 "지금 통신 중인지, 지금 누를 수 있는지" 만 전달하고, 버튼은 **상태를 표시만
하고 스스로 바꾸지 않습니다.** 통신 중에는 `label` 대신 인디케이터만 그립니다.

`width` 에 넘기는 값에 따라 가로 공간을 정하는 방식이 달라집니다.

```
null            → 내용 기반 크기 (좁은 자리: 입력창 옆 중복 확인 버튼)
double.infinity → 부모가 허용하는 최대 너비 (넓은 자리: Form 아래 가입하기 버튼)
고정 값          → 항상 같은 크기 (평점 화면의 '다시 시도' 버튼, 160)
```

> `double.infinity` 는 가로 제약이 없는 `Row` 안에서는 쓸 수 없습니다.
> 또 이 프로젝트 Theme 의 `ElevatedButton` 은 `minimumSize` 가 `(infinity, 56)` 이므로,
> `MovieLogButton` 은 `minimumSize: Size.zero` 로 덮어써서 `width: null` 이 실제로
> 내용 기반 크기가 되게 합니다. 크기는 바깥 `SizedBox` 가 정합니다.

입력창 옆에 둘 때는 `MovieLogTextFormField.inputHeight` 를 높이로 넘겨 입력창과
같은 높이를 씁니다. 오류 문구가 붙어 입력창이 길어져도 버튼은 첫 줄 높이에 머뭅니다.

## 릴리스 빌드 (10주차)

기능을 더하지 않고, "내 컴퓨터에서 실행되던 앱" 을 **다른 기기에 설치되는 파일**로
바꿉니다. 새로 생긴 것은 앱 정보 화면 하나뿐이고, 나머지는 설정입니다.

### 앱 식별 정보

| 항목 | 값 | 위치 |
| --- | --- | --- |
| 앱 표시명 | `MovieLog` | `AndroidManifest.xml` / `ios/Runner/Info.plist` |
| Android `namespace` | `com.makeus.movielog` | `android/app/build.gradle.kts` |
| Android `applicationId` | `com.makeus.movielog.app` | `android/app/build.gradle.kts` |
| iOS Bundle ID | `com.makeus.movielog.app` | `ios/Runner.xcodeproj/project.pbxproj` |
| 버전 이름 / 빌드 번호 | `1.0.0` / `1` | `pubspec.yaml` 의 `version: 1.0.0+1` |

`namespace` 를 바꿀 때는 `MainActivity.kt` 의 `package` 선언과 폴더 경로까지 **세 곳을
같이** 옮겨야 합니다. 한 곳만 바꾸면 빌드는 되고 실행할 때 `ClassNotFoundException` 이
납니다. 남은 곳이 없는지는 아래로 확인합니다. (아무것도 출력되지 않아야 합니다)

```bash
grep -rn "com.example" android ios | grep -v "/build/"
```

Dart 의 `package:movielog/...` 는 `pubspec.yaml` 의 `name` 이라 이것과 별개입니다.
`applicationId` 와 Bundle ID 만 바꿀 때는 import 를 건드릴 필요가 없습니다.

### 앱 아이콘과 네이티브 Splash

`assets/icon/app_icon.png` 한 장에서 Android·iOS 아이콘을 모두 생성합니다.
원본은 생성에만 쓰므로 `flutter: assets:` 에 등록하지 않습니다. 등록하면 쓰지도 않는
1024px PNG 두 장이 APK 에 그대로 실립니다.

```bash
dart run flutter_launcher_icons        # mipmap-*/ic_launcher, AppIcon.appiconset
dart run flutter_native_splash:create  # launch_background.xml, styles.xml, LaunchScreen.storyboard
```

두 패키지 모두 **파일을 만들 때만** 쓰는 도구라 `dev_dependencies` 에 있습니다.
생성된 파일은 직접 고치지 않습니다. 다시 생성하면 덮어쓰입니다.

어댑티브 아이콘(`adaptive_icon_foreground`)의 전경은 로고가 캔버스 가운데 60% 안에
들어오도록 여백을 둔 투명 PNG 입니다. 런처가 원형으로 잘라도 로고가 잘리지 않습니다.

네이티브 Splash 는 **8주차의 `StartScreen` 과 다른 화면**입니다. 순서는 이렇습니다.

```
OS 네이티브 Splash → Flutter 엔진 시작 → main() → StartScreen(세션 확인) → /home 또는 /login
```

- Android 11 이하와 iOS 는 `flutter_native_splash` 의 `color` · `image` 가 적용됩니다.
- Android 12 이상은 **시스템이** 시작 화면을 그립니다. `android_12:` 섹션의 배경색만
  쓰고 `image` 를 비워 두었으므로, 가운데에는 런처 아이콘이 그대로 표시됩니다.
- Android Studio 의 실행 버튼으로는 시작 화면이 보이지 않을 수 있습니다. 기기 홈 화면의
  앱 아이콘을 눌러 확인합니다.

### 앱 정보 화면 (TMDB 출처 표기)

TMDB FAQ 는 API 를 쓰는 앱이 About/Credits 성격의 자리에 TMDB 사용 사실을 밝히도록
안내합니다. 마이페이지 AppBar 의 `ⓘ` → `/my/about` 입니다.

```
lib/data/services/app_info_service.dart   설치된 패키지에서 버전 읽기
lib/view_models/about_view_model.dart     버전 문구 상태 (SafeNotify)
lib/screens/about/about_screen.dart       앱 정보 화면
assets/logos/tmdb_logo.svg                TMDB 공식 로고 (blue_short)
```

화면에 `1.0.0` 을 직접 적지 않고 `package_info_plus` 로 **빌드에 새겨진 값**을 읽습니다.
`pubspec.yaml` 의 `version` 을 올린 뒤 화면 문구 고치는 것을 깜빡해도 어긋나지 않습니다.
대신 Hot Reload 로는 바뀌지 않고 다시 빌드해야 반영됩니다.

출처 문구는 TMDB 가 정한 문장을 그대로 씁니다. 번역하거나 고쳐 쓰지 않습니다.

> This product uses the TMDB API but is not endorsed or certified by TMDB.

로고는 TMDB 가 배포하는 공식 SVG 를 색·비율·방향을 바꾸지 않고 씁니다. 다만 원본은
`<style>` 의 CSS class 로 gradient 를 걸고 있어 `flutter_svg` 가 제대로 그리지 못하므로,
같은 gradient 를 같은 path 의 `fill` 속성으로 옮겨 적었습니다. 보이는 결과는 같습니다.
TMDB 로고가 MovieLog 로고(84)보다 커 보이지 않도록 폭을 120 으로 제한합니다.

### Android 릴리스 서명

서명은 "이 앱을 만든 사람이 나" 라는 도장입니다. 같은 앱의 다음 버전은 **같은 키**로
서명해야 업데이트로 설치되므로, 키를 잃어버리면 되돌릴 방법이 없습니다.

```bash
# 1) upload keystore 를 저장소 밖에 만듭니다. 비밀번호는 프롬프트에 직접 입력합니다.
keytool -genkey -v -keystore "$HOME/movielog-upload.jks" \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload

# 2) android/key.properties 를 만듭니다. (이 파일은 .gitignore 에 있습니다)
cat > android/key.properties <<'EOF'
storePassword=<keystore 비밀번호>
keyPassword=<key 비밀번호>
keyAlias=upload
storeFile=/Users/<사용자이름>/movielog-upload.jks
EOF

# 3) Git 에서 제외되는지 확인합니다.
git check-ignore -v android/key.properties
```

`android/app/build.gradle.kts` 는 `key.properties` 가 **있을 때만** release 서명 설정을
만듭니다. 없으면 debug 키로 서명해 `flutter run --release` 는 되게 두되, 제출용 APK 는
반드시 `key.properties` 를 만든 뒤에 빌드합니다. 어느 키로 서명됐는지는 인증서 이름이
아니라 **SHA-256 지문**으로 확인합니다.

```bash
# APK 쪽 지문
apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
# keystore 쪽 지문 — 위 값과 같아야 합니다
keytool -list -v -keystore "$HOME/movielog-upload.jks" -alias upload
```

`apksigner` 는 Android SDK 의 `build-tools/<버전>/`, `adb` 는 `platform-tools/` 에
있습니다. 찾지 못하면 전체 경로로 실행합니다.

### 빌드와 설치

```bash
flutter clean && flutter pub get
flutter analyze
flutter test

flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release    # build/app/outputs/bundle/release/app-release.aab (Play 업로드용)

flutter devices
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

기기에 다른 키로 서명된 같은 앱이 있으면 설치가 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`
로 실패합니다. `adb uninstall com.makeus.movielog.app` 로 지우고 다시 설치합니다.

### release 에서만 깨지는 것들

debug 에서 되던 것이 release 에서 실패하는 대표 원인입니다.

- **`INTERNET` 권한** — Flutter 기본 프로젝트는 debug/profile 용 Manifest 에만 이 권한을
  넣어 둡니다. `android/app/src/main/AndroidManifest.xml` 에 직접 적지 않으면 release
  에서만 `Failed host lookup` 으로 모든 API 요청이 실패합니다.
- **`.env` asset 등록** — `pubspec.yaml` 의 `assets:` 에 `.env` 가 없으면 Token 이 빈 값이
  되어 TMDB 요청이 401 로 떨어집니다. APK 안에 실제로 들어갔는지는 이렇게 확인합니다.

  ```bash
  unzip -p build/app/outputs/flutter-apk/app-release.apk assets/flutter_assets/.env
  ```

  **이 명령이 그대로 통한다는 것이 핵심입니다.** `.env` 는 Token 이 저장소에 올라가는
  것을 막을 뿐, 앱을 받은 사람에게 숨겨 주지 않습니다. TMDB Read Access Token 은 읽기
  전용이라 학습용으로 앱에 포함했지만, 쓰기 권한·결제 키는 이렇게 다루면 안 됩니다.
- **파일명 대소문자** — macOS 에서는 넘어가도 Android 기기에서는 다른 파일입니다.
- **`kDebugMode` · `assert`** — release 에서는 실행되지 않습니다.

### 릴리스 Smoke Test

release 빌드가 만들어진 것과 앱이 동작하는 것은 다른 이야기입니다. 설치한 release 앱
에서 아래를 순서대로 확인하고 `성공 / 실패 / 미검증` 으로 적습니다. 확인하지 않은 것을
성공으로 적지 않습니다.

```
1. 앱 시작 (네이티브 Splash → StartScreen 구분)
2. 로그인
3. 홈의 인기 영화
4. 영화 목록 / 검색 / 페이지네이션
5. 영화 상세
6. 즐겨찾기 등록·해제
7. 마이페이지 → 내 즐겨찾기 / 내가 등록한 평점
8. 앱 정보(ⓘ) 의 TMDB 출처
9. 로그아웃
10. 로그아웃 뒤 보호 화면 접근 차단
```

### iOS (Challenge, 계정 없이 가능한 범위)

```bash
flutter build ios --release --no-codesign   # 컴파일만 확인. 기기 설치는 되지 않습니다.
open -a Simulator && flutter run -d <simulator_id>   # 시뮬레이터는 release 를 지원하지 않습니다(debug)
```

Archive·IPA 내보내기와 TestFlight 업로드는 유료 Apple Developer Program 이 필요하므로
범위 밖입니다. `미검증` 으로 기록합니다.

## 검증 (2026-11-30)

```
flutter analyze              → No issues found!
flutter test                 → All tests passed! (281개, live 2건 skip)
flutter build apk --release  → build/app/outputs/flutter-apk/app-release.apk (57.6MB)
flutter test test/movie_log_live_test.dart --tags live --run-skipped
                             → All tests passed! (30개, 실제 MovieLog v8 가입·인증·평점·즐겨찾기)
```

10주차에 새로 추가한 테스트 파일은 하나입니다.

| 파일 | 고정하는 규칙 |
| --- | --- |
| `about_screen_test.dart` | 버전은 화면 상수가 아니라 읽어 온 값이다 / 버전을 못 읽어도 TMDB 출처 표기는 남는다 / dispose 뒤 응답은 알림을 보내지 않는다 |

9주차에 새로 추가한 테스트 파일은 셋입니다.

| 파일 | 고정하는 규칙 |
| --- | --- |
| `session_guard_test.dart` | 같은 계정으로 다시 로그인해도 새 세션이다 / 세션 번호가 같아도 계정이 다르면 남의 응답이다 / 닉네임 변경으로는 세션을 다시 시작하지 않는다 |
| `favorites_test.dart` | 여부를 모르면 토글하지 않는다 / 서버 성공 뒤에 아이콘이 바뀐다 / 409·404 면 POST·DELETE 를 반복하지 않고 서버 여부로 맞춘다 / 영화 한 건의 실패가 목록 전체를 비우지 않는다 / `mapBounded` 가 순서와 동시 실행 수를 지킨다 |
| `search_favorites_screen_test.dart` | 빈 검색어를 서버로 보내지 않는다 / 검색어를 바꾸면 이전 결과를 비운다 / debounce 가 마지막 검색어만 보낸다 / 상세에서 해제하고 돌아오면 목록이 갱신된다 |

8주차에 추가한 테스트 파일은 넷입니다.

| 파일 | 고정하는 규칙 |
| --- | --- |
| `auth_view_model_test.dart` | Token 유무로 signedIn 을 확정하지 않는다 / 네트워크 실패로 Token 을 지우지 않는다 / `AUTH401_1` 과 보호 401 을 나눈다 / 늦은 응답이 새 세션을 덮지 않는다 |
| `auth_interceptor_test.dart` | Bearer 는 MovieLog 보호 경로에만 간다 (TMDB·이미지 CDN·공개 API 는 제외) |
| `edit_profile_test.dart` | 입력칸 오류 / Snackbar 오류 / 세션 만료를 서로 다른 곳에 보여준다 |
| `login_screen_test.dart` | 통신 중 입력·버튼 잠금 / 만료 Snackbar 가 한 번만 / 저장하는 것은 이메일뿐 |

### 실제 TMDB 호출 결과

`test/tmdb_live_test.dart` 가 실제 서버를 불러 확인한 내용입니다.

```
[TMDB 요청 Header] {Authorization: Bearer ***, accept: application/json}   ← Token 마스킹

[TMDB 응답] 200 .../movie/popular?language=ko-KR&page=1
[Popular] total_pages=1001 results=20 → 인기 5개
  id=969681  스파이더맨: 브랜드 뉴 데이  (poster=true) genreIds=[878, 28, 12]
  id=1058424 호프                      (poster=true) genreIds=[878, 9648, 28]
  id=1101412 폴2: 데드포인트            (poster=true) genreIds=[53]

[TMDB 응답] 200 .../genre/movie/list?language=ko
[Genre] 19개   12 모험 / 16 애니메이션 / 35 코미디 / 80 범죄 / 99 다큐멘터리 ...

[TMDB 응답] 200 .../discover/movie?...&page=1
[TMDB 응답] 200 .../discover/movie?...&page=2
[Discover 전체] 30개 (고유 id 30개)        ← 하드코딩 없이 2페이지를 모아 30개

[TMDB 응답] 200 .../discover/movie?...&page=1&with_genres=878
[TMDB 응답] 200 .../discover/movie?...&page=2&with_genres=878
[Discover with_genres=878] 30개, 전체 목록과 겹치는 영화 8개
  ← 로컬 where 필터가 아니라 Query 에 with_genres 가 실려 나간 재조회
  ← 결과 30개 전부 genreIds 에 878 을 포함

"전체" 선택 → with_genres 가 Query 에서 빠진 요청으로 다시 조회
```

#### 요청 실패 재현 (Challenge)

`.env` 의 Token 을 일부러 잘못된 값으로 바꾸고 호출한 로그입니다.

```
[TMDB 요청 Header] {Authorization: Bearer ***, accept: application/json}   ← 오류 경로에서도 마스킹
[TMDB 오류] https://api.themoviedb.org/3/movie/popular?language=ko-KR&page=1
[TMDB 오류 status] 401
[TMDB 오류 내용] ... the response has a status code of 401 ...
```

이때 화면에는 "TMDB 인증에 실패했어요. Token 설정을 확인해 주세요." 가 표시됩니다.
`kDebugMode` 가 false 인 release 빌드에서는 Interceptor 를 달지 않으므로 이 로그가 출력되지 않습니다.

### 실제 MovieLog 백엔드 v7 호출 결과 (8주차)

`test/movie_log_live_test.dart` 의 8주차 구간입니다. 실행마다 새 학습용 계정을 만들고,
만든 평점은 같은 실행 안에서 지웁니다. **Token 과 비밀번호는 로그에 남지 않습니다.**

```
[MovieLog 요청] POST .../v7/auth/login
[MovieLog 응답] 200
[MovieLog 응답 Body] {isSuccess: true, code: COMMON200, message: 로그인에 성공했습니다.,
                      result: {nickname: mlog653262, accessToken: ***}}
                                       ↑ 응답 body 의 accessToken 도 마스킹한다.
                                         Header 만 가리면 로그인 응답에서 원문이 새 나간다.

[MovieLog 요청] GET .../v7/members/me          ← 공개 Client (Interceptor 없음)
[MovieLog 오류 status] 401
[MovieLog 오류 Body] {isSuccess: false, code: AUTH401_2, message: 로그인이 필요한 요청입니다.}

[MovieLog(auth) 요청] GET .../v7/members/me    ← 보호 Client
[MovieLog(auth) 요청 Header] {accept: application/json, Authorization: Bearer ***}
[MovieLog(auth) 응답] 200
[MovieLog(auth) 응답 Body] {... result: {email: ..., nickname: mlog653262,
                            createdAt: 2026-11-16T05:40:41.000Z}}
                                       → memberId 가 없다. 그래서 내 평점 전체 복원이
                                         계약상 불가능하다. (위 "알려진 계약 한계")

[MovieLog 요청] POST .../v7/auth/login         ← 틀린 비밀번호
[MovieLog 오류 Body] {isSuccess: false, code: AUTH401_1, ...}
                                       → 입력 오류. 세션 정리 대상이 아니다.

[MovieLog(auth) 요청] POST .../v7/ratings      ← body 에 memberId 가 없다
[MovieLog(auth) 응답] 201
[MovieLog(auth) 응답 Body] {... result: {ratingId: 15, movieId: 550, score: 5,
                            comment: 라이브 테스트 등록, ...}}
                                       → v6 과 달리 Rating 객체가 온다. 재조회 불필요.

[MovieLog(auth) 요청] DELETE .../v7/ratings/15
[MovieLog(auth) 응답] 200                      ← 204 가 아니다
[MovieLog(auth) 응답 Body] {isSuccess: true, code: COMMON200,
                            message: 평점을 삭제했습니다., result: null}

[MovieLog 요청] GET .../v7/members/10/ratings  ← 공개 조회. Token 이 붙지 않는다
[MovieLog 응답] 200
[MovieLog 응답 Body] []
```

PATCH 가 전체 교체라는 것도 실제 서버로 확인했습니다. `comment` 를 생략해 보내면
응답의 `comment` 가 `null` 로 돌아옵니다. 그래서 수정 Dialog 는 열 때 기존 score·comment
두 값을 모두 채워 두고 항상 함께 보냅니다.

### 실제 MovieLog 백엔드 v8 즐겨찾기 호출 결과 (9주차)

`test/movie_log_live_test.dart` 의 9주차 구간입니다. 실행마다 새 학습용 계정을 만들고,
등록한 즐겨찾기는 같은 실행 안에서 해제합니다. (2026-11-23 실행, 영화는 TMDB 603)

```
[MovieLog(auth) 요청] GET .../v8/favorites
[응답] {isSuccess: true, code: COMMON200, message: 내 즐겨찾기 목록을 조회했습니다.,
        result: []}                       ← 빈 배열은 실패가 아니다

[MovieLog(auth) 요청] GET .../v8/favorites/603
[응답] {... result: {isFavorite: false}}  ← movieId 가 없다. 요청값을 DTO 에 담아 둔다

[MovieLog(auth) 요청] POST .../v8/favorites   body: {movieId: 603}
[응답] 201 {... result: {favoriteId: 28, movieId: 603,
                         createdAt: 2026-11-23T04:41:03.920Z}}

[MovieLog(auth) 요청] POST .../v8/favorites   ← 같은 영화를 한 번 더
[오류] 409 {isSuccess: false, code: FAVORITE409_1,
            message: 이미 이 영화를 즐겨찾기하셨습니다.}

[MovieLog 요청] GET .../v8/favorites          ← 공개 Client (Interceptor 없음)
[오류] 401 {isSuccess: false, code: AUTH401_2, message: 로그인이 필요한 요청입니다.}

[MovieLog(auth) 요청] DELETE .../v8/favorites/603
[응답] 200 {... message: 즐겨찾기를 해제했습니다., result: null}   ← 204 가 아니다

[MovieLog(auth) 요청] DELETE .../v8/favorites/603   ← 없는 것을 또 지우면
[오류] 404 {isSuccess: false, code: FAVORITE404_1,
            message: 즐겨찾기한 영화를 찾을 수 없습니다.}
```

해제가 **200 + result null** 이라 응답 body 를 DTO 로 파싱하지 않습니다. 파싱하면 성공한
해제가 "result 가 없다" 는 이유로 실패가 됩니다. (평점 삭제의 204 와 다릅니다)

### 실제 MovieLog 백엔드(v6) 호출 결과

`test/movie_log_live_test.dart` 가 실제 서버를 불러 확인한 내용입니다.
이 테스트는 실행할 때마다 **새 학습용 계정**을 만들고(이메일·닉네임에 타임스탬프를
붙입니다), 만든 평점은 같은 실행 안에서 지웁니다. 비밀번호는 로그에 남기지 않습니다.

```
[MovieLog 요청] POST .../v6/members
[MovieLog 응답] 201
[MovieLog 응답 Body] {isSuccess: true, code: COMMON201, message: 회원가입에 성공했습니다.,
                      result: {memberId: 26, email: movielog...@example.com, nickname: mlog313771}}
                                                → 이 memberId 로 이후 평점 경로를 만든다

[MovieLog 요청] POST .../v6/members            ← 같은 값으로 한 번 더
[MovieLog 오류 status] 409
[MovieLog 오류 Body] {isSuccess: false, code: COMMON409, message: 이미 사용 중인 이메일입니다.}
                                                → 최종 중복 결과. 화면은 Snackbar

[MovieLog 요청] POST .../v6/members            ← password: 소문자만
[MovieLog 오류 status] 400
[MovieLog 오류 Body] {isSuccess: false, code: COMMON400,
                      message: 비밀번호는 대문자/소문자/숫자/특수문자를 포함한 8자 이상이어야 합니다.}
                                                → 문구에 "비밀번호" 가 있으므로 입력칸 errorText

[MovieLog 응답] 200 .../v6/members/nickname/mlog313771
[MovieLog 응답 Body] {available: false}         ← 방금 내가 만든 닉네임. Wrapper 없이 온다

[MovieLog 응답] 200 .../v6/members/26/ratings
[MovieLog 응답 Body] []                         ← 새 회원. 빈 배열은 실패가 아니다

[MovieLog 요청] POST .../v6/members/26/ratings  {movieId: 550, score: 5, comment: ...}
[MovieLog 응답] 201
[MovieLog 응답 Body] {isSuccess: true, code: COMMON201, message: 평점 등록에 성공했습니다., result: 38}
[MovieLog 응답] 200 .../v6/members/26/ratings
[MovieLog 응답 Body] [{ratingId: 38, movieId: 550, score: 5, comment: 라이브 테스트 등록, ...}]
                                                → 등록 성공은 GET 으로 다시 확인한다

[MovieLog 요청] POST .../v6/members/26/ratings  ← 같은 영화에 한 번 더
[MovieLog 오류 status] 409
[MovieLog 오류 Body] {code: COMMON409, message: 이미 이 영화에 평점을 남기셨습니다.}
                                                → 재조회 없이 같은 화면에서 안내만

[MovieLog 요청] PATCH .../v6/members/26/ratings/38  {score: 4, comment: 라이브 테스트 수정}
[MovieLog 응답] 200 {isSuccess: true, code: COMMON200, message: 평점 수정에 성공했습니다.,
                     result: null}              ← result 가 없으므로 본문을 파싱하지 않는다
[MovieLog 응답 Body] [{ratingId: 38, score: 4, comment: 라이브 테스트 수정, ...}]
                                                → comment 를 함께 보냈으므로 후기가 유지된다

[MovieLog 요청] PATCH .../v6/members/26/ratings/99999999
[MovieLog 오류] 404 {code: COMMON404, message: 존재하지 않는 평점입니다.}
                                                → 403·404 는 목록을 다시 읽어 서버와 맞춘다

[TMDB 응답] 200 .../movie/550?language=ko-KR    ← 평점의 movieId 로 제목·포스터를 가져와
                                                   "파이트 클럽" 과 한 쌍으로 묶는다

[MovieLog 요청] DELETE .../v6/members/26/ratings/38
[MovieLog 응답] 204
[MovieLog 응답 Body]                            ← 본문이 없다. Map 으로 파싱하지 않는다
[MovieLog 응답] 200 .../v6/members/26/ratings
[MovieLog 응답 Body] []                         → 마지막 항목을 지우면 Empty 화면
```

조회 쪽 실패 문구도 같은 테스트에서 확인했습니다.

```
[MovieLog 오류] .../v6/members/99999999/ratings
[MovieLog 오류 Body] {code: COMMON404, message: 존재하지 않는 유저입니다.}
                                                → 화면 문구 "존재하지 않는 회원입니다."

[MovieLog 오류] .../v6/members/abc/ratings
[MovieLog 오류 Body] {code: COMMON400, message: Validation failed (numeric string is expected)}
                                                → 화면 문구 "memberId 형식을 다시 확인해 주세요."
```

> 실서버에서 만들 수 없는 경로(403 남의 평점, 저장 성공 + GET 실패, 다중 삭제 일부
> 실패)는 `test/fakes/` 의 Fake Service 로 검증했습니다.

| 테스트 파일 | 확인하는 것 |
| --- | --- |
| `test/tmdb_dto_test.dart` | snake_case↔camelCase 연결, null·누락 값, 정수→double 변환, release_date 없을 때 |
| `test/movie_home_view_model_test.dart` | 인기 5개 추출, 5개보다 적을 때, empty/error, 중복 요청 방지 |
| `test/movie_list_view_model_test.dart` | 30개 수집(2페이지), id 기준 중복 제거, 30개 미만도 정상, `with_genres` page 1 재조회, "전체"는 미전송, 요청 중 장르 변경 차단, 장르 저장·복원, 401 구분, 실패 시 목록 유지 |
| `test/async_movie_list_test.dart` | Loading/Empty/Error/Success 화면, 재시도, Chip 재조회, 재시도 Dialog |
| `test/router_test.dart` | 화면 전환, 홈 인기 5개, 상세 경로에 TMDB id 전달 |
| `test/interaction_test.dart` | 평점 Dialog(코멘트·정수 별점·확인 활성화·취소·실패 유지·중복 탭), 즐겨찾기 Snackbar, BottomSheet |
| `test/movie_log_dto_test.dart` | `available` 파싱, 평점 DTO 의 모든 key, `comment: null`, 소수로 온 score, `CommonResponse<T>`, 요청 body 세 개 |
| `test/sign_up_view_model_test.dart` | 중복 확인 5가지 상태, 통신 실패와 중복 구분, 입력 변경 시 무효화, 중복 값 재입력 시 재요청 없음, 공백 차이, 늦은 응답 무시, 두 필드 독립, dispose |
| `test/sign_up_check_test.dart` | 확인 전/통신 중/사용 가능/중복 화면, `errorText` 연결, 입력 변경 무효화, `MovieLogButton` 너비·높이 |
| `test/my_ratings_view_model_test.dart` | 전달받은 memberId 조회, Loading/Empty/Error/Success, 400·404·네트워크 문구 구분, movieId 캐시, TMDB 실패 시 목록 유지 |
| `test/my_ratings_screen_test.dart` | 마이페이지 → 자식 화면 진입·복귀, NavigationBar 없음, 네 상태 화면, 재시도, placeholder |
| `test/sign_up_submit_test.dart` | 가입 성공 → 세션 저장·이동, 400(비밀번호)/400(기타)/409/result 누락 구분, 중복 제출 차단, 제출 중 이탈 방지 |
| `test/movie_detail_view_model_test.dart` | 등록 body 의 movieId·score·comment, 가입 전 차단, 400·404·409 문구, 중복 요청 차단, dispose 뒤 응답 무시 |
| `test/my_ratings_write_test.dart` | 수정·삭제 뒤 재조회, comment 생략 시 null 덮어쓰기, 저장 성공 + GET 실패 분리, 삭제 확인·취소, Empty, 다중 삭제 일부 실패 |
| `test/tmdb_live_test.dart` | **실제 TMDB 호출.** Token 로드, Popular/Genre/Discover 200, 30개 수집, `with_genres` 재조회 |
| `test/movie_log_live_test.dart` | **실제 MovieLog v6 호출.** 회원가입 201·409·400, 중복 확인, 평점 등록→조회→수정→조회→삭제→조회, 404·400 문구 |

`*_live_test.dart` 를 뺀 나머지는 `test/fakes/` 의 Fake Service 로 두 서버를 대신합니다.
`FakeRatingApiService` 는 등록·수정·삭제를 자기 목록에 반영하므로 "저장 → 재조회" 흐름을
화면 테스트로 그대로 확인할 수 있습니다.
UI Layer 는 Data Layer 가 돌려주는 DTO 타입만 알면 되므로, Token 이 없거나
서버가 점검 중이어도 이 테스트들은 그대로 돌아갑니다.

실제 서버를 부르는 `tmdb_live_test.dart` 와 `movie_log_live_test.dart` 는
`dart_test.yaml` 의 tag 설정으로 기본 실행에서 건너뜁니다. 확인할 때만 다음으로 실행합니다.

```bash
flutter test --tags live --run-skipped
```

## Challenge Mission 구현 상태

- **Pull to Refresh** — `RefreshIndicator`. 현재 선택된 장르를 유지한 채 page 1 부터 다시 호출하고,
  새로고침 중에는 기존 목록을 화면에서 지우지 않습니다. Loading 중에는 제스처가 동작하지 않습니다.
- **장르 다중 선택** — BottomSheet 에서 여러 장르를 고르면 선택된 id 를 OR(`|`)로 연결해
  `with_genres` 에 넘깁니다. 선택이 없는 상태로 확인하면 `with_genres` 없이 전체를 불러옵니다.
- **요청 실패 재시도 Dialog** — 최근에 성공한 목록이 있으면 비우지 않고
  `MovieListRetryDialog` 로 재시도/취소를 묻습니다. 재시도는 마지막 장르 조건으로 page 1 부터 다시 실행합니다.
- **중복 값은 바꾸기 전까지 다시 묻지 않기 (6주차)** — "마지막으로 확인한 값" 과
  **"마지막으로 중복이었던 값"** 을 따로 기억합니다. 중복 응답을 받으면 즉시 버튼이
  비활성화되고, 값을 다른 문자열로 고치는 동안에는 Form 이 원래 상태로 돌아옵니다.
  고친 값이 방금 지운 값과 정확히 같으면 **서버에 다시 묻지 않고** 바로 에러 상태로
  돌아갑니다. 비교는 `trim()` 한 값으로 하므로 앞뒤 공백 차이에 속지 않습니다.
- **제출 중 화면 이탈 방지 (7주차)** — 회원가입 화면 최상위를 `PopScope` 로 감싸고
  `canPop` 을 `submitStatus` 에 연결합니다. 성공이든 실패든 제출이 끝나야 다시 뒤로
  갈 수 있습니다. Dialog 는 `PopScope` 만으로는 바깥 탭을 막지 못하므로
  `showDialog(barrierDismissible: false)` 를 함께 씁니다.
- **평점 다중 선택 삭제 (7주차)** — 상단 "편집" 을 누르면 다중 선택 모드가 켜지고,
  카드의 수정·삭제 버튼 자리에 CheckBox 가 들어옵니다. 하나 이상 골라야 하단
  "선택한 N개 삭제" 가 활성화됩니다. 확인 Dialog 는 **요청 전에 닫히고**, 그 뒤부터는
  화면 위 `LoadingOverlay`(어두운 ModalBarrier + 흰 인디케이터)가 진행을 보여주며
  이탈을 막습니다. 단일 삭제는 반대로 요청이 끝날 때까지 Dialog 를 유지합니다.
  일부만 실패하면 **성공한 것만 목록에서 사라지고 실패한 id 는 선택 상태로 남아**
  바로 다시 시도할 수 있으며, 몇 건이 실패했는지 Snackbar 로 알립니다.
  8주차에는 여기에 401 분기를 더했습니다. 만료를 만나면 **남은 요청을 더 보내지 않고**
  (전부 401 이 될 것이므로) 세션을 정리합니다.
- **이메일 저장 (8주차)** — 로그인 화면의 체크박스. `shared_preferences` 에 **이메일만**
  저장합니다. 비밀번호와 Token 은 저장하지 않습니다. 체크를 풀고 로그인하면 저장된
  이메일을 지웁니다. 저장된 값이 있으면 다음에 화면이 열릴 때 채워지고 체크도 켜집니다.
- **마이페이지 내 정보 로딩·실패·재시도 (8주차)** — `MainShell` 이 시작한 로딩 상태
  (`memberStatus`)를 구독합니다. 불러오는 동안은 인디케이터, `MemberLoadStatus.error`
  일 때는 "다시 시도" 버튼입니다. **네트워크 실패로 로그아웃시키지 않습니다.**
- **가입일 표시 (8주차)** — `MemberInfo.createdAt` 을 `2026.10.10 가입` 형식으로
  닉네임 아래에 둡니다. 서버 값이 UTC 일 수 있으므로 `toLocal()` 로 바꿔 보여줍니다.
- **변경 내용이 있을 때 뒤로가기 확인 (8주차)** — 프로필 수정 화면에서 닉네임을 바꾼
  뒤 뒤로가기를 누르면 Dialog 로 확인합니다. "계속 수정" 은 입력값을 유지한 채 화면에
  머무르고, "나가기" 는 마이페이지로 돌아갑니다. 바꾼 것이 없으면 묻지 않고 바로
  나갑니다. 저장 중에는 `canPop: false` 로 이탈을 막습니다.

- **영화 검색 입력만으로 검색 (9주차 Challenge)** — `TextField` 의 `onChanged` 에 500ms
  debounce 를 걸었습니다. "어벤져스" 를 칠 때 '어', '어벤', '어벤져' 요청이 나가지
  않습니다. 입력할 때마다 이전 `Timer` 를 `cancel()` 하고 새로 걸며, 제출(키보드
  검색·검색 버튼)은 기다리지 않고 바로 보냅니다. `dispose` 에서 대기 중인 타이머를
  정리합니다. 늦게 도착한 응답이 섞이는 문제는 ViewModel 의 `generation` 이 막습니다.

> 9주차 Challenge 중 **무한 스크롤**과 **평점·즐겨찾기 통합 저장(`/v8/movie-records`)**
> 은 구현하지 않았습니다.

## 트러블슈팅

### No.1 — 장르를 빠르게 바꾸면 다른 장르의 목록이 표시된다

**이슈** Chip 을 연속으로 누르면 나중에 고른 장르의 목록이 아니라 먼저 고른 장르의 목록이 남는다.

**문제** 먼저 보낸 요청의 응답이 나중에 도착하면, 이미 바뀐 상태를 그 늦은 응답이 덮어쓴다.

**해결** `_requestVersion` 을 두고 요청 시작마다 올린다. 응답이 돌아왔을 때 버전이 다르면
그 결과를 버린다(`_isStale`). 거기에 요청 중에는 Chip 을 비활성화(`isBusy`)해 애초에
중복 요청이 생기지 않게 했다.

### No.2 — 요청 중인데도 장르 선택이 한 번 더 들어간다

**이슈** `isBusy` 로 막았는데도 테스트에서 두 번째 장르 선택이 통과했다.

**문제** `selectGenres()` 가 `_genrePreference.save()` 를 `await` 하는 동안에는
아직 `status` 가 `loading` 이 아니어서 `isBusy` 가 false 였다. 첫 `await` 까지의
짧은 구간이 그대로 열려 있었다.

**해결** 저장을 기다리기 **전에** `status = loading` + `notifyListeners()` 를 먼저 실행해
동기 구간에서 바로 busy 가 되게 했다. (`test/movie_list_view_model_test.dart`
"요청 중에는 장르를 바꾸지 못한다" 가 이 회귀를 잡는다)

### No.3 — Token 이 비어 있을 때 원인을 알기 어렵다

**이슈** `.env` 에 Token 을 넣지 않으면 화면에 "불러오지 못했어요" 만 뜬다.

**문제** 네트워크 실패와 인증 실패(401)가 같은 문구로 묶여 있었다.

**해결** ViewModel 이 `DioException.response?.statusCode == 401` 을 구분해
"TMDB 인증에 실패했어요. Token 설정을 확인해 주세요." 를 보여준다.
Interceptor 로그에도 status 가 함께 남아 401 을 바로 확인할 수 있다.
(로그의 `Authorization` 은 `Bearer ***` 로 마스킹된다)

### No.4 — 회원가입 화면 테스트가 ProviderNotFoundException 으로 깨진다

**이슈** 중복 확인을 붙인 뒤 `widget_test.dart` 의 회원가입 테스트 6건이
`Could not find the correct Provider<SignUpViewModel>` 로 실패했다.

**문제** 앱에서는 `/sign-up` Route 의 `ChangeNotifierProvider` 가 ViewModel 을 만드는데,
테스트는 `SignUpScreen` 만 `MaterialApp(home:)` 으로 직접 띄우고 있었다.
Provider 는 범위(scope)를 갖기 때문에 화면만 따로 올리면 찾을 수 없다.

**해결** `test_helpers.dart` 에 `signUpScreen()` 을 두고, Route 가 하는 것과 같은 모양으로
ViewModel 을 함께 올리게 했다. Fake Service 를 기본값으로 두어 기존 테스트는 인자 없이 쓴다.

### No.5 — 통신 중인 버튼을 글자로 찾을 수 없다

**이슈** "통신 중에는 버튼이 비활성화된다" 테스트에서 `isLoading` 이 계속 false 로 나왔다.

**문제** `find.widgetWithText(MovieLogButton, '중복 확인')` 으로 찾고 있었는데,
통신 중에는 `label` Text 대신 `CircularProgressIndicator` 만 그린다. 그래서 그 Finder 가
닉네임 버튼을 건너뛰고 아직 글자가 남아 있는 **이메일 버튼**을 집었다.

**해결** 상태에 따라 사라지는 글자 대신 `find.byType(MovieLogButton).at(0/1/2)` 로 찾는다.
(글자가 사라지는 것 자체는 "통신 중에는 둘 중 하나만 그린다" 는 의도된 동작이다)

### No.6 — 등록 성공 응답의 `result` 계약이 Swagger 와 실제 서버에서 다르다

**이슈** 평점 등록(POST) 응답에서 `result` 를 ratingId 로 쓸지 판단할 수 없었다.

**문제** Swagger 설명에는 `result` 가 ratingId 숫자라고 적혀 있는데, 같은 응답
schema 의 **예시는 `null`** 이었다. `result!` 로 캐스팅해 두면 서버가 예시대로
null 을 보내는 순간 성공 응답에서 앱이 죽는다.

**해결** 등록 성공은 **status 로만** 판단하고(201) 응답 본문을 파싱하지 않는다.
방금 저장한 평점의 ratingId 가 필요하면 목록을 다시 조회해서 얻는다.
(실호출에서는 `result: 38` 로 숫자가 왔지만, 그래도 계약에 의존하지 않는다)

### No.7 — 수정했더니 후기가 사라졌다

**이슈** 별점만 바꾸려고 PATCH 를 보냈는데 기존 코멘트가 없어졌다.

**문제** `UpdateRatingDto` 는 `comment` 를 생략하면 기존 값을 유지하지 않고
**null 로 덮는다.** PATCH 라는 Method 이름만 보고 "보낸 필드만 바뀐다" 고 가정했다.

**해결** `UpdateRatingRequest.toJson()` 이 `comment` key 를 **항상** 포함하게 했다.
유지할 때는 기존 값을, 지울 때는 명시적으로 null 을 보낸다.
(`test/movie_log_dto_test.dart` 의 "comment 를 생략해도 key 는 남는다" 가 이 회귀를 잡는다)

### No.8 — 저장은 됐는데 화면이 "실패" 로 보여서 409 가 났다

**이슈** 평점을 등록한 뒤 목록 조회가 실패하자 화면이 저장 실패처럼 보였고,
다시 저장을 누르면 "이미 이 영화에 평점을 남기셨습니다"(409)가 떴다.

**문제** 쓰기와 그 뒤의 재조회를 한 `try` 로 묶어 **GET 실패를 저장 실패로** 다뤘다.

**해결** 두 단계를 상태로 분리했다. 쓰기 실패만 `rethrow` 해서 Dialog 가 실패로
처리하고, `_refreshAfterWrite()` 의 GET 실패는 `refreshWarning` 으로만 알린다.
안내 문구도 "저장은 완료됐지만 목록을 불러오지 못했습니다. 조회만 다시 시도해
주세요." 로 두어 같은 쓰기를 다시 보내지 않게 했다.

> 8주차에 v7 로 옮기면서 이 코드는 지웠습니다. 원인이던 재조회 자체가 사라졌기
> 때문입니다. 아래 No.11 참고.

### No.9 — Dialog 에서 별점을 고르면 입력하던 코멘트가 사라진다

**이슈** 코멘트를 쓰다가 별점을 바꾸면 TextField 가 비워지고 커서가 맨 앞으로 갔다.

**문제** `TextEditingController(text: ...)` 를 `build()` 안에서 만들고 있었다.
별점 선택이 `setState` 를 부를 때마다 Controller 가 새로 만들어졌다.

**해결** `late final _commentController = TextEditingController(...)` 로 State 가
살아 있는 동안 한 번만 만들고, `dispose()` 에서 정리한다.
(`test/interaction_test.dart` 의 "별점을 고르는 동안 입력한 코멘트가 사라지지
않는다" 가 이 회귀를 잡는다)

### No.10 — 평점 화면 테스트가 "학습용 회원가입이 필요합니다" 만 보여준다

**이슈** 6주차 평점 화면 테스트 7건이 목록 대신 안내 문구를 만나 깨졌다.

**문제** 조회 대상이 상수 `sampleMemberId = 1` 에서 `LearningMemberSession.memberId`
로 바뀌었는데, 테스트는 세션 없이 Route 를 띄우고 있었다. 앱에서는 회원가입이 그
값을 채워 주지만 테스트에는 그 단계가 없다.

**해결** `withServices()` 에 `memberId` 를 받아 "이미 가입을 마친 상태" 로 시작할 수
있게 했다. 기본값 `testMemberId = 7` 은 6주차 상수 1 과 다른 값이라, 화면이 세션이
아니라 옛 상수를 계속 쓰고 있으면 테스트가 바로 깨진다.


### No.11 — 저장 성공 뒤 GET 실패를 다루던 코드가 통째로 사라졌다

**이슈** 8주차에 v7 로 옮기면서 No.8 의 `refreshWarning` 관련 테스트 두 건이 깨졌다.

**문제** 버그가 아니라 **문제가 없어진 것**이었다. v6 은 등록·수정 result 가 null 이라
저장 뒤 목록을 다시 읽어야 했고, 그 GET 이 실패하는 경우를 따로 다뤄야 했다.
v7 은 저장된 Rating 객체를 그대로 내려주므로 재조회 자체를 하지 않는다.

**해결** `refreshWarning` 과 `_refreshAfterWrite()` 를 지우고, 수정은 응답 객체로
해당 카드만 갈아끼우는 `_replaceInList()` 로 바꿨다. 테스트도 "저장 뒤 재조회를 하지
않으므로 GET 이 망가져도 화면이 유지된다" 로 뒤집어 같은 보장을 반대 방향에서 건다.
남겨 둔 재조회는 403·404 하나뿐이다. 그때는 화면의 목록이 서버와 어긋났다는 신호다.

### No.12 — Token 을 Header 에만 가렸더니 로그인 응답에서 원문이 샜다

**이슈** 라이브 테스트 로그를 확인하다가 `POST /v7/auth/login` 응답 본문에
`accessToken` 원문이 그대로 찍혀 있는 것을 발견했다.

**문제** `ApiLoggingInterceptor` 는 요청 **Header** 의 `Authorization` 만 마스킹하고
있었다. Token 이 처음 들어오는 길은 Header 가 아니라 **로그인 응답 body** 다.
Header 만 가리는 것으로는 "Token 을 로그에 남기지 않는다" 를 지킬 수 없었다.

**해결** `onResponse` 가 body 를 재귀적으로 훑어 `accessToken`·`password`·
`authorization` key 의 값만 `***` 로 바꾼 **사본**을 찍게 했다. 원본을 고치지 않는
것이 중요하다. 로그를 위해 응답 데이터를 건드리면 화면이 쓰는 값까지 `***` 가 된다.

### No.13 — 스플래시 화면 테스트가 pumpAndSettle 에서 멈췄다

**이슈** `initializing` 상태를 확인하는 Router 테스트가 "pumpAndSettle timed out"
으로 실패했다.

**문제** `pumpAndSettle()` 은 **애니메이션이 모두 끝날 때까지** 기다린다. 세션 확인
중 스플래시에 있는 `CircularProgressIndicator` 는 끝없이 돌기 때문에 영원히 멈추지
않는다. 테스트가 아니라 화면이 의도대로 동작한다는 증거였다.

**해결** `pumpApp()` 에 `settle` 플래그를 두어 그 화면에 머무르는 테스트만
`pump()` 한 프레임으로 끝내게 했다.

### No.14 — 로그아웃 상태에서는 영화 상세에 들어갈 수 없다

**이슈** "회원가입 전에는 평점 남기기 버튼이 잠긴다" 테스트가 버튼을 못 찾고 깨졌다.

**문제** `authRedirect` 가 `/login`·`/sign-up` 을 뺀 모든 경로를 보호하므로,
로그아웃 상태에서는 영화 상세에 **도달하지 못한다.** 7주차에는 memberId 가 없어도
화면은 열렸기 때문에 통하던 테스트였다.

**해결** 테스트를 "화면이 열린 뒤 Token 이 만료되면 상세 화면이 로그인으로 바뀐다"
로 바꿨다. 화면 코드가 이동을 지시하지 않아도 Router 가 보호 화면을 치우고, 로그인
화면이 만료 Snackbar 를 띄운다는 것까지 함께 확인한다.
`MovieDetailViewModel.canSubmit` 은 Router 가 치우기 전 한 프레임을 위한 방어로 남겼고,
그 쪽은 ViewModel 단위 테스트가 맡는다.

### No.15 — `flutter_secure_storage` 를 추가한 뒤 Android 빌드가 실패했다

**이슈** `flutter build apk --debug` 가 8초 만에
"Gradle threw an error while downloading artifacts from the network" 로 끝났다.

**문제** 메시지가 네트워크 문제처럼 보이지만 실제로는 **Android SDK 구성 요소가
없어서** 였다. 보안 저장소 패키지가 끌어오는 네이티브 의존성이 CMake 3.22.1 을
요구하는데, 그 패키지가 로컬 SDK 에 설치되어 있지 않았다.

**해결** 같은 명령을 끝까지(약 28분) 돌려 두었다. Gradle 이 라이선스를 확인하고
CMake 3.22.1 을 내려받아 설치한 뒤 `✓ Built build/app/outputs/flutter-apk/app-debug.apk`
로 끝났다. 처음 실패는 다운로드가 시작되기 전에 끊긴 것이었고, 코드 문제가 아니었다.

### No.16 — 리팩터링 중에 TMDB 401 안내 문구가 사라질 뻔했다

**이슈** 목록 조회를 `PagedMoviesViewModel` 로 옮긴 뒤 "401 은 Token 문제임을 알려준다"
테스트가 깨졌다.

**문제** 5주차 `MovieListViewModel._messageFor()` 가 401 을
"TMDB 인증에 실패했어요. Token 설정을 확인해 주세요." 로 바꿔 주고 있었는데, 조회를
새 ViewModel 로 옮기면서 그 분기를 함께 옮기지 않았다. 네트워크 실패와 같은 문구가 됐다.

**해결** `PagedMoviesViewModel._messageFor()` 로 옮겼다. `.env` 에 Token 을 넣지 않은
사람이 "서버가 느린가" 하고 계속 재시도하는 것을 막는 문구다. (3주차 No.3 의 재발)
**기능을 옮길 때 테스트도 함께 옮겨 두지 않았다면 이 분기는 조용히 사라졌을 것이다.**

### No.17 — 상세에서 즐겨찾기를 해제하고 돌아와도 목록에 그대로 있다

**이슈** 내 즐겨찾기 → 상세 → 해제 → 뒤로가기 했는데 해제한 영화가 목록에 남았다.

**문제** 카드의 `onTap` 이 `onOpenMovie(movie)` 를 **호출만** 했다. `context.push` 가
돌려주는 Future 를 기다리지 않으니 "돌아온 시점" 이라는 것이 없었고, 목록을 다시 조회할
자리도 없었다.

**해결** 화면 쪽에 `_openMovie()` 를 두고 `await widget.onOpenMovie(movie)` 뒤에
`mounted` 를 확인한 다음 `refresh()` 를 부른다. 상세에서 무엇을 했는지 목록이 추측하지
않고 서버에 다시 묻는다. (`test/search_favorites_screen_test.dart` 의 "상세에서 해제하고
뒤로 오면 목록에서 사라진다" 가 이 회귀를 잡는다)

### No.18 — 목록 아래 "더 보기" 를 테스트가 찾지 못한다

**이슈** footer 를 붙였는데 Widget 테스트에서 `Found 0 widgets with type "MoviePageFooter"`
가 났다. 앱에서는 잘 보였다.

**문제** 두 가지가 겹쳤다. `ListView` 는 화면 밖의 자식을 **만들지 않는다.** 20장짜리
Grid 아래의 footer 는 아직 존재하지 않는 Widget 이었다. 그래서 스크롤을 넣었더니 이번에는
`Bad state: Too many elements` 가 났다. 화면에 Scrollable 이 **세 개**(장르 Chip 가로
목록, 바깥 ListView, 안쪽 Grid)라 어느 것을 굴릴지 정하지 않았기 때문이다.

**해결** `scrollUntilVisible` 에 `scrollable` 을 명시했다. `RefreshIndicator` 아래의 첫
Scrollable(= 바깥 ListView)이 굴릴 대상이다. Grid 자체도 Scrollable 이라 `.first` 가 필요하다.
