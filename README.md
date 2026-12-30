<h1 align="center"><img src="docs/media/icon.png" alt="" width="72"><br>Dot Buddy</h1>

<p align="center"><b>A pixel pet for your Mac that tells you when Claude Code or Codex is done, and takes you to that tab.</b></p>

<p align="center">English | <a href="README.ko.md">한국어</a> · <a href="https://dot-buddy.github.io/characters/">Characters</a> · <a href="https://dot-buddy.github.io/draw/">Draw your own</a></p>

<!--
docs/media/jump.gif (jump.ko.gif) is drawn offscreen with the app's own sprites and bubbles: `bin/DotBuddy --demo-gif docs/media/jump.gif jump`, DOTBUDDY_LANG=ko for the Korean one.
docs/media/demo.gif is a real screen recording (one English take, used by both READMEs; macOS screencapture, then ffmpeg to GIF).
docs/media/handover.gif is drawn the same way: `bin/DotBuddy --demo-gif docs/media/handover.gif handover`.
-->
<p align="center">
  <img src="docs/media/jump.gif" alt="You are in a browser while a session runs in another terminal tab. The pet on the terminal says the fix-login session is done, you click its bubble, and that tab comes to the front" width="720">
</p>

```bash
brew install --cask doldoldol21/tap/dot-buddy
```

macOS 13 or later, free and open source. The app isn't notarized by Apple, so macOS asks you to [allow it once](#first-launch).

When `/buddy` disappeared from Claude Code, I missed having something small keep me company while I worked. I also kept missing the terminal tab that had finished or was waiting on me. So I made a pet that lives on my desktop and does both.

## What you see

| State | When | What you see |
|---|---|---|
| Question | A session is waiting for your answer, or for your OK to run a tool | `?` bubble, the pet waves at you. Left unanswered for 45 seconds, it comes over to your cursor (even on another monitor) and calls you, up to 3 times |
| Done | A session finished and you haven't looked yet | "Done!" bubble with the session name, a ✓ badge with the count |
| Busy | At least one session is working | Laptop out, typing; small reactions to reads, edits, tests and commits |
| Many sessions | Several sessions running at once | It cheers you on (and remembers today's record) |
| Resting | Nothing is going on | Wanders, sits on edges, falls asleep |

One pet watches all your sessions and shows the most urgent one. Click it to mark everything as seen.

On a real desktop it looks like this:

<p align="center">
  <img src="docs/media/demo.gif" alt="On a real desktop: the pet types on a laptop on top of a terminal window while the session works, says the session is done when you switch to another window, and clicking the bubble brings back that exact terminal tab" width="720">
</p>

## What it does

- **Goes to the exact tab** in Terminal, iTerm2, Ghostty, WezTerm, kitty, cmux, pipden and tmux. Other apps, such as VS Code, come to the front ([details](docs/terminals.md)).
- **Leaves your setup alone.** It reads the session files Claude Code and Codex CLI already write. No hooks, no settings changed, nothing added to your agent's context.
- **Stays offline** unless you turn on the update check or open the list of community characters ([what it reads](docs/how-it-works.md)).
- **Lives on your windows.** It walks along their top edges, climbs them, sits, naps, and lands where you throw it.
- **Plays along** on a little xylophone, drum or keyboard now and then while you type. You can turn that off.

It follows Claude Code and Codex CLI with no setup. Gemini CLI, Cursor, opencode and Aider can join too: [docs/agents.md](docs/agents.md).

## Characters

<p align="center"><img src="docs/media/characters.gif" alt="The seven built-in characters: Pip, Dumpling, Acorn, Sprout, Cloud, Candle and Pebble" width="720"></p>

Seven come with the app, and there are [more to download](https://dot-buddy.github.io/characters/) from the menu. One picture is enough to make your own. [Draw it in your browser](https://dot-buddy.github.io/draw/) or in any pixel editor and drop the PNG on the pet; the app makes it walk, jump and sleep ([the details](CHARACTERS.md)).

Pick another character and the two change shifts:

<p align="center">
  <img src="docs/media/handover.gif" alt="Pip works on a laptop on top of a window. Sprout pops up beside it, they high-five, Pip jumps off the window, and Sprout takes over the laptop" width="480">
</p>

## Install

```bash
brew install --cask doldoldol21/tap/dot-buddy
```

Then give Claude Code or Codex something to do. Right-click the pet for settings.

You can also [install without Homebrew or build it yourself](docs/install.md); it's plain Swift with no dependencies and builds in about a minute. The same page covers updating and removing it.

### First launch

Release builds are signed with our own certificate but **not notarized** by Apple, so macOS blocks the first launch of an app that came from Homebrew or a browser:

1. Open the app once. macOS says it can't verify it; click **Done**.
2. Open **System Settings → Privacy & Security**, scroll to **Security**, and click **Open Anyway** next to "Dot Buddy". The button shows up for about an hour after you tried to open the app.
3. Confirm with your login password.

You do this once. Every release has the same signature, so macOS keeps your approval when Homebrew upgrades the app.

On macOS 14 and earlier, Control-click the app and choose **Open** instead. If you'd rather not bypass Gatekeeper, build from source; locally built apps aren't quarantined.

## How it's made

I wrote almost none of the Swift by hand. Claude Code did, while I tried each build and said what felt off. The characters are pixel grids in the source, not generated images. If something feels off to you too, [tell me](https://github.com/dot-buddy/dot-buddy/issues).

## Contributing

Bug reports, characters you drew yourself and setups for more agents are welcome. Please read [what Dot Buddy is for](CONTRIBUTING.md#what-dot-buddy-is-for) before you start on a feature, and report security problems privately ([SECURITY.md](SECURITY.md)).

Thank you to everyone who has helped:

<!-- contributors:start -->
<p><b>Code</b></p>
<table><tr><td align="center"><a href="https://github.com/doldoldol21"><img src="https://github.com/doldoldol21.png?size=96" width="48" height="48" alt="doldoldol21"><br><sub>doldoldol21</sub></a></td></tr></table>

<p><b>Characters</b></p>
<table><tr><td align="center"><a href="https://github.com/doldoldol21"><img src="https://github.com/doldoldol21.png?size=96" width="48" height="48" alt="doldoldol21"><br><sub>doldoldol21</sub></a></td><td align="center"><a href="https://github.com/GaneshUbale"><img src="https://github.com/GaneshUbale.png?size=96" width="48" height="48" alt="GaneshUbale"><br><sub>GaneshUbale</sub></a></td></tr></table>
<!-- contributors:end -->

## More

[Settings and troubleshooting](docs/settings.md) · [Events](EVENTS.md) · [Claude Code notifications without an app](docs/guides/claude-code-notifications.md) · [A visit from your own app's character](docs/visits.md) · [pipden, a terminal from the same desk](https://dot-buddy.github.io/pipden/)

If Dot Buddy saves you some tab-switching, you can [sponsor it](https://github.com/sponsors/doldoldol21). Monthly sponsors get a few characters of their own.

MIT, see [LICENSE](LICENSE). Forks are welcome; if you publish one, please give it its own name and icon. The fonts, [Galmuri](https://github.com/quiple/galmuri) and [Neo둥근모](https://github.com/neodgm/neodgm), are under the SIL Open Font License 1.1, and a few behaviors were inspired by [OpenPets](https://github.com/alterhq/openpets) ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)). Dot Buddy is not affiliated with Anthropic or OpenAI.
