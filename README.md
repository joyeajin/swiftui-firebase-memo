# Firebase 메모 앱 (SwiftUI)

SwiftUI와 Firebase로 만든 iOS 메모 앱입니다.
이메일/비밀번호 로그인, 인증 메일 발송, 인증 상태 확인과 Firestore 실시간 동기화를 직접 구현하며 Firebase 연동 과정을 학습했습니다.

## 데모

<img src="docs/demo.gif" width="300" alt="데모">

※ 가입 후 이메일 인증 확인 구간에서 화면이 잠시 정지해 보입니다.

## 스크린샷

| 로그인 | 홈 / 메모 목록 |
|---|---|
| ![로그인](docs/login.png) | ![홈 화면](docs/home.png) |

## 주요 기능

- 이메일 회원가입 / 로그인 / 로그아웃 (Firebase Authentication)
- 회원가입 시 비밀번호 확인 검증
- 앱 시작 시 인증 상태를 확인하고 로딩 화면 표시 (`AuthViewModel`, `LoadingView`)
- 이메일 인증 상태 확인 및 인증 메일 재전송
- 메모 저장 (Cloud Firestore)
- 메모 목록 실시간 조회 (Snapshot Listener)
- 메모 삭제 (스와이프)
- 사용자별 데이터 분리 (본인 메모만 읽기/쓰기 가능)

## 기술 스택

- Swift, SwiftUI
- Firebase Authentication
- Cloud Firestore
- MVVM (AuthViewModel, MemoViewModel)
- Xcode 27.1, iOS 26.2 이상

## 데이터 구조

```text
users (collection)
└── {uid} (document)
    └── memos (subcollection)
        └── {memoId} (document)
            ├── text: String
            └── createdAt: Timestamp
```

사용자 UID 아래에 메모를 두어 사용자별로 데이터를 분리했습니다.

## Firestore 보안 규칙

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/memos/{memoId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

로그인한 사용자가 자기 UID 경로의 메모만 접근할 수 있습니다.

## 트러블슈팅

### 1. Firestore 쓰기 시 `Missing or insufficient permissions`
- **증상:** 메모 저장 시 권한 오류가 발생했습니다.
- **원인:** 앱이 접근하는 경로(`users/{uid}/memos/{memoId}`)와 보안 규칙이 맞지 않았습니다.
- **해결:** 먼저 임시로 전체 허용 규칙을 넣어 규칙 문제인지 확인했습니다. 그다음 실제 경로 기준으로 규칙을 좁혔습니다.

### 2. 저장은 성공하는데 목록에 표시되지 않음
- **증상:** 메모 저장은 성공하지만 목록이 비어 있었습니다.
- **확인 방법:** 읽기 리스너에 에러 로그를 추가하고 쿼리를 단계별로 확인했습니다.
- **해결:** `listenMemos()`에서 에러를 출력하고 `onAppear`에서 리스너를 시작하도록 정리했습니다.

### 3. 비동기 콜백에서 UI 상태 변경
- **문제:** Firebase 콜백 안에서 `@State` 값(`message`, `memoText`)을 바꾸고 있었는데 콜백이 어느 스레드에서 실행되는지에 기대고 있었습니다.
- **해결:** 로그인, 회원가입, 홈 화면의 콜백에서 UI 상태 변경을 `DispatchQueue.main.async`로 감싸 스레드와 무관하게 메인 큐에서 처리하도록 통일했습니다.

### 4. ScrollView + LazyVStack에서 스와이프 삭제 불가
- **증상:** 메모 목록에서 스와이프 삭제가 동작하지 않았습니다.
- **원인:** `onDelete`는 `List` 안의 `ForEach`에서만 동작합니다.
- **해결:** 메모 목록을 `List`로 바꾸고 `onDelete`에서 Firestore 문서를 삭제하도록 연결했습니다. 현재는 `ScrollView` 안에 높이를 고정한 `List`를 두는 구조입니다.

### 5. 회원가입 시 `ERROR_INTERNAL_ERROR (17999)` / API 키 차단
- **증상:** 회원가입 시 `FIRAuthErrorDomain Code=17999`가 발생했습니다. 에러 상세에는 `API_KEY_IOS_APP_BLOCKED`와 `Requests from this iOS client application ... are blocked`가 찍혔습니다.
- **원인:** Google Cloud 콘솔에서 API 키의 애플리케이션 제한(iOS 앱)에 등록된 Bundle ID가 앱의 실제 Bundle ID와 달랐습니다. 허용 목록에 없는 Bundle ID의 요청이라 Identity Toolkit API가 요청을 차단했습니다.
- **해결 과정:**
  1. `print(error)`로 에러 상세를 출력해 `reason`과 `message`를 확인했습니다.
  2. Xcode의 Bundle Identifier, `GoogleService-Info.plist`의 `BUNDLE_ID`, Firebase 콘솔, Google Cloud API 키 제한의 값을 비교했습니다.
  3. Google Cloud의 허용 Bundle ID를 앱의 실제 값(`com.yeajin.studyapp`)으로 수정해 해결했습니다.
- **배운 점:** Firebase의 `internal error`는 원인이 한 줄로 나오지 않으므로 에러 객체를 그대로 출력해 상세 응답을 확인해야 합니다. Bundle ID는 Xcode, plist, Firebase 콘솔, Google Cloud API 키 제한이 모두 같아야 합니다.

## 배운 점

- Firestore는 코드의 `collection/document` 체인이 곧 데이터 경로가 되며, 보안 규칙도 그 경로에 맞춰야 한다.
- 실시간 리스너는 에러 처리를 꼭 넣어야 원인을 찾을 수 있다.
- 비동기 콜백에서 UI 상태를 바꿀 때는 스레드에 의존하지 말고 UI 상태 변경은 메인 큐에서 처리한다
- 인증 관련 에러는 코드뿐 아니라 Bundle ID, API 키 제한 같은 프로젝트 설정도 함께 확인해야 한다.

## 실행 방법

1. 저장소를 클론합니다.
2. Firebase 콘솔에서 프로젝트를 만들고 iOS 앱을 등록합니다. 이때 입력하는 번들 ID는 Xcode의 `PRODUCT_BUNDLE_IDENTIFIER`(Target → Signing & Capabilities → Bundle Identifier)와 정확히 같아야 합니다.
3. 콘솔에서 내려받은 `GoogleService-Info.plist`를 프로젝트에 추가합니다. 이 파일은 `.gitignore`로 제외했습니다.
4. Authentication에서 이메일/비밀번호 로그인을 활성화합니다.
5. Firestore를 생성하고 위 보안 규칙을 적용합니다.
6. Xcode에서 실행합니다.

## 향후 계획

- [ ] 메모 수정
- [ ] 이메일 인증을 완료한 사용자만 메모 사용
- [ ] 앱 체크(App Check) 적용
- [ ] 홈 화면 레이아웃 정리 (중첩 스크롤 구조 개선)
