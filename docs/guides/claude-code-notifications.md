# How to get Claude Code notifications on a Mac

English | [한국어](claude-code-notifications.ko.md)

**Get a macOS notification when Claude Code finishes or stops to ask for your OK. It takes one paste into a settings file.**

This helps if you have ever come back from another window to find Claude stopped at “Can I run this command?”

- One session at a time: [the hook](#paste-the-hook) is all you need.
- Several at once: read on to [knowing which session it was](#if-you-run-several-sessions).

## Terminals that already notify you

Claude Code has notifications built in, but what you get depends on the terminal.

| Terminal | Out of the box |
|---|---|
| Ghostty, kitty | A macOS notification |
| iTerm2 | A notification once you allow it: in Settings → Profiles → Terminal, turn on **Notification Center Alerts**, then **Filter Alerts** → **Send escape sequence-generated alerts** |
| Apple's Terminal | No macOS notification |
| VS Code's terminal, Warp and others | Nothing |

If yours stays quiet, use a hook. Hooks work the same in every terminal.

## Paste the hook

Open `~/.claude/settings.json` (create it if it isn't there) and add this:

```json
{
  "hooks": {
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "osascript -e 'on run a' -e 'display notification \"Waiting for you\" with title (item 1 of a) sound name \"Glass\"' -e 'end run' \"$(basename \"$CLAUDE_PROJECT_DIR\")\""
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "osascript -e 'on run a' -e 'display notification \"Done\" with title (item 1 of a)' -e 'end run' \"$(basename \"$CLAUDE_PROJECT_DIR\")\""
          }
        ]
      }
    ]
  }
}
```

- The title is the **folder name**, so you can tell which project it was.
- `Notification` fires when Claude is waiting for you: about six seconds into a permission prompt, or about a minute after an answer, if you haven't typed anything.
- `Stop` fires right away, each time Claude finishes an answer.
- If the file already has a `hooks` block, add `Notification` and `Stop` inside it instead of replacing it.

Type `/hooks` in Claude Code to check that they are there.

## If nothing shows up

**The usual cause is Script Editor.** Notifications from `osascript` are sent in Script Editor's name, and without permission they fail without an error.

1. Run this once in a terminal. It is fine if nothing appears yet.

   ```sh
   osascript -e 'display notification "test"'
   ```
2. In **System Settings → Notifications → Script Editor**, turn on **Allow Notifications**.
3. Run step 1 again and look for the notification.

Still nothing? Check whether a Focus is on. And if it is your terminal's built-in notification that goes missing inside tmux, `~/.tmux.conf` needs `set -g allow-passthrough on`.

## If there are too many

- **You don't want one after every answer:** remove the `Stop` part. `Notification` still tells you if you haven't come back about a minute after Claude finished.
- **You only want permission prompts:** remove `Stop`, and put `"matcher": "permission_prompt",` right above `"hooks"` inside `Notification`.

## If you run several sessions

With three or four sessions the notifications pile up, and clicking one doesn't take you to its terminal tab. That bothered us, so we made [Dot Buddy](../../README.md), a free, open-source pet that lives on your desktop.

![Dot Buddy types on a laptop on top of a terminal window while a session works, says when it is done, and a click on the bubble goes back to that terminal tab](../media/demo.gif)

- When a session finishes or asks something, a bubble shows **the session's name**.
- Click the bubble to go to **that terminal tab**. This works in Terminal, iTerm2, Ghostty, WezTerm, kitty, cmux and pipden. For other apps, such as VS Code, it brings the app to the front. A few terminals ask for a permission or a setting first ([the list](../../README.md#features)).
- If a question goes unanswered for 45 seconds, the pet walks over to your cursor.
- No hooks needed. It only reads the session files Claude Code already writes.

```sh
brew install --cask doldoldol21/tap/dot-buddy
```

It needs macOS 13 or later. The app isn't notarized by Apple, so you [allow it once](../../README.md#first-launch) the first time you open it.

## Sources

Checked against the Claude Code docs on December 24, 2026: [notification hooks](https://code.claude.com/docs/en/hooks-guide#get-notified-when-claude-needs-input), [terminal notifications](https://code.claude.com/docs/en/terminal-config#get-a-terminal-bell-or-notification) and [when each notification fires](https://code.claude.com/docs/en/hooks#notification). The first one also has commands for Linux and Windows.
