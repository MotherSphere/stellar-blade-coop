// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// What Python cannot do in Unreal 4.26: place AnimGraph nodes and link their pins. tools/realm/realm_pak_build.py
// calls it as unreal.SBORealmBuildLibrary.wire_spike inside the headless editor.
#pragma once

#include "CoreMinimal.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "SBORealmBuild.generated.h"

class UAnimBlueprint;
class UBlendSpaceBase;
class UFactory;
class USkeleton;

UCLASS()
class USBORealmBuildLibrary : public UBlueprintFunctionLibrary
{
	GENERATED_BODY()

public:
	// The spike's AnimGraph on a new AnimBP: a float member variable Speed feeds X of a blend space player of
	// BlendSpace (Y stays 0), its pose goes through a Slot node named Slot into the output pose. Then the AnimBP is
	// compiled. Returns "" when it compiled without error, else what failed.
	// A blend space factory set to Skeleton: its TargetSkeleton is not visible to Python.
	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static UFactory* BlendSpaceFactory(USkeleton* Skeleton);

	UFUNCTION(BlueprintCallable, Category = "SBO Realm")
	static FString WireSpike(UAnimBlueprint* Blueprint, UBlendSpaceBase* BlendSpace, FName Slot, FName Speed);
};
