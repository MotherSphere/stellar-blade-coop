// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// What Python cannot do in Unreal 4.26: place AnimGraph nodes, link their pins and set a factory's skeleton.
// tools/realm/realm_pak_build.py calls it as unreal.SBORealmBuildLibrary inside the headless editor.
#pragma once

#include "CoreMinimal.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "SBORealmBuild.generated.h"

class UAnimBlueprint;
class UAnimSequenceBase;
class UBlendSpaceBase;
class UCurveFloat;
class UFactory;
class USkeleton;

UCLASS()
class USBORealmBuildLibrary : public UBlueprintFunctionLibrary
{
	GENERATED_BODY()

public:
	// A 2D blend space factory set to Skeleton: its TargetSkeleton is not visible to Python.
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static UFactory* BlendSpaceFactory(USkeleton* Skeleton);

	// The same for a 1D blend space.
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static UFactory* OneAxisBlendSpaceFactory(USkeleton* Skeleton);

	// The same for an anim sequence (an empty stand-in at an SB path).
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static UFactory* SequenceFactory(USkeleton* Skeleton);

	// A float curve factory (an empty stand-in of an SB curve).
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static UFactory* CurveFloatFactory();

	// The realm AnimBP's graph on a new AnimBP (DESIGN 10.3), then compiled:
	// - member variables Speed, Direction (float), Mode, JumpKind (byte), Sprint, Battle, LockOn, Rifle, EvePonytail
	//   (bool), written by the mod at run time;
	// - a state machine Move: Ground (Peaceful, X Speed and Y Direction, or Battle, X Speed, by Battle), Jump
	//   (JumpStart), DoubleJump (JumpDouble), Fall (Fall, looped), Land (Land). Ground to Jump when JumpKind is 1,
	//   Ground to Fall when Mode is 1 (in the air), Fall to Jump when JumpKind is 1 (Mode reaches the body before
	//   the jump record, which waits the draw delay), Jump or Fall to DoubleJump when JumpKind is 2, Jump and DoubleJump
	//   to Fall at their clip's end, Fall to Land when Mode is not 1, Land to Ground at its clip's end;
	// - its pose through the montage slot DefaultSlot, cached; the cache through UpperSlot layered from Bip001-Spine1,
	//   Bip001-Prop1 and Bip001-Prop2 (depth 1, SB's own upper-body filter) over the cache;
	// - SB's 27 body spring bones in component space, then EVE's ponytail KawaiiPhysics node with SB's settings
	//   (PonytailRadius and PonytailLimitAngle: its two curves), on while EvePonytail, then the output pose.
	// Returns "" when it compiled without error, else what failed.
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static FString WireRealm(UAnimBlueprint* Blueprint, UBlendSpaceBase* Peaceful, UBlendSpaceBase* Battle,
		UAnimSequenceBase* JumpStart, UAnimSequenceBase* JumpDouble, UAnimSequenceBase* Fall, UAnimSequenceBase* Land,
		UCurveFloat* PonytailRadius, UCurveFloat* PonytailLimitAngle);
};
