# Changelog

## [0.12.1](https://github.com/Project-Colony/stellar-blade-online/compare/v0.12.0...v0.12.1) (2026-11-28)


### Features

* the Online tab of the pause menu opens a page of its own, laid out like the game's Settings: host, find or join an online session, the settings, the guide and the bug report.

### Bug Fixes

* Esc on the Online page no longer crashes the game.
* the Nexus upload runs from the repository's new home, Project-Colony/stellar-blade-online.

## [0.12.0](https://github.com/Project-Colony/stellar-blade-online/compare/v0.11.0...v0.12.0) (2026-11-28)


### ⚠ BREAKING CHANGES

* the link protocol is now 29, so every player must update.

### Features

* Stellar Closet, an outfit menu for EVE that reads installed CNS outfit packs (`.dekcns.json`). F1 opens it. It has presets, favourites, colours, piece toggles and a preview camera.
* gun mode: third-person shooting with the rifle.
* the bike: ride it, park it and fetch it back at Xion for 500 betacrystal.
* day and night on open maps, in the hall lobbies and in Matrix XIII (the `daynight` setting).
* new online modes: race, score attack, photo hunt and fishing contest.
* the team shop sells team outfits for gold (`coop teamshop`).
* shared boss fights: every member can hit a shared boss. Its QTE goes to the member whose hit brought it down.
* shared story scenes (the `shared_story` setting).
* each zone catches up from the partner. The host's state wins.
* SBO's own UE4SS 4.0 package, installed with `install.py --ue4ss`.
* the SBO Xion test map gets open rooms, NPCs and a first district under the city. It needs the SBO Xion test pak, which is not in this zip.
* the release zip holds the game's own path (`SB/Binaries/Win64/ue4ss/Mods/StellarCoop/`): unzip it into the game folder.

## [0.11.0](https://github.com/MotherSphere/stellar-blade-coop/compare/v0.10.0...v0.11.0) (2026-11-15)


### ⚠ BREAKING CHANGES

* the link protocol is now 20, so every player must update.

### Features

