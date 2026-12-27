# 설치, 업데이트, 지우기

[English](install.md) | 한국어

가장 쉬운 Homebrew 설치는 [README](../README.ko.md#설치)에 있어요. 나머지는 여기에 모았어요.

## Homebrew 없이 한 줄로

```bash
curl -fsSL https://raw.githubusercontent.com/dot-buddy/dot-buddy/main/install.sh | bash
```

최신 릴리스를 받아 서명을 확인하고 `~/Applications` 에 넣어요. 브라우저로 받은 게 아니라서 아래 '처음 열 때' 절차 없이 바로 열려요. 다시 돌리면 업데이트되고, `DOTBUDDY_CLI=1` 을 붙이면 명령줄 도구도 깔아요. 짧은 스크립트라 [install.sh](../install.sh) 를 먼저 읽어 봐도 돼요.

## 소스로 빌드하기

Xcode 명령줄 도구(`xcode-select --install`)만 있으면 돼요.

```bash
git clone https://github.com/dot-buddy/dot-buddy.git
cd dot-buddy
./build.sh                 # 이 맥에 맞게 빌드해서 ~/Applications/Dot Buddy.app 에 설치
open ~/Applications/"Dot Buddy.app"
```

- `./build.sh --universal` 은 Apple 실리콘과 Intel 맥에서 다 도는 앱을 만들어요.
- `APP=/경로/Dot\ Buddy.app ./build.sh` 로 다른 곳에 설치하고, `FORCE=1` 이면 바뀐 게 없어도 다시 빌드해요.
- 빌드할 때 도트 글꼴 두 가지(갈무리, Neo둥근모, SIL OFL 1.1)를 받아서 체크섬을 확인해요. 인터넷이 안 되면 시스템 글꼴로 빌드돼요.
- `python3` 가 있으면 고화질 기본 캐릭터도 그려 넣어요. 없으면 코드로 그린 작은 그림으로 나와요.

## 릴리스 받기

[릴리스](https://github.com/dot-buddy/dot-buddy/releases)마다 유니버설 `Dot-Buddy-<버전>.zip` 이 있어요. 압축을 풀고 `Dot Buddy.app` 을 `~/Applications` 나 `/Applications` 로 옮기세요.

## 업데이트

릴리스로 받은 앱은 스스로 업데이트해요. 오른쪽 클릭 메뉴의 **자동으로 업데이트**를 켜면(처음 켤 때도 물어봐요) 6시간마다 GitHub 를 보고, 새 업데이트가 있으면 받아서 Ed25519 서명과 앱 묶음을 확인한 뒤 말풍선이나 알림이 떠 있지 않을 때 바꿔 끼우고 다시 켜요(1초 남짓, 한 시간을 기다려도 계속 떠 있으면 그냥 바꿔요). **업데이트 확인…** 은 바로 확인하고, 새 버전이 있으면 바로 깔아요. 이전 버전은 휴지통으로 가요.

Homebrew 로 깔았으면 `brew upgrade` 로 업데이트해도 돼요. 앱이 먼저 스스로 업데이트했으면 Homebrew 가 알아보니 둘을 같이 써도 괜찮아요.

소스로 빌드한 앱은 스스로 바뀌지 않고 새 업데이트가 나왔다고만 알려 줘요(`git pull && ./build.sh`).

## 지우기

1. 펫을 오른쪽 클릭해 **로그인할 때 켜기**를 끄고 **종료**해요.
2. 앱을 지워요. Homebrew 로 깔았으면 `brew uninstall --cask dot-buddy`(`--zap` 을 붙이면 3번 파일까지 지워요), 아니면 `~/Applications`(또는 `/Applications`)의 `Dot Buddy.app` 을 휴지통으로 옮겨요.
3. 남은 것(내 캐릭터, 세션 상태, 설정)을 지워요.

```sh
rm -rf ~/Library/Application\ Support/DotBuddy
defaults delete io.github.doldoldol21.dot-buddy
rm -f ~/.local/bin/dotbuddy ~/.local/bin/dotbuddy-hook   # 명령줄 도구를 깔았을 때만
```

도트 친구는 Claude Code 설정이나 훅을 건드리지 않아서 거기서 되돌릴 건 없어요. 다른 에이전트를 연결했다면 그 설정에 넣은 `dotbuddy-hook` 줄을 지워요.
