-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Xion lift's plain values (world/xionlift/lift.lua and engine.lua read them). Every value of the game is read in
-- SB's cooked data of build 26123051 (CUE4Parse dumps of the paks, 2026-11-30) or in Ghidra, as each comment says.
-- Units: cm, degrees, seconds. UE's yaw grows from +X toward +Y.
local D={}
-- The two maps, as core/unreal.lua's map_of gives them: SB's Xion (E04) holds the top end, SBO Xion
-- (world/maps/sboxion/data.lua's MAP) the bottom end.
D.TOP_MAP='/game/art/bg/worldmap/level_p/e04'
D.BOTTOM_MAP='/game/sbo_world/xion_p'
-- SB's own cabin of the Great Desert end of the Xion lift: two Blueprints with parent Actor, no function and no
-- variable, placed in E05_SubLevel_x1_y3_Architecture_A_01 as BP_WLB10_LiftBody_2 and BP_WLB10_LiftDoor_2 (root yaw 0
-- for both). Body: cage 001_F_SM and back gate 001_I_SM (scale 1.25) at (0.51, 0.03, -220.66), floor 004_B_SM at Z
-- -162.08 and roof at 157.51, hook 006_C_SM, eight lamps 024_A_SM, two lamps 026_A_SM, two signs 049_A_SM. Door: the
-- front gate 001_I_SM at (-91.17, -3.21, -83.74), yaw -88.26, scale 1.25, and two signs 049_B_SM. Every component is
-- BlockAll (WorldStatic) with the default mobility (Static for a StaticMeshComponent): engine.lua sets them Movable.
D.BODY='/Game/GameDesign/Level/BluePrintActor/WasteLandB/BP_WLB10_LiftBody'
D.DOOR='/Game/GameDesign/Level/BluePrintActor/WasteLandB/BP_WLB10_LiftDoor'
D.GATE_MESH='/Game/Art/BG/Actor/Deco/Lift/001_I_SM.001_I_SM'
-- The door's root from the body's, in the body's frame: (-29468.613, -31183.213, -19431.242) minus
-- (-29564.568, -31186.459, -19514.562) in the desert level.
D.DOOR_AT={X=95.955,Y=3.246,Z=83.32}
-- The cable over the cabin, Xion's own (E04_Area04_Architecture_A_01: Deco/TowerCrane/001_L_SM at Z 778.7 over the
-- cage, yaw the cage's - 180, scale (0.9702, 0.7101, 0.6949)), taken into the body's frame (cage yaw -88.26).
D.CABLE='/Game/Art/BG/Actor/Deco/TowerCrane/001_L_SM.001_L_SM'
D.CABLE_AT={X=1.16,Y=-6.02,Z=558.0}
D.CABLE_YAW=91.74
D.CABLE_SCALE={X=0.9702061,Y=0.71008676,Z=0.69488984}
-- The floor's top under the body's root: the floor 004_B_SM at -162.08, 3.3 thick above its pivot. A lift's root is
-- then EVE's feet + FLOOR. The cage is about 278 x 284 x 366 cm: the open side is the body's +X (the door's gate).
D.FLOOR=158.8
-- Reach: EVE's actor within REACH of the root along the body's X and Y, and its Z from the floor top up to RISE.
D.REACH,D.RISE=120,300
-- The cabin's footprint for the zone trigger check: a circle of this radius round the root, from the floor top to
-- the roof (366 cm). SB's own triggers stay clear of it.
D.FOOTPRINT,D.TALL=200,366
-- Spawn within NEAR of EVE, removed past FAR (one piece a 250 ms pass: Matrix 13's breakables measured one spawn at
-- 8 to 13 ms).
D.NEAR,D.FAR=15000,20000
-- The rides, as SB's sequences move Xion's own cabin (keys {seconds, cm}).
-- MV_Xion04_OutsideLift_GoingDown_Enter_Main1: the gate 001_E_SM477 drops from Z -850.9 to -1075.1, the cabin's
-- pieces go down 213.7 cm (004_B_SM94 from -693.0 to -906.8).
D.GATE_DROP={{0,0},{0.63,-6.2},{2.0,-128.7},{2.73,-224.2}}
D.CAB_DOWN={{4.27,0},{4.93,-21.6},{5.43,-80.8},{6.07,-213.8}}
-- MV_Xion04_OutsideLift_GoingUp_Leave_Main2, the arrival at the top after the ride up: the gate rises from -1072.0
-- at 2.83 s to -905.0 at 4.33 s and -850.9 at 5.0 s. Here from the dropped gate, after ARRIVE_WAIT.
D.ARRIVE_WAIT=2.83
D.GATE_RISE={{0,-224.2},{1.5,-54.1},{2.17,0}}
-- GoingDown_Enter_Master: SB's black from 8.067 to 9.067 s, its zone warp at 9.067 s.
D.DOWN_BLACK,D.DOWN_GO=8.067,9.067
-- GoingUp_Enter_Master: its black from 9.167 s, the way out at 10.667 s.
D.UP_BLACK,D.UP_GO=9.167,10.667
-- The black over the top arrival after SB's reload: full at once, held this long, then fading.
D.TOP_BLACK=3
-- Seconds to wait for the map change after the warp was asked, and for the reload after the way out.
D.WARP_WAIT,D.RELOAD_WAIT=20,40
-- The way back when SBO Xion refuses: the cabin back over 1.8 s, then the gate up over 2.17 s.
D.BACK_CAB=1.8
-- SB's sounds of the lift (SoundWave, stereo, SoundClass CinemaSound: played 2D), at their times in the sequences.
local SOUND='/Game/Sound/LevelSeq/E04/Xion_Lift/MV_Xion04_OutsideLift_GoingUp_Leave/'
local function wave(dir,name) return dir..name..'.'..name end
D.DOWN_SOUNDS={{0.067,wave(SOUND,'MV_Xion04_OutsideLift_GoingDown_Enter_1')},
    {2.133,wave(SOUND,'MV_Xion04_OutsideLift_GoingDown_Enter_2')},
    {4.283,wave(SOUND,'MV_Xion04_OutsideLift_GoingDown_Enter_3')},
    {4.283,wave(SOUND,'MV_Xion04_OutsideLift_GoingDown_Enter_4')}}
D.UP_SOUNDS={{0.767,wave('/Game/Sound/LevelSeq/E05/','MV_Xion04_OutsideLift_GoingUp_Enter_Master_door')},
    {4.333,wave('/Game/Sound/LevelSeq/E05/','MV_Xion04_OutsideLift_GoingUp_Enter_Master_lift')}}
-- ASBZoneTriggerActor (build 26123051): TriggerAlias, an FName at +0x2f4 (property record 0x145f53240), BoxExtent, a
-- vector at +0x330 (record 0x145f52ea0), the box round the actor's root in its own yaw.
D.TRIGGER_CLASS,D.TRIGGER_NAME='/Script/SB.SBZoneTriggerActor','SBZoneTriggerActor'
-- Every path the lift shows or plays, for the keep (core/keep.lua) to load ahead.
D.KEEP={D.BODY..'.BP_WLB10_LiftBody',D.DOOR..'.BP_WLB10_LiftDoor',D.CABLE}
for _,s in ipairs(D.DOWN_SOUNDS) do D.KEEP[#D.KEEP+1]=s[2] end
for _,s in ipairs(D.UP_SOUNDS) do D.KEEP[#D.KEEP+1]=s[2] end
return D
