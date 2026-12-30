# 설정과 문제 해결

[English](settings.md) | 한국어

## 설정

**설정 메뉴**(펫을 오른쪽 클릭): 오늘 끝낸 일(그날 처음 끝났을 때부터), 세션(각자 뭘 하는지, 고르면 그 터미널로), 잠깐 숨기기, 캐릭터, 크기, 돌아다니기(창으로 놀러 가는 빈도), 수다(수다쟁이부터 끄기까지), 말풍선 글꼴, 말풍선 글자 크기(캐릭터 크기와 따로), 언어, 악세사리 끄기, 끝나면 소리 내기(기본은 끔), 업데이트 확인…, 자동으로 업데이트, 명령줄 도구 설치, 로그인할 때 켜기, 종료. 세션 세 개 이상이 한꺼번에 끝나면 말풍선 하나로 묶어 보여 줘요("4곳 끝남: api, web, docs…").

**`tools.json`**(`~/Library/Application Support/DotBuddy/tools.json`)으로 에이전트마다 꾸밀 수 있어요. 고치면 다음에 읽을 때 바로 반영되고 앱을 다시 켤 필요가 없어요. 키는 `--report` 에 준 도구 이름이에요(Claude Code 는 `claude`). `*` 는 모든 도구에 적용돼요.

```json
{
  "codex": {
    "label": "코덱스",
    "fill": "#eef4ff", "askFill": "#fff0d8", "edge": "#3a4a6a", "titleColor": "#24304a",
    "done": ["코덱스 끝!"],
    "ask": ["코덱스가 물어봐요"],
    "praise": ["코덱스 {n}개 출동!"],
    "showLabel": true
  },
  "cursor": { "open": ["open", "-a", "Cursor"] }
}
```

| 키 | 뜻 |
|---|---|
| `label` | 펫이 이 에이전트를 부르는 이름 |
| `fill`, `askFill`, `edge`, `titleColor` | 말풍선 색(`#rrggbb`) |
| `done`, `ask` | 끝남·질문 말풍선의 끝줄(그중 하나를 골라요) |
| `praise` | 여러 세션을 돌릴 때 하는 칭찬. `{n}` 은 세션 수 |
| `showLabel` | 말풍선 제목 앞에 이름을 붙여요 |
| `open` | 이 에이전트의 말풍선을 누르면 돌릴 명령(인자 배열). 자리표시 `{pid}`, `{tty}`, `{id}`, `{tool}`, `{name}`, `{app}` 를 바꿔 넣어요. 실패하면 기본 동작으로 가요 |

`open` 명령은 셸 없이 내 권한으로 돌아요. `--signal` 로 뜬 말풍선은 이 명령을 돌리지 않아요.

## 문제 해결

| 증상 | 해 볼 것 |
|---|---|
| Claude Code 세션에 반응하지 않아요 | `"$DOTBUDDY" --state` 를 돌려 보세요. `sessions` 가 비어 있으면 Claude Code 가 도는 동안 `~/.claude/sessions/` 에 `.json` 파일이 있는지 보세요. 최근 버전의 Claude Code 가 필요해요. |
| Codex 세션에 반응하지 않아요 | 세션은 첫 메시지를 보낸 뒤부터 보여요. 확인한 버전은 Codex CLI 0.180 이에요. `CODEX_HOME` 을 셸에서만 바꿨다면 앱은 몰라요. `launchctl setenv CODEX_HOME <폴더>` 를 돌리고 앱을 다시 켜세요. |
| 터미널, iTerm2, Ghostty 에서 말풍선을 눌러도 탭이 안 바뀌어요 | **시스템 설정 → 개인정보 보호 및 보안 → 자동화**에서 도트 친구를 허용하세요. |
| 말풍선을 눌러도 아무 일이 없어요 | 그 세션이 일반 터미널 앱에서 돌지 않는 경우예요(예: IDE 안의 에이전트). `tools.json` 에 `open` 명령을 넣으세요. |
| 말풍선 글자가 시스템 글꼴이거나 네모로 나와요 | 빌드 때 글꼴을 못 받았어요. 인터넷이 되는 곳에서 다시 빌드하세요. |
| 캐릭터가 작고 단순해요 | 빌드 때 `python3` 를 못 찾았어요. 설치하고 다시 빌드하세요. |
| 내 캐릭터가 안 보여요 | `"$DOTBUDDY" --charas` 로 불러온 목록을 보고, 칸 크기를 [CHARACTERS.ko.md](../CHARACTERS.ko.md)와 맞춰 보세요. |
| "Dot Buddy 을(를) 열 수 없습니다" | [처음 열 때](../README.ko.md#처음-열-때) 순서를 따라 하거나, 이 확인이 뜨지 않는 [한 줄 설치](install.ko.md#homebrew-없이-한-줄로)로 깔아요. |
| 지우고 싶어요 | 메뉴에서 종료하고, 앱과 `~/Library/Application Support/DotBuddy/` 를 지우세요. 설정은 `defaults` 의 `io.github.doldoldol21.dot-buddy` 에 있어요. |