* add the SBO lobby, match lobbies and the PvP test ([2392e5e](https://github.com/MotherSphere/stellar-blade-coop/commit/2392e5e0a4eff8c4d81d1149915fa879711b936a))

## [0.10.0](https://github.com/MotherSphere/stellar-blade-coop/compare/v0.9.0...v0.10.0) (2026-11-15)


### ⚠ BREAKING CHANGES

* **license:** versions after 0.9.0 are under the SBO License 1.0 or any later version; 0.9.0 and earlier stay under GPL-3.0-or-later.

### Features

* **native:** give the DLL a version resource with the release and license ([dd64439](https://github.com/MotherSphere/stellar-blade-coop/commit/dd644392da5628ef4ce0319dc300ab11369b0884))
* rebuild the story dump from a functional spec ([67dbd64](https://github.com/MotherSphere/stellar-blade-coop/commit/67dbd64c765a772f8a7945d534ac87e194a3786c))


### Miscellaneous Chores

* **license:** move Stellar Blade Online to the SBO License 1.0 ([2308cc3](https://github.com/MotherSphere/stellar-blade-coop/commit/2308cc30ac4d107f7655c2becbaa6434e2886b70))

## [0.9.0](https://github.com/MotherSphere/stellar-blade-coop/compare/v0.8.0...v0.9.0) (2026-11-09)

Both players need 0.9.0 and Stellar Blade's Steam build 26123051.

Game update
- Steam's update of Stellar Blade on 2026-11-05 (build 26123051, the Bayonetta collaboration) moved every address the
  mod reads in the game. This version is ported to that build and does not run on the old build 24463856.
- 0.8.0 does not run on the new build: its native part turns itself off (`coop status` shows `engine=off`), so the
  partner's movements, shared fights, shared quests and the co-op saves stop working.
- The link protocol stays 19. A player on 0.8.0 can still join a 0.9.0 session, but with the native part off, so
  both players should update.
- Checked on one PC on 2026-11-09: the native part starts on the new build, the co-op saves switch on and load, and
  every table row the mod adds goes in with none refused. It has not been played between two PCs on this build yet.

Documentation
- The README and the guides are split into one page per subject, with an index in docs/README.md and the technical
  pages under docs/internals/.

Report problems on the Discord with coop-report.txt, coop-link.log and UE4SS.log.


## [0.8.0](https://github.com/MotherSphere/stellar-blade-coop/compare/v0.7.5...v0.8.0) (2026-11-03)


### Features

* **debug:** add coop near to list the zone objects around EVE ([51acd4d](https://github.com/MotherSphere/stellar-blade-coop/commit/51acd4dc39da18699651c35e40d3f9f0344748db))
* **mxiii:** add five Matrix 11 Naytibas to zone 2 ([c8894fd](https://github.com/MotherSphere/stellar-blade-coop/commit/c8894fddc4d64eea998d141d36d032f6666dd2ed))
* **mxiii:** add the 25 records to the Data Bank ([05da12b](https://github.com/MotherSphere/stellar-blade-coop/commit/05da12ba498e1fbf655799554cb64cbfa332fc57))
* **mxiii:** add the final pass loot of zones 1, 3 and 4 ([b1504a9](https://github.com/MotherSphere/stellar-blade-coop/commit/b1504a9cd77cd07853be656b80add27cd43adacd))
* **mxiii:** add two hidden zone 0 pickups ([cf0c82d](https://github.com/MotherSphere/stellar-blade-coop/commit/cf0c82d9695a66786766a04b25404075bacea529))
* **mxiii:** give Mila a body at the shelf recess and the drive room ([9672873](https://github.com/MotherSphere/stellar-blade-coop/commit/9672873b4bf9b174ec97aeb800cb360b98bcbbc5))
* **mxiii:** hold the fans still until their levers after the Lion ([16bbfdd](https://github.com/MotherSphere/stellar-blade-coop/commit/16bbfdd706f43fa796bd2748f6f88d2385461c41))
* **mxiii:** let coop mxiii mila pick Mila's pose and scale ([c43934b](https://github.com/MotherSphere/stellar-blade-coop/commit/c43934b50bae53cb715df0928691508c3b2326fa))
* **mxiii:** lift the Z2P07 grille, move lever 434 to a wall switch, add an R16 exit ledge ([7aa9f6b](https://github.com/MotherSphere/stellar-blade-coop/commit/7aa9f6b476ea84f9dd9416634f370b4045e10ba3))
* **mxiii:** play the zone talks in game ([8f25c5c](https://github.com/MotherSphere/stellar-blade-coop/commit/8f25c5cbc8a926c5df34c3726f576dc204470cea))
* **mxiii:** spawn real breakable boxes and barrels ([4bf81c1](https://github.com/MotherSphere/stellar-blade-coop/commit/4bf81c1122cf3afbcfca6b955daa5849e22a912c))
* **story:** play Matrix XIII zone talks in the game's subtitle box ([e230450](https://github.com/MotherSphere/stellar-blade-coop/commit/e230450e81c1cdacdba871ecba417c172acbecec))


### Bug Fixes

* **ghost:** name every mesh with no skeleton in the build line ([f8d4202](https://github.com/MotherSphere/stellar-blade-coop/commit/f8d420290423b605cae99a73490abb0de5c5a9c4))
* **mxiii:** check what a held address holds for Mila and the fans ([1503ba9](https://github.com/MotherSphere/stellar-blade-coop/commit/1503ba9df7774a6f14c371bd9c8d18e5df15c4c8))
* **mxiii:** clear the memorysticks' reward, order the board, refill a reloaded table ([022e4f5](https://github.com/MotherSphere/stellar-blade-coop/commit/022e4f5c5d62aae6a3a5f9cd5be63182ac5684b9))
* **mxiii:** enable the fan levers when the fallback Lion dies ([3e6b625](https://github.com/MotherSphere/stellar-blade-coop/commit/3e6b625e8a1d16e4516dc183081d6df718577f49))
* **mxiii:** find ladder meshes and box classes again in each world ([83e03ee](https://github.com/MotherSphere/stellar-blade-coop/commit/83e03ee52881209f601e128c54adde8f461a21ed))
* **mxiii:** have Noa come home with Yohan on the 18:40 ([ca73967](https://github.com/MotherSphere/stellar-blade-coop/commit/ca73967a5b6bd5c5be938a24d394cf34474a18a5))
* **mxiii:** hold the zone talks to their room, their save and solo play ([401a1b4](https://github.com/MotherSphere/stellar-blade-coop/commit/401a1b438596f64f36cb7e6f846e9968aa54d2ed))
* **mxiii:** pass inFastUpdate to SetActorEnableCollision on break proxies ([f2bfdd1](https://github.com/MotherSphere/stellar-blade-coop/commit/f2bfdd19f2607ba441bd6c36df287619b8ca4027))
* **mxiii:** regenerate the rows after the 18:40 title ([20e3a28](https://github.com/MotherSphere/stellar-blade-coop/commit/20e3a28da5078d6a8b766708449ea0f156d63c0b))
* stop reading game objects kept across a map change ([f922838](https://github.com/MotherSphere/stellar-blade-coop/commit/f922838519ce8cc12d9aebad54c7887edeb1bf7f))
