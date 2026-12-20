<img src="docs/star.png" alt="" width="68" align="left">

# EZ Player Rankings

A standalone addon for **World of Warcraft Forever**. Give players a private rating from 1 to 5 stars and see it beside their name in chat and on their tooltip.

[Download on CurseForge](https://www.curseforge.com/wow/addons/ez-player-rankings)

## Rate a player

1. Right-click a player's name in chat or their unit frame.
2. Open **Rate player** and choose a score.
3. Reopen the menu to change the score or select **Clear rating**.

A rating appears as a number and one star, like **4★**. Unrated players have no badge. Type `/ezpr` to preview the scale.

The addon remembers who you clicked even if you change targets before selecting a score. Ratings are shared across your characters on the same WoW account and stay on your computer.

## Installation

Install through CurseForge, or extract the CurseForge ZIP into `_forever_/Interface/AddOns/`. For a manual install from source, copy `ChatStars.toc` and `ChatStars.lua` into a folder named `ChatStars` under `AddOns`.

Keep the folder name `ChatStars` so WoW can load your existing ratings. No other addons are required.

## Publishing

[GitHub Actions](https://github.com/kolefield/EZPlayerRankings/actions/workflows/curseforge.yml) asks CurseForge to package the latest commit on each push to `main`. Untagged builds are Alphas. Pushing a version tag such as `1.1.2` on the desired commit creates a Release. Tags containing `-beta` or `-alpha` select those channels.

CurseForge fills in the version in `ChatStars.toc` and uses `.pkgmeta` to keep the installation folder named `ChatStars`. A successful workflow means CurseForge accepted the request. Check the [Files page](https://www.curseforge.com/wow/addons/ez-player-rankings/files) for published builds.
