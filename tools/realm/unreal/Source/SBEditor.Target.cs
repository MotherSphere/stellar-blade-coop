// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The editor target of the realm pak's work project (tools/realm/realm_pak_build.py): the engine's editor plus the
// SBORealmBuild module. No game target: the project is only cooked.
using UnrealBuildTool;

public class SBEditorTarget : TargetRules
{
	public SBEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.V2;
		ExtraModuleNames.Add("SBORealmBuild");
	}
}
