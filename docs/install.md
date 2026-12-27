# Installing, updating and removing Dot Buddy

English | [한국어](install.ko.md)

The short way, Homebrew, is in the [README](../README.md#install). Everything else is here.

## One line, without Homebrew

```bash
curl -fsSL https://raw.githubusercontent.com/dot-buddy/dot-buddy/main/install.sh | bash
```

It downloads the latest release, checks its signature and puts the app in `~/Applications`. Because the download doesn't go through a browser, macOS opens it right away, without the first-launch steps below. Run it again to update; `DOTBUDDY_CLI=1` also installs the command-line tools. Read [install.sh](../install.sh) first if you like; it's short.

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`). Nothing else.

```bash
git clone https://github.com/dot-buddy/dot-buddy.git
cd dot-buddy
./build.sh                 # builds for this Mac and installs ~/Applications/Dot Buddy.app
open ~/Applications/"Dot Buddy.app"
```

- `./build.sh --universal` builds one app for both Apple silicon and Intel Macs.
- `APP=/path/to/Dot\ Buddy.app ./build.sh` installs somewhere else; `FORCE=1` rebuilds even if nothing changed.
- The build downloads two pixel fonts (Galmuri and Neo둥근모, SIL OFL 1.1) and checks their checksums. Without network access it still builds and falls back to the system font.
- If `python3` is installed, the build also draws the high-res built-in characters. Without it you get smaller code-drawn versions.

## Download a release

Each [release](https://github.com/dot-buddy/dot-buddy/releases) has a universal `Dot-Buddy-<version>.zip`. Unzip it and move `Dot Buddy.app` to `~/Applications` or `/Applications`.

## Updates

Release builds update themselves. Turn on **Update Automatically** in the right-click menu (it's offered on first launch): every 6 hours the pet checks GitHub, and when a new version is out it downloads it, checks its Ed25519 signature and bundle, and swaps it in when no bubble or notice is on screen (about a second; after an hour of waiting it swaps anyway), then says hello from the new version. **Check for Updates…** does the same on demand and installs right away. The previous version goes to the Trash.

If you installed with Homebrew, `brew upgrade` works too. The two don't get in each other's way: Homebrew notices when the app has already updated itself.

Apps built from source never replace themselves; they just tell you a new version exists (`git pull && ./build.sh`).

## Uninstall

1. Right-click the pet and turn off **Launch at Login**, then choose **Quit**.
2. Delete the app: `brew uninstall --cask dot-buddy` if you used Homebrew (`--zap` also removes the files in step 3), otherwise drag `Dot Buddy.app` from `~/Applications` (or `/Applications`) to the Trash.
3. Remove what it keeps: your characters, session state and settings.

```sh
rm -rf ~/Library/Application\ Support/DotBuddy
defaults delete io.github.doldoldol21.dot-buddy
rm -f ~/.local/bin/dotbuddy ~/.local/bin/dotbuddy-hook   # only if you installed the command-line tools
```

Dot Buddy never edits Claude Code's settings or hooks, so there is nothing to undo there. If you hooked up another agent, remove the `dotbuddy-hook` lines you added to its config.
