# 말풍선을 누르면 가는 곳

[English](terminals.md) | 한국어

말풍선을 누르면 그 세션으로 가요. 어디까지 가는지는 터미널마다 달라요.

| 터미널 | 가는 곳 |
|---|---|
| [cmux](https://github.com/manaflow-ai/cmux) | 그 탭까지(cmux CLI) |
| [pipden](https://github.com/dot-buddy/pipden) | 그 탭까지(pipden CLI) |
| 터미널(Terminal) | 그 탭까지(AppleScript, 처음 한 번 자동화 권한을 물어요) |
| iTerm2 | 그 세션까지(AppleScript, 처음 한 번 자동화 권한을 물어요) |
| [Ghostty](https://ghostty.org) 1.4 이상 | 그 탭·분할 창까지(AppleScript, 처음 한 번 자동화 권한을 물어요) |
| [WezTerm](https://wezterm.org) | 그 탭·분할 창까지(wezterm CLI) |
| [kitty](https://sw.kovidgoyal.net/kitty/) | kitty.conf 에 `allow_remote_control yes` 와 `listen_on unix:/tmp/kitty` 가 있으면 그 탭·분할 창까지(kitten). 없으면 kitty 를 앞으로 가져와요 |
| 위 터미널 안의 tmux | tmux 창·pane 까지 고르고, 그 터미널 탭으로 가요. 그 tmux 세션을 보는 터미널이 없으면 마지막에 쓴 터미널을 그 세션으로 바꿔요 |
| 그 밖(VS Code 등) | 그 앱을 앞으로 가져와요 |

에이전트마다 내 명령으로 바꿀 수도 있어요([설정](settings.ko.md) 참고).
