# Settings and troubleshooting

English | [한국어](settings.ko.md)

## Settings

**Settings menu** (right-click the pet): Finished Today (a count, from the first one of the day), Sessions (what each one is doing; choose one to jump to it), Hide for a While, Character, Size, Wandering (how often it visits windows), Chattiness (Chatty, Normal, Quiet, Off), Font, Bubble Text size (separate from Size), Language, Turn Off Accessories, Play a Sound When Done (off by default), Check for Updates…, Update Automatically, Install Command-Line Tools, Launch at Login, Quit. When three or more sessions finish at once, they share one bubble ("4 done: api, web, docs…").

**`tools.json`** (`~/Library/Application Support/DotBuddy/tools.json`) customizes each agent. Changes apply on the next read, no restart needed. Keys are tool names as passed to `--report` (`claude` for Claude Code), and `*` applies to every tool.

```json
{
  "codex": {
    "label": "Codex",
    "fill": "#eef4ff", "askFill": "#fff0d8", "edge": "#3a4a6a", "titleColor": "#24304a",
    "done": ["Codex is done!"],
    "ask": ["Codex has a question"],
    "praise": ["{n} Codex sessions at once!"],
    "showLabel": true
  },
  "cursor": { "open": ["open", "-a", "Cursor"] }
}
```

| Key | Meaning |
|---|---|
| `label` | Name the pet uses for this agent |
| `fill`, `askFill`, `edge`, `titleColor` | Bubble colors (`#rrggbb`) |
| `done`, `ask` | Last line of a done or question bubble (one is picked at random) |
| `praise` | Lines for many sessions at once; `{n}` is the count |
| `showLabel` | Prefix bubble titles with the label |
| `open` | Command to run when you click this agent's bubble, as an argument array. Placeholders: `{pid}`, `{tty}`, `{id}`, `{tool}`, `{name}`, `{app}`. If it fails, the built-in behavior runs |

`open` commands run as you, without a shell. Bubbles raised by `--signal` never run them.

## Troubleshooting

| Problem | Try |
|---|---|
| The pet ignores my Claude Code sessions | Run `"$DOTBUDDY" --state`. If `sessions` is empty, check that `~/.claude/sessions/` has `.json` files while Claude Code runs. A recent Claude Code version is needed. |
| The pet ignores my Codex sessions | A session appears with its first message. Codex CLI 0.180 is the tested version. If you moved `CODEX_HOME` in your shell only, the app doesn't see it: run `launchctl setenv CODEX_HOME <folder>` and reopen the app. |
| Clicking a bubble doesn't switch tabs in Terminal, iTerm2 or Ghostty | Allow Dot Buddy under **System Settings → Privacy & Security → Automation**. |
| Clicking a bubble does nothing | The session's terminal isn't a regular app (for example an IDE-hosted agent). Add an `open` command in `tools.json`. |
| Bubble text uses the system font or shows boxes | The font download failed during the build. Rebuild with network access. |
| Characters look small and simple | `python3` wasn't found at build time. Install it and rebuild. |
| My character doesn't show up | Run `"$DOTBUDDY" --charas` to see what loaded. Check frame sizes against [CHARACTERS.md](../CHARACTERS.md). |
| "Dot Buddy can't be opened" | Follow [First launch](../README.md#first-launch), or install with the [one-line installer](install.md#one-line-without-homebrew), which avoids the prompt. |
| I want it gone | Quit from the menu, delete the app and `~/Library/Application Support/DotBuddy/`. Settings live in `defaults` under `io.github.doldoldol21.dot-buddy`. |
