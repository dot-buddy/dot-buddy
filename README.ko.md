<h1 align="center"><img src="docs/media/icon.png" alt="" width="72"><br>도트 친구 (Dot Buddy)</h1>

<p align="center"><b>Claude Code나 Codex가 끝나면 알려 주고, 그 탭으로 데려다주는 맥 바탕화면 도트 펫이에요.</b></p>

<p align="center"><a href="README.md">English</a> | 한국어 · <a href="https://dot-buddy.github.io/characters/ko/">캐릭터</a> · <a href="https://dot-buddy.github.io/ko/draw/">직접 그리기</a></p>

<!-- 그림을 만드는 방법은 README.md 맨 위 주석에 있어요 -->
<p align="center">
  <img src="docs/media/jump.ko.gif" alt="다른 터미널 탭에서 세션이 도는 동안 나는 브라우저를 보고 있어요. 터미널 위의 펫이 fix-login 세션이 끝났다고 알려 주고, 말풍선을 누르면 그 탭이 앞으로 나와요" width="720">
</p>

```bash
brew install --cask doldoldol21/tap/dot-buddy
```

macOS 13 이상, 무료 오픈소스예요. Apple 공증을 받지 않아서 처음 한 번은 [직접 허용](#처음-열-때)해야 해요.

Claude Code에서 `/buddy`가 사라지고 나니 옆에 있던 작은 친구가 아쉬웠어요. 터미널 탭을 여러 개 켜 두면 끝났거나 저를 기다리는 탭을 자꾸 놓치기도 했고요. 그래서 바탕화면에 살면서 둘 다 해 주는 펫을 만들었어요.

## 이렇게 보여요

| 상태 | 언제 | 보이는 모습 |
|---|---|---|
| 질문 | 세션이 내 답이나 실행 허락을 기다릴 때 | `?` 말풍선, 손을 흔들어요. 45초 동안 답이 없으면 커서 옆으로 찾아와 불러요(다른 모니터여도요, 최대 3번) |
| 끝남 | 세션이 끝났는데 아직 안 봤을 때 | 세션 이름과 "끝났어요!" 말풍선, 개수가 적힌 ✓ 배지 |
| 일하는 중 | 세션이 하나라도 일하고 있을 때 | 노트북을 두드려요. 파일 읽기·고치기·시험·커밋에 작게 반응해요 |
| 여러 세션 | 세션 여러 개가 동시에 돌 때 | 응원해 줘요(오늘 최고 기록도 기억해요) |
| 쉼 | 아무 일도 없을 때 | 돌아다니고, 가장자리에 걸터앉고, 잠들어요 |

펫 한 마리가 모든 세션을 보고 가장 급한 걸 알려 줘요. 펫을 누르면 다 봤다는 표시가 돼요.

진짜 바탕화면에서는 이런 모습이에요.

<p align="center">
  <img src="docs/media/demo.gif" alt="실제 바탕화면에서: 세션이 일하는 동안 터미널 창 위에서 노트북을 두드리다가, 다른 창을 보는 사이 끝났다고 알려 주고, 말풍선을 누르면 그 터미널 탭으로 돌아가는 도트 친구" width="720">
</p>

## 하는 일

- **딱 그 탭으로 가요.** 터미널, iTerm2, Ghostty, WezTerm, kitty, cmux, pipden, tmux에서 돼요. VS Code 같은 다른 앱은 앞으로 가져와요([자세히](docs/terminals.ko.md)).
- **내 설정은 그대로예요.** Claude Code와 Codex CLI가 남기는 세션 파일을 읽기만 해요. 훅을 깔거나 설정을 바꾸지 않고, 에이전트 컨텍스트에 아무것도 넣지 않아요.
- **인터넷은 거의 안 써요.** 업데이트 확인을 켜거나 다른 사람이 그린 캐릭터 목록을 열 때만 써요([무엇을 읽는지](docs/how-it-works.ko.md)).
- **창 위에서 살아요.** 창 윗변을 걷고, 옆면을 오르고, 걸터앉고, 졸고, 집어 던지면 그 자리에 내려앉아요.
- **같이 연주해요.** 타자를 치면 가끔 실로폰이나 북, 작은 키보드를 꺼내요. 끌 수 있어요.

Claude Code와 Codex CLI는 설정 없이 바로 돼요. Gemini CLI, Cursor, opencode, Aider도 붙일 수 있어요: [docs/agents.md](docs/agents.md)(영어).

## 캐릭터

<p align="center"><img src="docs/media/characters.gif" alt="기본 캐릭터 일곱: 핍·만두·도토리·새싹 화분·구름·촛불·이끼돌" width="720"></p>

일곱은 앱에 들어 있고, 메뉴에서 [더 받을 수 있어요](https://dot-buddy.github.io/characters/ko/). 그림 한 장이면 내 캐릭터도 돼요. [브라우저에서 그리거나](https://dot-buddy.github.io/ko/draw/) 다른 도트 편집기로 그린 PNG를 펫 위에 끌어 놓으면, 걷고 뛰고 자는 모습은 앱이 만들어요([자세히](CHARACTERS.ko.md)).

다른 캐릭터를 고르면 둘이 교대해요.

<p align="center">
  <img src="docs/media/handover.gif" alt="핍이 창 위에서 노트북으로 일하는데, 옆에서 새싹 화분이 쏙 올라와 하이파이브를 하고, 핍은 창에서 뛰어내리고, 새싹 화분이 노트북을 이어받아요" width="480">
</p>

## 설치

```bash
brew install --cask doldoldol21/tap/dot-buddy
```

그다음 Claude Code나 Codex에 일을 시켜 보세요. 설정은 펫을 오른쪽 클릭하면 나와요.

[Homebrew 없이 깔거나 직접 빌드](docs/install.ko.md)할 수도 있어요. 외부 라이브러리 없는 Swift 앱이라 1분쯤이면 빌드돼요. 업데이트와 지우는 방법도 그 페이지에 있어요.

### 처음 열 때

릴리스 빌드는 직접 만든 인증서로 서명했고 Apple **공증은 받지 않았어요**. 그래서 Homebrew 나 브라우저로 받은 앱은 처음 열 때 macOS 가 막아요.

1. 앱을 한 번 열어요. 확인할 수 없다는 창이 뜨면 **완료**를 눌러요.
2. **시스템 설정 → 개인정보 보호 및 보안**을 열고 **보안** 항목까지 내려가서 "Dot Buddy" 옆의 **그래도 열기**를 눌러요. 이 버튼은 앱을 열어 본 뒤 한 시간쯤만 보여요.
3. 로그인 암호로 확인해요.

한 번만 하면 돼요. 릴리스마다 서명이 같아서, Homebrew 로 업데이트해도 허용한 상태가 이어져요.

macOS 14 이하에서는 앱을 Control-클릭하고 **열기**를 고르면 돼요. Gatekeeper 를 우회하고 싶지 않다면 소스로 빌드하세요. 직접 빌드한 앱은 격리 표시가 붙지 않아요.

## 만든 방법

Swift 코드는 거의 제가 직접 쓰지 않았어요. Claude Code가 쓰고, 저는 빌드할 때마다 써 보면서 어색한 데를 말했어요. 캐릭터는 생성한 이미지가 아니라 소스에 점으로 적어 둔 그림이에요. 써 보고 어색한 데가 있으면 [알려 주세요](https://github.com/dot-buddy/dot-buddy/issues).

## 기여하기

버그 제보, 직접 그린 캐릭터, 다른 에이전트 연동 모두 반가워요. 기능을 만들기 전에 [도트 친구가 하는 일](CONTRIBUTING.md#what-dot-buddy-is-for)을 먼저 봐 주세요(영어). 보안 문제는 비공개로 알려 주세요([SECURITY.md](SECURITY.md)).

함께 만들어 주신 분들, 고마워요.

<!-- contributors:start -->
<p><b>코드</b></p>
<table><tr><td align="center"><a href="https://github.com/doldoldol21"><img src="https://github.com/doldoldol21.png?size=96" width="48" height="48" alt="doldoldol21"><br><sub>doldoldol21</sub></a></td></tr></table>

<p><b>캐릭터</b></p>
<table><tr><td align="center"><a href="https://github.com/doldoldol21"><img src="https://github.com/doldoldol21.png?size=96" width="48" height="48" alt="doldoldol21"><br><sub>doldoldol21</sub></a></td><td align="center"><a href="https://github.com/GaneshUbale"><img src="https://github.com/GaneshUbale.png?size=96" width="48" height="48" alt="GaneshUbale"><br><sub>GaneshUbale</sub></a></td></tr></table>
<!-- contributors:end -->

## 더 보기

[설정과 문제 해결](docs/settings.ko.md) · [이벤트](EVENTS.ko.md) · [앱 없이 Claude Code 알림 받는 법](docs/guides/claude-code-notifications.ko.md) · [내 앱의 캐릭터에게 놀러 오게 하기](docs/visits.md)(영어) · [같은 책상에서 만든 터미널 pipden](https://dot-buddy.github.io/pipden/ko/)

도움이 됐다면 [후원](https://github.com/sponsors/doldoldol21)할 수 있어요. 매달 후원하시는 분께는 전용 캐릭터를 드려요.

MIT 라이선스예요([LICENSE](LICENSE)). 포크도 환영하고, 공개할 때는 이름과 아이콘을 바꿔 주세요. 글꼴 [Galmuri](https://github.com/quiple/galmuri)와 [Neo둥근모](https://github.com/neodgm/neodgm)는 SIL Open Font License 1.1이고, 몇 가지 동작은 [OpenPets](https://github.com/alterhq/openpets)에서 아이디어를 얻었어요([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)). Anthropic, OpenAI와는 관계없는 앱이에요.
