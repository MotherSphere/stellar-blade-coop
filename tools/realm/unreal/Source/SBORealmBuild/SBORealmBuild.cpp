// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
#include "SBORealmBuild.h"

#include "AnimGraphNode_BlendSpacePlayer.h"
#include "AnimGraphNode_Root.h"
#include "AnimGraphNode_Slot.h"
#include "Animation/AnimBlueprint.h"
#include "Animation/BlendSpaceBase.h"
#include "EdGraph/EdGraph.h"
#include "Factories/BlendSpaceFactoryNew.h"
#include "EdGraphSchema_K2.h"
#include "K2Node_VariableGet.h"
#include "Kismet2/BlueprintEditorUtils.h"
#include "Kismet2/KismetEditorUtilities.h"
#include "Modules/ModuleManager.h"

IMPLEMENT_MODULE(FDefaultModuleImpl, SBORealmBuild)

namespace
{
// Links an output pin of From to an input pin of To through the graph's schema; false when a pin is missing or the
// schema refuses the link.
bool Link(UEdGraphNode* From, FName Out, UEdGraphNode* To, FName In)
{
	UEdGraphPin* A = From->FindPin(Out, EGPD_Output);
	UEdGraphPin* B = To->FindPin(In, EGPD_Input);
	return A && B && From->GetGraph()->GetSchema()->TryCreateConnection(A, B);
}
}

UFactory* USBORealmBuildLibrary::BlendSpaceFactory(USkeleton* Skeleton)
{
	UBlendSpaceFactoryNew* Factory = NewObject<UBlendSpaceFactoryNew>();
	Factory->TargetSkeleton = Skeleton;
	return Factory;
}

FString USBORealmBuildLibrary::WireSpike(UAnimBlueprint* Blueprint, UBlendSpaceBase* BlendSpace, FName Slot, FName Speed)
{
	if (!Blueprint || !BlendSpace) return TEXT("no AnimBP or no blend space");
	UEdGraph* Graph = nullptr;
	for (UEdGraph* G : Blueprint->FunctionGraphs)
		if (G && G->GetFName() == UEdGraphSchema_K2::GN_AnimGraph) Graph = G;
	if (!Graph) return TEXT("the AnimBP has no AnimGraph");
	TArray<UAnimGraphNode_Root*> Roots;
	Graph->GetNodesOfClass(Roots);
	if (Roots.Num() != 1) return FString::Printf(TEXT("%d output pose nodes, expected 1"), Roots.Num());
	if (Graph->Nodes.Num() != 1) return TEXT("the AnimGraph is not new: it holds more than its output pose");

	FEdGraphPinType Float;
	Float.PinCategory = UEdGraphSchema_K2::PC_Float;
	if (!FBlueprintEditorUtils::AddMemberVariable(Blueprint, Speed, Float, TEXT("0.0")))
		return TEXT("the Speed variable could not be added");
	FKismetEditorUtilities::CompileBlueprint(Blueprint); // The variable get below resolves Speed on the new class.

	FGraphNodeCreator<UK2Node_VariableGet> GetC(*Graph);
	UK2Node_VariableGet* Get = GetC.CreateNode();
	Get->VariableReference.SetSelfMember(Speed);
	Get->NodePosX = -900;
	GetC.Finalize();

	FGraphNodeCreator<UAnimGraphNode_BlendSpacePlayer> PlayerC(*Graph);
	UAnimGraphNode_BlendSpacePlayer* Player = PlayerC.CreateNode();
	Player->Node.BlendSpace = BlendSpace;
	Player->NodePosX = -600;
	PlayerC.Finalize();

	FGraphNodeCreator<UAnimGraphNode_Slot> SlotC(*Graph);
	UAnimGraphNode_Slot* SlotNode = SlotC.CreateNode();
	SlotNode->Node.SlotName = Slot;
	SlotNode->NodePosX = -250;
	SlotC.Finalize();

	if (!Link(Get, Speed, Player, TEXT("X"))) return TEXT("Speed could not be linked to the blend space's X");
	if (!Link(Player, TEXT("Pose"), SlotNode, TEXT("Source"))) return TEXT("the blend space could not be linked to the slot");
	if (!Link(SlotNode, TEXT("Pose"), Roots[0], TEXT("Result"))) return TEXT("the slot could not be linked to the output pose");

	FBlueprintEditorUtils::MarkBlueprintAsStructurallyModified(Blueprint);
	FKismetEditorUtilities::CompileBlueprint(Blueprint);
	if (Blueprint->Status == BS_Error) return TEXT("the AnimBP did not compile: see the editor log");
	return FString();
}
