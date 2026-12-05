// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// SBORealmBuild: an editor module of the realm pak's work project. The AnimBP it wires never references it.
using UnrealBuildTool;

public class SBORealmBuild : ModuleRules
{
	public SBORealmBuild(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PrivateDependencyModuleNames.AddRange(new string[] {
			"Core", "CoreUObject", "Engine", "UnrealEd", "BlueprintGraph", "AnimGraph", "AnimGraphRuntime",
			"KawaiiPhysics" }); // The KawaiiPhysics plugin in the work project only (tools/realm/README.md).
	}
}
