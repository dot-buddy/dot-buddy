# How it works, and what it reads

English | [한국어](how-it-works.ko.md)

Dot Buddy reads Claude Code's own session files instead of installing hooks:

- `~/.claude/sessions/*.json` gives each running session's status (`busy`, `idle`, or `waiting` with what it waits for, such as a permission prompt), name and process ID. It honors `CLAUDE_CONFIG_DIR`.
- A session whose process is gone drops off. A session idle for 20 minutes counts as resting.
- To notice a pending question, it reads the last 64 KB of that session's transcript and looks for an unanswered `AskUserQuestion`.
- While a session is working, it follows new lines appended to the transcript and reacts to tool use (reading, editing, testing, committing, subagents, errors). It never reads the earlier history. Set Chattiness to Off to stop this.

Codex CLI sessions are read the same way, without hooks:

- The transcripts under `~/.codex/sessions/` that a running `codex` process holds open are the open sessions. It reads their first line (folder, kind of session) and the turn and tool-call markers, starting near the end. It honors `CODEX_HOME`. Titles come from `~/.codex/session_index.jsonl`.
- To know which tab shows which session, it reads the log each `codex` in a terminal keeps open (`~/.codex/log/tui/`) and keeps only the times answers were drawn, not their text.
- While a tool call is open, it asks Codex's background server over its local socket whether that session waits for you. It asks for the status only, and never answers, resumes or changes a session.
- New lines of a working session's transcript are followed for reactions, as above.

Other agents report their state through the CLI that ships inside the app (see [Other agents](agents.md)).

## Privacy

- **Read-only.** It never writes to `~/.claude` or `~/.codex`, never edits hooks, settings, `CLAUDE.md` or MCP config, and never adds anything to your agent's context.
- **No network unless you allow updates.** On first launch it asks whether to check for updates. If you say yes, it looks at this repo's latest release on github.com every 6 hours and sends nothing but its version (User-Agent). If you installed characters from **More Characters…**, the same check reads the community list and downloads any of them that changed there. Otherwise it never connects anywhere, except when you open **More Characters…**, which reads the community list from [dot-buddy/characters](https://github.com/dot-buddy/characters). `build.sh` downloads the fonts at build time.
- **What shows on screen.** Bubbles show session names and terminal tab titles, never file paths, commands or your questions. If you share your screen, those names are visible; set Chattiness to Off or quit the app before presenting.
- **Your typing stays yours.** To play along, it asks macOS how many keys have been pressed so far. That number doesn't say which keys, needs no permission, and isn't saved or sent. It doesn't play in password fields.
- Its own files live in `~/Library/Application Support/DotBuddy/` (characters, `tools.json`, state files written by `--report`).
