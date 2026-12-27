# Which terminals a click can reach

English | [한국어](terminals.ko.md)

Click a bubble and Dot Buddy goes to that session. How far it gets depends on the terminal:

| Terminal | Goes to |
|---|---|
| [cmux](https://github.com/manaflow-ai/cmux) | The exact tab (via the cmux CLI) |
| [pipden](https://github.com/dot-buddy/pipden) | The exact tab (via the pipden CLI) |
| Terminal | The exact tab (AppleScript, asks for Automation permission once) |
| iTerm2 | The exact session (AppleScript, asks for Automation permission once) |
| [Ghostty](https://ghostty.org) 1.4+ | The exact tab or split (AppleScript, asks for Automation permission once) |
| [WezTerm](https://wezterm.org) | The exact tab or split (via the wezterm CLI) |
| [kitty](https://sw.kovidgoyal.net/kitty/) | The exact tab or split, with `allow_remote_control yes` and `listen_on unix:/tmp/kitty` in kitty.conf (via kitten). Without them, brings kitty to the front |
| tmux, inside any of the above | The exact tmux window and pane, then that terminal's tab. If no terminal shows that tmux session, the last-used one switches to it |
| Anything else (VS Code, …) | Brings the app to the front |

You can replace this with your own command per agent (see [Settings](settings.md)).
