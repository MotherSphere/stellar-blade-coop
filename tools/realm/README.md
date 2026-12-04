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
  `CH_P_EVE_01_AnimBP_Studio`, in component space.
- EVE's ponytail: one KawaiiPhysics node with the settings of that studio AnimBP's node (root bone `Ab-TL-HairB01`
  without `Ab-TL-HairB04`, 60 fps, dummy bone 10, forward axis -Y, wind on, gravity 0, its 21 capsules, its radius and
  limit angle curves `KPhysics_Dn_Cv01_2` and `KPhysics_Dn_Cv01`). It runs while `EvePonytail` is on (look 0). Then
  the output pose.

Not in it yet: the lock-on, swim, glide, climb, aim and rifle states (those modes play Ground) and a root
lock node (only if the realm bodies' game test shows root motion).

The skeleton, the blend spaces, the clips and the two curves are SB's. The cooked AnimBP names them by path, so the game
loads its own. Empty stand-ins at the same paths exist only in the work project; they are never cooked into the pak.
The ponytail node's struct is `/Script/KawaiiPhysics.AnimNode_KawaiiPhysics`, the KawaiiPhysics module compiled into
the game. The pak holds no plugin code.

## Build

```
SBO_REALM_OUT=<folder outside the repo> python3 -I tools/realm/realm_pak_build.py \
    --skeleton <folder with CH_P_EVE_01.uasset and CH_P_EVE_01_Skeleton.uasset> --retoc <retoc binary> \
    --kawaii <KawaiiPhysics clone> [--engine ~/UE_4.26]
```

It needs Unreal 4.26 built from source on Linux (the default `--engine` is `~/UE_4.26`), retoc with the game's Oodle
library in its folder and at least 6 GB of available memory. It stops when another Unreal editor runs. Every step
runs headless: no editor window opens.

`--skeleton` takes the stand-ins of EVE's mesh and skeleton that `tools/characters/unreal/import_cook.py` makes in its
project, under `Content/Art/Character/PC/CH_P_EVE_01/`.

`--kawaii` takes a clone of the KawaiiPhysics plugin (MIT, by pafuhana1213) at tag `20230830-v1.11.1`, outside this
repository. Nothing of the plugin goes into this repository or into the pak:

```
git clone https://github.com/pafuhana1213/KawaiiPhysics.git ~/.cache/sbo-mmo/kawaii/KawaiiPhysics
git -C ~/.cache/sbo-mmo/kawaii/KawaiiPhysics checkout 20230830-v1.11.1
```

The script refuses another version. Version 1.11.1 is the one whose node matches the game's: the game's
`AnimNode_KawaiiPhysics` has the `*CurveData` curves, `ResetBoneTransformWhenBoneNotFound`, the world collision fields
and `bEnable` on each limit (1.11.0 and later). It has no warm-up fields (1.13.0 and later). 1.12.0 has the same node
but adds a library for Unreal 5 anim node references. The game's node also has its own fields `EnterVehicleScale`,
`bEnabled`, `MasterMeshDataAsset`, `MasterMesh*Limits`, `ComponentSpaceLimitAngle` and `ComponentSpaceLimitAngleType`.
In EVE's node they hold the game's defaults (constructor `0x141749aa0`, build 26123051), with one exception: the
constructor leaves `bEnabled` at 0 (offset `0x544`). The game's node does nothing while it is 0 (`0x14174a300`,
`0x14174a3e0`). EVE's node has it on. The script copies the plugin into the work project with one field added,
`bEnabled` (default false), so the cook writes `bEnabled` true by name. It also replaces the 4
`SkeletalMesh->GetSkeleton()` calls of the plugin's edit mode (viewport drawing) with the `Skeleton` member, which is
what Unreal 4.26 has. The deprecated `*Curve_DEPRECATED` fields of the plugin are never written: they are null.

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
`OneAxisBlendSpaceFactory`, `SequenceFactory` and `CurveFloatFactory`). The script builds that module into the work
project before it makes the AnimBP. The pak never references the module.

## Ship

`python3 tools/install.py --zip --realm-pak "$SBO_REALM_OUT"` puts the three files into the release zip at
`SB/Content/Paks/~mods/SBORealm/`. `python3 tools/release.py <tag> --realm-pak "$SBO_REALM_OUT"` passes the folder to
that build.
