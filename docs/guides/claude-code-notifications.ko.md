# Claude Code 알림 받는 법 (맥)

[English](claude-code-notifications.md) | 한국어

**Claude Code가 일을 끝내거나 허락을 기다릴 때 맥 알림을 받는 방법이에요. 설정 파일에 한 번 붙여 넣으면 돼요.**

다른 창을 보는 사이 Claude가 «이 명령 실행해도 될까요?»에서 멈춰 있던 적이 있다면 이 글이 도움이 돼요.

- 세션을 하나만 쓴다면: [훅 붙여 넣기](#훅-붙여-넣기)로 충분해요.
- 여러 개를 동시에 돌린다면: [어느 세션인지 알기](#여러-세션을-돌린다면)까지 보세요.

## 이미 알림이 오는 터미널

Claude Code에는 알림 기능이 들어 있는데, 터미널에 따라 달라요.

| 터미널 | 기본 동작 |
|---|---|
| Ghostty, kitty | 맥 알림이 와요 |
| iTerm2 | 설정을 켜야 와요: Settings → Profiles → Terminal에서 **Notification Center Alerts**를 켜고, **Filter Alerts** 안의 **Send escape sequence-generated alerts**도 켜요 |
| 맥 기본 터미널 | 맥 알림은 안 와요 |
| VS Code 터미널, Warp 등 | 아무것도 안 와요 |

알림이 안 오는 터미널이면 훅을 쓰면 돼요. 훅은 어느 터미널에서나 똑같이 동작해요.

## 훅 붙여 넣기

`~/.claude/settings.json`을 열고(없으면 새로 만들어요) 아래를 넣어요.

```json
{
  "hooks": {
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "osascript -e 'on run a' -e 'display notification \"기다리고 있어요\" with title (item 1 of a) sound name \"Glass\"' -e 'end run' \"$(basename \"$CLAUDE_PROJECT_DIR\")\""
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "osascript -e 'on run a' -e 'display notification \"끝났어요\" with title (item 1 of a)' -e 'end run' \"$(basename \"$CLAUDE_PROJECT_DIR\")\""
          }
        ]
      }
    ]
  }
}
```

- 알림 제목에 **폴더 이름**이 나와서 어느 프로젝트인지 알 수 있어요.
- `Notification`은 Claude가 나를 기다릴 때 울려요. 허락을 기다린 지 6초쯤, 답을 마친 지 1분쯤 지나도 내가 아무것도 안 치면 와요.
- `Stop`은 Claude가 답을 마칠 때마다 바로 울려요.
- 파일에 이미 `hooks`가 있으면 통째로 바꾸지 말고, 그 안에 `Notification`과 `Stop`만 더해요.

Claude Code에서 `/hooks`를 치면 들어갔는지 볼 수 있어요.

## 알림이 안 뜬다면

**스크립트 편집기가 막혀 있는 경우가 많아요.** `osascript` 알림은 스크립트 편집기(Script Editor) 이름으로 나가는데, 권한이 없으면 오류도 없이 안 떠요.

1. 터미널에서 한 번 실행해요. 아직은 아무것도 안 떠도 괜찮아요.

   ```sh
   osascript -e 'display notification "test"'
   ```
2. **시스템 설정 → 알림 → 스크립트 편집기**에서 **알림 허용**을 켜요.
3. 1번을 다시 실행해서 알림이 뜨는지 봐요.

그래도 안 뜨면 맥의 집중 모드가 켜져 있는지 보세요. tmux 안에서 터미널 기본 알림이 안 오는 거라면 `~/.tmux.conf`에 `set -g allow-passthrough on`이 있어야 해요.

## 알림이 너무 많다면

- **답할 때마다 울리는 게 싫으면** `Stop` 부분을 빼요. 끝난 뒤 1분쯤 안 돌아오면 `Notification`이 알려 줘요.
- **허락을 기다릴 때만 받고 싶으면** `Stop`을 빼고, `Notification` 안의 `"hooks"` 바로 위에 `"matcher": "permission_prompt",`를 넣어요.

## 여러 세션을 돌린다면

세션이 서너 개가 되면 알림이 쌓이고, 알림을 눌러도 그 터미널 탭으로 가지 않아요. 저희는 그게 불편해서 [도트 친구(Dot Buddy)](../../README.ko.md)를 만들었어요. 바탕화면에 사는 무료 오픈소스 펫이에요.

![세션이 일하는 동안 터미널 창 위에서 노트북을 두드리다가, 끝나면 말풍선으로 알려 주고, 말풍선을 누르면 그 터미널 탭으로 돌아가는 도트 친구](../media/demo.gif)

- 세션이 끝나거나 질문하면 **세션 이름**이 적힌 말풍선을 띄워요.
- 말풍선을 누르면 **그 터미널 탭**으로 가요. 터미널, iTerm2, Ghostty, WezTerm, kitty, cmux, pipden에서 돼요. VS Code 같은 다른 앱은 앱만 앞으로 가져와요. 처음에 권한이나 설정이 필요한 터미널도 있어요([터미널별 목록](../../README.ko.md#기능)).
- 질문에 45초 동안 답이 없으면 커서 옆으로 찾아와요.
- 훅은 필요 없어요. Claude Code가 남기는 세션 파일을 읽기만 해요.

```sh
brew install --cask doldoldol21/tap/dot-buddy
```

macOS 13 이상에서 돌아가요. Apple 공증을 받지 않아서 처음 한 번은 [직접 허용](../../README.ko.md#처음-열-때)해야 해요.

## 참고한 문서

2026년 12월 24일에 Claude Code 공식 문서와 맞춰 봤어요: [알림 훅](https://code.claude.com/docs/en/hooks-guide#get-notified-when-claude-needs-input), [터미널 알림](https://code.claude.com/docs/en/terminal-config#get-a-terminal-bell-or-notification), [알림이 울리는 때](https://code.claude.com/docs/en/hooks#notification). 리눅스와 윈도우용 명령도 첫 번째 문서에 있어요.
