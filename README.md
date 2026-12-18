# Olvar Stage

**식물이 먼저 말을 건다면?** 연구실을 비우는 동안 잎이 처진 화분, 처음 물을 주고 나서도 마음이 쓰이는 새싹, 선물 받은 난초. 종합설계2 최종 발표에서 이 세 가지 경험을 소개하고 스파크스의 하루를 따라가며 Olvar를 시연했습니다.

[데모 열기](https://olvar-stage.pottedflamingo64.chatgpt.site) · [발표 처음부터 보기](https://olvar-stage.pottedflamingo64.chatgpt.site/?show=1) · [발표 대본](docs/Olvar-script.md) · [앱과 원본 내려받기](https://github.com/dongmin-dev/olvar-stage/releases/tag/v1.0.0)

![Olvar를 소개하는 여섯 장면](Review/intro.png)

## 브라우저에서 체험하기

[Olvar Stage](https://olvar-stage.pottedflamingo64.chatgpt.site)는 소유자 전용 사이트입니다. ChatGPT 계정으로 로그인하고 **데모 체험하기**를 선택하세요. [웹 화면](https://olvar-stage.pottedflamingo64.chatgpt.site/?demo=web)과 [모바일 화면](https://olvar-stage.pottedflamingo64.chatgpt.site/?demo=mobile)은 발표 당시 Olvar 웹 앱의 예시 데이터를 함께 사용합니다.

1. **1 new insight**를 열어 오후에 흙이 더 빨리 마른 이유를 확인합니다.
2. **Feeling great**에서 흙의 수분과 빛이 어떻게 달라졌는지 살펴봅니다.
3. **모바일**로 바꾸고 **＋**, **Watered**, **Log watered**를 누릅니다. 대화에 기록이 남고 스파크스가 답합니다.
4. 위쪽의 **데모 초기화**를 누르면 처음 상태로 돌아옵니다.

예시 기록은 실제 화분이나 운영 계정에 반영되지 않습니다. 사이트의 모바일 보기는 같은 웹 앱을 휴대폰 너비로 표시합니다. 발표 당시 사용한 iOS Simulator는 아래의 Mac 앱에서 연결합니다.

**발표 다시 보기**는 도입부 여섯 장, 웹, 모바일, Q&A 순서입니다. 사진을 누르거나 방향키로 넘기세요. 시연 중에는 `⌘ Enter` 또는 `Ctrl Enter`로 다음 장면으로 이동합니다. `Shift`를 함께 누르면 이전 장면입니다. 화면 위쪽 가운데를 탭하면 메뉴가 열리고 `Esc`로 첫 화면에 돌아옵니다.

## 웹 데모를 내 컴퓨터에서 실행하기

Node.js 22 이상과 Python 3가 있으면 별도 패키지 설치 없이 실행할 수 있습니다. 저장소 루트에서 다음 명령을 실행한 뒤 [로컬 데모](http://127.0.0.1:8080/)를 엽니다.

```sh
node site/build.mjs
python3 -m http.server 8080 --bind 127.0.0.1 --directory site/dist
```

[릴리스](https://github.com/dongmin-dev/olvar-stage/releases/tag/v1.0.0)의 `Olvar-Stage-web.zip`을 사용하면 빌드를 생략할 수 있습니다. 압축을 푼 뒤 `index.html`이 있는 폴더에서 `python3 -m http.server 8080 --bind 127.0.0.1`을 실행하세요. 데모는 사이트의 루트 경로에서 파일을 불러옵니다. 종료할 때는 `Ctrl C`를 누릅니다.

## Mac에서 발표 재현하기

[Mac 앱과 발표 자료](https://github.com/dongmin-dev/olvar-stage/releases/download/v1.0.0/Olvar-Stage.zip)는 발표 당일의 원본입니다. 앱은 Apple Silicon용으로 로컬 서명했습니다. 소스 빌드에는 macOS 14 이상과 Swift 6.3을 지원하는 전체 Xcode가 필요합니다.

```sh
./script/build_and_run.sh --build
open "dist/Olvar Stage.app"
```

- **도입부만 보기**로 사진과 문장을 확인하거나 **리허설용 예제 데이터**를 선택하고 **웹 미리보기**를 엽니다.
- 전체 시연에는 iOS 런타임과 Olvar가 설치된 별도 iPhone 시뮬레이터가 필요합니다. 기기를 선택하고 앱 ID `app.olvar.dashboard`를 확인한 뒤 **연결**, **발표 시작**을 누릅니다. 시뮬레이터와 iOS 앱은 배포 파일에 포함되지 않습니다.
- 다른 웹 빌드를 보여 줄 때는 **직접 연결**에서 주소를 열고 미리보기를 확인합니다. 실제 서비스에 연결한 상태에서 기록을 저장하면 해당 서비스에 반영될 수 있습니다.

| Mac 단축키 | 동작 |
| --- | --- |
| `→`, `←`, 클릭 | 도입부 이동 |
| `⌘ Return`, `⇧ ⌘ Return` | 시연을 포함한 장면 이동 |
| `⌘ 1`, `⌘ 2`, `⌘ 3`, `⌘ 4` | 표지, 웹, iPhone, Q&A |
| `Esc` | 준비 창으로 복귀 |

## 보관 자료

| 위치 | 내용 |
| --- | --- |
| [발표 대본 PDF](docs/Olvar-script.pdf) · [발표자 안내 PDF](docs/Olvar-Guide.pdf) · [인쇄용 원본](docs/print) | 약 4분 분량의 대본과 당시 Mac 조작법. 안내서의 기기 이름은 리허설 당시 예시입니다. |
| [StageWeb](StageWeb) · [Review](Review) | 발표 문구와 사진, 시안, 화면 검토 기록 |
| [Sources/Stage](Sources/Stage) · [script](script) | macOS 발표 앱, WebKit, 시뮬레이터 연결, 빌드 스크립트 |
| [site](site) · [RehearsalWeb](RehearsalWeb) | 브라우저용 발표 화면과 빌더, 발표 때 사용한 Olvar 웹 내보내기 |
| [Vendor/SimKit](Vendor/SimKit) · [Licenses](Licenses) | 시뮬레이터 연동 모듈, 외부 구성 요소의 라이선스 |

이 저장소는 발표 시점의 자료를 보관합니다. Olvar 제품은 [별도 조직](https://github.com/olvar-gh)에서 개발합니다. Mac에서 화면 표시와 입력을 담당하는 [SimKit](https://github.com/subdiox/SimKit/tree/74c895ea4b696ad51cf18f7204ab6fb79dde8915)은 Xcode 내부 프레임워크에 의존합니다. 수정 내역은 [NOTICE](Vendor/SimKit/NOTICE)에 있습니다.
