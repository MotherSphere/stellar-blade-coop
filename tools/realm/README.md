# Realm pak tools

The mod does not run these scripts. They build `zSBO_Realm_P`, the pak of the realm bodies' AnimBP, on your own PC.
Nothing they make goes into this repository: the pak is a build output.

## What the pak holds

One asset, `/Game/Mods/SBORealm/SBO_Realm_AnimBP` (class `SBO_Realm_AnimBP_C`), parent `AnimInstance`, on EVE's
skeleton `/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton`. Its AnimGraph:

- a float variable `Speed` (cm/s) feeds X of a blend space player of SB's
  `/Game/Art/Character/PC/CH_P_EVE_01/Animation/BlendSpace/IdleRun_BS_Peaceful2D` (its Speed axis runs from 0 to 800;
  Y stays 0);
- that pose goes through a Slot node `DefaultSlot`, the full-body slot for montages made at run time;
- then into the output pose.

The skeleton and the blend space are SB's. The cooked AnimBP names them by path, so the game loads its own. They are
never cooked into the pak. `online/mmo/bodies/spike.lua` (`coop realm spike`) loads the class from this pak.

## Build

```
SBO_REALM_OUT=<folder outside the repo> python3 -I tools/realm/realm_pak_build.py \
    --skeleton <folder with CH_P_EVE_01.uasset and CH_P_EVE_01_Skeleton.uasset> --retoc <retoc binary> \
    [--engine ~/UE_4.26]
```

It needs Unreal 4.26 built from source on Linux (the default `--engine` is `~/UE_4.26`), retoc with the game's Oodle
library in its folder and at least 6 GB of available memory. It stops when another Unreal editor runs. Every step
runs headless: no editor window opens.

`--skeleton` takes the stand-ins of EVE's mesh and skeleton that `tools/characters/unreal/import_cook.py` makes in its
project, under `Content/Art/Character/PC/CH_P_EVE_01/`.

`SBO_REALM_OUT` gets the work project `SB/`, the logs (`ubt.log`, `ue_asset.log`, `ue_cook.log`) and the three files
`zSBO_Realm_P.pak`, `.ucas` and `.utoc`. The steps are listed at the top of `realm_pak_build.py`.

## Install

```
python3 tools/install.py --realm-pak "$SBO_REALM_OUT"
```

It installs the mod, then copies the three pak files into `SB/Content/Paks/~mods/SBORealm/`, backing up the ones it
replaces. It refuses while Stellar Blade runs. `python3 tools/install.py --uninstall` removes them too.

## What no script here makes

Nothing. Unreal 4.26's Python cannot place AnimGraph nodes or set a blend space factory's skeleton. The editor module
in `unreal/Source/SBORealmBuild/` does both (`USBORealmBuildLibrary::WireSpike` and `BlendSpaceFactory`). The script
builds that module into the work project before it makes the AnimBP. The pak never references the module.
