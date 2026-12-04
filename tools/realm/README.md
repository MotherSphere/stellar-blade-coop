# Realm pak tools

The mod does not run these scripts. They build `zSBO_Realm_P`, the pak of the realm bodies' AnimBP, on your own PC.
Nothing they make goes into this repository: the pak is a build output.

## What the pak holds

One asset, `/Game/Mods/SBORealm/SBO_Realm_AnimBP` (class `SBO_Realm_AnimBP_C`), parent `AnimInstance`, on EVE's
skeleton `/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton`. The mod gives it to every realm body
(`online/mmo/bodies/build.lua`) and writes its variables each frame (`online/mmo/bodies/bodies_game.inc`).

- Variables: `Speed` and `Direction` (float), `Mode` and `JumpKind` (byte), `Sprint`, `Battle`, `LockOn`, `Rifle` and
  `EvePonytail` (bool).
- A state machine `Move`. Ground plays SB's `IdleRun_BS_Peaceful2D` (X `Speed`, Y `Direction`), or
  `IdleRun_BS_Battle` (X `Speed`) while `Battle`. Jump plays `Proto_Jump_Start`, DoubleJump `Proto_Jump_Double`, Fall
  `Proto_Fall` (looped), Land `Proto_Jump_End`. Ground goes to Jump when `JumpKind` is 1 and to Fall when `Mode` is 1
  (in the air). Fall goes to Jump when `JumpKind` is 1: `Mode` comes with each frame's slot, the jump record after
  the draw delay. Jump and Fall go to DoubleJump when `JumpKind` is 2. Jump and DoubleJump go to Fall at their clip's
  end. Fall goes to Land when `Mode` is no longer 1, Land back to Ground at its clip's end. Each transition blends in
  150 ms.
- The machine's pose goes through the montage slot `DefaultSlot` into a cached pose. A layered blend takes that cache
  as its base. Its upper layer is the cache through the montage slot `UpperSlot`, from `Bip001-Spine1`, `Bip001-Prop1`
  and `Bip001-Prop2` (depth 1, SB's own upper-body filter). The mod plays moves as dynamic montages in those two slots.
- SB's 27 body spring bones (breasts, hips, thighs, arms, legs, accessories) with the settings of SB's studio AnimBP
  `CH_P_EVE_01_AnimBP_Studio`, in component space, then the output pose.

Not in it yet: EVE's ponytail KawaiiPhysics node (`EvePonytail` waits for it: Unreal 4.26 has no KawaiiPhysics
plugin in this project), the lock-on, swim, glide, climb, aim and rifle states (those modes play Ground) and a root
lock node (only if the realm bodies' game test shows root motion).

The skeleton, the blend spaces and the clips are SB's. The cooked AnimBP names them by path, so the game loads its
own. Empty stand-ins at the same paths exist only in the work project; they are never cooked into the pak.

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

Nothing. Unreal 4.26's Python cannot place AnimGraph nodes or set a factory's skeleton. The editor module in
`unreal/Source/SBORealmBuild/` does both (`USBORealmBuildLibrary::WireRealm`, `BlendSpaceFactory`,
`OneAxisBlendSpaceFactory` and `SequenceFactory`). The script builds that module into the work project before it makes
the AnimBP. The pak never references the module.

## Ship

`python3 tools/install.py --zip --realm-pak "$SBO_REALM_OUT"` puts the three files into the release zip at
`SB/Content/Paks/~mods/SBORealm/`. `python3 tools/release.py <tag> --realm-pak "$SBO_REALM_OUT"` passes the folder to
that build.
