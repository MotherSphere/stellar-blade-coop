# SBO UE4SS

Stellar Blade Online runs inside UE4SS. Today players install UE4SS themselves:
[INSTALL.md](../../INSTALL.md#requirements) asks for the "Stellar Blade UE4SS 1.3" package from Nexus Mods (UE4SS v3.0.1
Beta, git `08a0733`). SBO UE4SS is the package meant to replace it. It is the official UE4SS v4.0.0 release with SBO's
build of `UE4SS.dll`, SBO's settings and the files of the player's Stellar Blade build. `python3 tools/install.py
--ue4ss` installs it. It stays an option until a game test confirms it. An install without `--ue4ss` writes no UE4SS
file. [Building](building.md#ue4ss) gives the commands of `tools/ue4ss.py` and `tools/ue4ss_build.py` and what
`install.py --ue4ss` backs up and removes.

## What the package holds

The paths are under the game's `SB/Binaries/Win64/`.

| Path | Source | License |
| --- | --- | --- |
| `ue4ss/UE4SS.dll` | SBO's build of UE4SS v4.0.0 with one patch (see [UE4SS.dll](#ue4ssdll)). `tools/ue4ss.py` checks its SHA-256. The release's `UE4SS.dll` is not shipped | MIT, Copyright (c) 2022 Narknon. A modified build of UE4SS |
| `dwmapi.dll`, `ue4ss/LICENSE`, `ue4ss/UE4SS_SDK_Backends/UE4SS.json`, `ue4ss/Mods/` | The UE4SS v4.0.0 release zip (https://github.com/UE4SS-RE/RE-UE4SS, tag `v4.0.0`, commit 30afe5ff, `UE4SS_v4.0.0.zip`). `tools/ue4ss.py` checks the zip's SHA-256. `Mods/mods.txt` loses the lines of the three mods left out. `install.py --ue4ss` writes it only where the player has none. The zip of `tools/ue4ss.py` leaves it out. Each mod the release's `mods.txt` turns on (BPML_GenericFunctions, BPModLoaderMod, ConsoleEnablerMod, Keybinds) gets an empty `enabled.txt`. ConsoleEnablerMod adds F10 and Tilde to the game's console keys: players type the `coop` commands in that console. The rest is unchanged | MIT, Copyright (c) 2022 Narknon |
| `ue4ss/UE4SS-settings.ini` | The release's settings file with SBO's values, kept in this repository at `ue4ss/UE4SS-settings.ini`. Its header lists what changed | MIT. The lines that start with `; SBO:` are SBO's. The `[EngineVersionOverride]` 4.26 setting comes from Rev-OG-UwU's SB-UE4SS |
| `ue4ss/UE4SS_Signatures/GNatives.lua`, `ue4ss/UE4SS_Signatures/GUObjectArray.lua`, `ue4ss/VTableLayout.ini` | The build's set. For build 26123051: Rev-OG-UwU's SB-UE4SS (https://github.com/Rev-OG-UwU/SB-UE4SS, commit a63c3f8e). The three files first appear in Chrisr0's RE-UE4SS (https://github.com/Chrisr0/RE-UE4SS, commit e6e59de9). Each file's header says what changed here | MIT, Copyright (c) 2022 Narknon |
| `ue4ss/MemberVariableLayout.ini` | The build's set. SBO's own file: each value was read in Ghidra | SBO License |
| `ue4ss/Mods/shared/UEHelpers/UEHelpers.lua` | The release's file with one change, kept in this repository at the same path: `GetPlayerController` and `GetWorld` keep the object they found while it stays valid, as UE4SS 3.x did. v4.0.0 searches for it on every call. Mods that call these every frame paid for that search every frame | MIT |
| `ue4ss/SBO-NOTICE`, `ue4ss/SBO-LICENSE` | This repository's `NOTICE` and `LICENSE` | |

The package leaves out:

- The release's CheatManagerEnablerMod, ConsoleCommandsMod and SplitScreenMod, with their lines in `Mods/mods.txt`.
  They change the game.
- `FText_Constructor.lua`. UE4SS v4.0.0 never reads it: `Signatures.cpp` loads a fixed list of script names and this
  one is not on it. With older UE4SS builds it is a known cause of games that do not start after a Stellar Blade
  update ([Troubleshooting](../players/troubleshooting.md#the-game-does-not-start-at-all-with-ue4ss-installed)).
- The fork's `backup_saves()`, C++ code that copies `StellarBladeSave00.sav` at every start. SBO's `UE4SS.dll` is built
  from the official v4.0.0 sources, which have no such code. Stellar Blade Online never touches the player's own saves.
- The 1.3 package's `MemberVariableLayout.ini`. Neither MIT repository has it. The set holds SBO's own file instead.

## UE4SS.dll

The package's `UE4SS.dll` is a modified build of UE4SS: the sources of tag `v4.0.0` (commit 30afe5ff) with one patch,
`ue4ss/patches/0001-fix-Lua-don-t-block-loading-threads-on-m_thread_actions_mutex-in-the-StaticConstructObject-hook.patch`.
The patch fixes the freeze of [UE4SS-RE/RE-UE4SS issue 1504](https://github.com/UE4SS-RE/RE-UE4SS/issues/1504). In
v4.0.0, `script_hook` holds `m_thread_actions_mutex` while the Lua callback of a `RegisterHook` on a Blueprint function
runs. When that callback calls `LoadAsset`, the game thread waits for the package. The async loading thread constructs
the package's objects. The `StaticConstructObject` hook made it wait for the same mutex. Neither thread moved again.
With the patch, the two `NotifyOnNewObject` containers get their own mutex. A loading thread takes only that one in the
hook and queues what it finds for the game thread. The patch's commit message gives the details.

`tools/ue4ss_build.py` also applies a second patch,
`ue4ss/patches/0002-fix-Lua-fall-back-to-ProcessEvent-when-the-EngineTick-hook-never-runs.patch`. The pinned DLL does
not have it yet. It answers a Nexus report from a player with DekCNS 3.0 on Windows. In 8 of 9 launches UE4SS 4.0 installed
its hook on `UGameEngine::Tick` (0x1441e28d0 on build 26123051). The game then never passed through it. Every
`ExecuteInGameThread` action waited for ever. The DNA loader of DekCNS 3.0 hooks the same function. Who breaks the hook
is not proven. With the patch, the first `ExecuteInGameThread` on EngineTick also starts a watch on
ProcessEvent. If UE4SS's EngineTick callback has still not run 20 s after the first ProcessEvent it sees, the queued
actions and the time delays move to ProcessEvent, the path of UE4SS 3.x. Actions queued later go there too. UE4SS logs one warning
with the 16 bytes at `GameEngine::Tick`. It logs the same 16 bytes once after its init. The two lines show whether
another module's jump replaced UE4SS's patch. Frame delays (`ExecuteInGameThreadAfterFrames`,
`LoopInGameThreadAfterFrames`) still need the EngineTick hook. When the hook runs, nothing changes.

Each patch file is `git format-patch` output of a commit on tag v4.0.0. The note below its `---` line says where SBO
uses it. `git am` leaves that note out of the commit. Applied to v4.0.0, patch 0001 alone gives the source tree
`874b6855`. Both patches in order give the tree `cb1ffa58`. `tools/ue4ss_build.py` applies them as commit `20d323ee` on
any PC. UE4SS compiles the short hash of the source commit into the DLL.

Git does not hold the DLL. It is 27,089,920 bytes. `tools/ue4ss.py` pins its SHA-256 in `DLL_SHA256`
(`791a90ea71c6ffb3743d34f8c1afb239c201984de177286b25ba853e5a1e876b`). It refuses a missing file or a file of other bytes
before it fetches the release zip. `install.py --ue4ss` stops the same way before the tests. This build was tested in
game with the package: no freeze with the gore mod installed, every mod starts, F10 opens the console. It was built by
hand in the work folder `~/.cache/sbo-ue4ss/ue4ss-build`, from commit `9a61a393`: a signed commit of the same tree
`874b6855`.

`python3 tools/ue4ss_build.py` builds the DLL on Linux ([Building](building.md#ue4ssdll) lists what it needs). It clones
the tag with its submodules, checks the commit, applies the patches with `git am`, checks the patched commit and builds
the `UE4SS` target in the `Game__Shipping__Win64` configuration of the official release. The pinned DLL came from the
same toolchain: clang-cl and lld-link of LLVM 23.1.5, CMake 4.5.1, Ninja 1.13.2, rustc 1.99.1 for
`x86_64-pc-windows-msvc`, the MSVC CRT 14.44.35220 and the Windows SDK 10.0.26100 from xwin.

A build with the tool does not give the pinned bytes. It has patch 0002, which the pin does not have. Its DLL holds
`20d323ee` where the pinned one holds `9a61a393`.
Its layout also depends on the absolute path of the work folder. The `patternsleuth` and `patternsleuth_scanner` crates
sit outside the Cargo workspace of `patternsleuth_bind`. So Cargo hashes their absolute path into the names of the Rust
symbols. A tool build in another folder with the same toolchain had the same size and the same strings as the pinned
DLL. Its `.rdata` was 32 bytes larger and most data sat at other addresses. Another toolchain version can give other
bytes too. `tools/ue4ss.py` refuses each of these files: a new pin means a new build to test in game.

The release builds its DLL with MSVC. SBO's build uses clang-cl, so its code differs from the release's even where the
sources match. It is 6.4 MB larger. It does not import `VCRUNTIME140_1.dll`. The package keeps the release's
`dwmapi.dll`: its sources come from `proxy_generator.exe`, a Windows program that the build would have to run.

## Settings

`ue4ss/UE4SS-settings.ini` sets every key that UE4SS v4.0.0 reads (`SettingsManager.cpp`), with the release's comments.
These values differ from the release file:

- `EnableHotReloadSystem = 1`, as in the 1.3 package. SBO's docs use Ctrl+R to reload the Lua mods.
- `EnableDebugKeyBindings = 0`. UE4SS reads this key. The release file lacks it.
- `MajorVersion = 4`, `MinorVersion = 26`, `DebugBuild = false` and `Stats = false` in `[EngineVersionOverride]`. With
  both version numbers set, UE4SS skips its engine version scan. The two numbers are Rev-OG-UwU's setting. On build
  26123051 the engine branch string at 0x145f536f8 reads `++UE4+Release-4.26`. FUObjectItem is 0x18 bytes there,
  with no stats field.
- `HookBeginPlay = 0`. With it on, the game can crash when EVE lets go of a movable crate.

The release's values stay for `bUseUObjectArrayCache = false` (on, it can cause stutter and crashes at startup), for the
three console keys (off) and for `FExecVTableOffsetInLocalPlayer = 0x28`, which Ghidra confirms on build 26123051.
`tests/tools/ue4ss_test.py` pins every key. At each load the mod still checks `HookBeginPlay` and
`bUseUObjectArrayCache` (`core/ue4ss_settings.lua`) and warns when either is on.

## Build sets

Each Stellar Blade build gets its own folder, `ue4ss/builds/<TimeDateStamp>-<SizeOfImage>/`, named after the game
executable's PE header in lower-case hex. These are the two values that `check_build()` pins in
`native/src/game/partner/engine.h`. Build 26123051's set is `ue4ss/builds/6ad8eff1-15fa3000/`. A set holds
`UE4SS_Signatures/GNatives.lua`, `UE4SS_Signatures/GUObjectArray.lua`, `VTableLayout.ini`, `MemberVariableLayout.ini`
and a `README.md`. The README gives each file's source and how it was checked. Every set shares the settings file.

`tools/ue4ss.py` and `install.py --ue4ss` read the header of the player's `SB-Win64-Shipping.exe` and take the set of
that name. A build with no set gets no file at all. The tool names the build it read and the builds SBO has files for,
then says that SBO waits for an update. The player's UE4SS stays as it was. Without the set's
`MemberVariableLayout.ini`, UE4SS v4.0.0 would add its delete listener at UE 4.26's offset 0xF0, past the end of the
game's FUObjectArray (its delete listeners are at 0x78 on build 26123051).

## Adding a build

The new set comes with the port of the native part to the new build ([Porting](porting.md#the-port-step-by-step)).
Every value in the set is a game fact: read it in Ghidra on the new build first.

1. Port step 2 runs `tools/port/find.py` on the new executable. After the native entries, it reports the three
   targets of `tools/port/ue4ss.json`: GNatives, GUObjectArray and the FText constructor. For each target found once
   it prints the text of a `UE4SS_Signatures/<name>.lua`. The script's pattern is the target's signature from
   `ue4ss.json`. find.py prints it only when it matches once in every section of the image, since UE4SS scans the
   whole image. A target that is `ambiguous` or `missing`, or whose signature needs more than a 4-byte read, gets the
   line `UE4SS_Signatures/<name>.lua: no script.` On build 26123051 the FText constructor's signature is the pattern
   of the 1.3 package's `FText_Constructor.lua`. Before port step 7, its line tells whether that file still finds
   the constructor on the new build.
2. Read each target in Ghidra on the new build. On build 26123051, GNatives (0x146f17900) is the table that
   ProcessLocalScriptFunction (FUN_142b79420) calls through with each opcode until opcode 4. GUObjectArray
   (0x146ddd240) is the global that the object pool's allocation (FUN_142b8bc20) writes. The FText constructor
   (FUN_142862fc0) builds an FText from an `FString&&`. Write the new addresses, what Ghidra shows and the new
   `build` into `ue4ss.json`, as port step 4 does for `signatures.json`. Port step 7 (`make_signatures.py`) then
   writes their signatures from the new build.
3. Run `find.py` again. Search each script's pattern in Ghidra: it must match once in the whole program.
4. Make `ue4ss/builds/<TimeDateStamp>-<SizeOfImage>/`. Each script's header gives both values. So does the line with
   which `make_signatures.py` refuses an executable that `engine.h` does not pin yet. Put the GNatives and
   GUObjectArray scripts into the set's `UE4SS_Signatures/`. These scripts are SBO's own work under the SBO License,
   as their header says. `FText_Constructor.lua` stays out: `tests/tools/ue4ss_test.py` fails on any file of that name
   under `ue4ss/`.
5. Copy `VTableLayout.ini` and `MemberVariableLayout.ini` from the previous set. Read every value again on the new
   build: the AActor and AGameModeBase slots, `ProcessEvent`, `UStruct::Link`, `UGameEngine::Tick` and the nine
   FUObjectArray offsets. The comments in both files name the function each value was read in. Write the new
   addresses there. The other structs keep the UE 4.26 layout built into UE4SS. On build 26123051 only
   FUObjectHashTables was read among them, in FUN_142ba30c0.
6. Read the game facts of the shared settings on the new build: the engine branch string, FUObjectItem's size
   (0x18 bytes means `Stats = false`) and the offset of ULocalPlayer's FExec vtable (0x28). If one of them differs,
   one settings file cannot serve both builds. `tools/ue4ss.py` then needs a change first. Otherwise add the set's
   name to `STATS_READ` in `tests/tools/ue4ss_test.py`.
7. Write the set's `README.md`, with a line for each file.
8. `ue4ss_test.py` checks the set of the build that `engine.h` pins, the new one after port step 5. Its Ghidra values
   are build 26123051's: the scripts' matches (0x142b8c4e3, 83 GNatives matches) and targets, `GHIDRA_VTABLE` and
   `FUOBJECTARRAY`. Write the new build's values there. Its header check expects the fork's MIT header, which a script
   from find.py does not have. `tests/tools/port_signatures_test.py` holds the three targets' addresses too.
9. Keep the old set. A player still on the old build gets its files. SBO's native part stays off there, since
   `check_build()` pins one build.
10. Run the tests:

    ```
    python3 tests/tools/port_signatures_test.py
    python3 tests/tools/ue4ss_test.py
    python3 -I tests/tools/modules_test.py
    python3 tools/install.py --dry-run --ue4ss
    ```

## Licenses

The files from the UE4SS release and from the two forks keep their MIT license. `UE4SS.dll` is a modified build of UE4SS
(see [UE4SS.dll](#ue4ssdll)). It stays under UE4SS's MIT license, as does the patch in `ue4ss/patches/`. The package
carries the release's `ue4ss/LICENSE`. NOTICE gives the MIT text and credits Rev-OG-UwU's and Chrisr0's repositories
under "UE4SS files for Stellar Blade". Each signature script and `VTableLayout.ini` keeps its own header.
`MemberVariableLayout.ini`, `tools/port/ue4ss.json` and the scripts that `find.py` writes are SBO's own work under the
SBO License. The mod's release zip holds none of the package's files. `ue4ss/SBO-NOTICE` and `ue4ss/SBO-LICENSE` put
this repository's NOTICE and LICENSE in the package.
