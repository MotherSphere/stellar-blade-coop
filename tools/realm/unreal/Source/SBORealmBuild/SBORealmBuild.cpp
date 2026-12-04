// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
#include "SBORealmBuild.h"

#include "AnimGraphNode_BlendListByBool.h"
#include "AnimGraphNode_BlendSpacePlayer.h"
#include "AnimGraphNode_ComponentToLocalSpace.h"
#include "AnimGraphNode_LayeredBoneBlend.h"
#include "AnimGraphNode_LocalToComponentSpace.h"
#include "AnimGraphNode_Root.h"
#include "AnimGraphNode_SaveCachedPose.h"
#include "AnimGraphNode_SequencePlayer.h"
#include "AnimGraphNode_Slot.h"
#include "AnimGraphNode_SpringBone.h"
#include "AnimGraphNode_StateMachine.h"
#include "AnimGraphNode_StateResult.h"
#include "AnimGraphNode_TransitionResult.h"
#include "AnimGraphNode_UseCachedPose.h"
#include "AnimStateEntryNode.h"
#include "AnimStateNode.h"
#include "AnimStateTransitionNode.h"
#include "Animation/AnimBlueprint.h"
#include "Animation/AnimSequenceBase.h"
#include "Animation/BlendSpaceBase.h"
#include "AnimationStateGraph.h"
#include "AnimationStateMachineGraph.h"
#include "AnimationTransitionGraph.h"
#include "EdGraph/EdGraph.h"
#include "EdGraphSchema_K2.h"
#include "Factories/AnimSequenceFactory.h"
#include "Factories/BlendSpaceFactory1D.h"
#include "Factories/BlendSpaceFactoryNew.h"
#include "K2Node_CallFunction.h"
#include "K2Node_VariableGet.h"
#include "Kismet/KismetMathLibrary.h"
#include "Kismet2/BlueprintEditorUtils.h"
#include "Kismet2/KismetEditorUtilities.h"
#include "Modules/ModuleManager.h"

IMPLEMENT_MODULE(FDefaultModuleImpl, SBORealmBuild)

namespace
{
// SB's 27 body spring bones, as SB's studio AnimBP CH_P_EVE_01_AnimBP_Studio sets them (its pak data, build
// 26123051): bone, MaxDisplacement, SpringStiffness, SpringDamping, ErrorResetThresh, translate X Y Z, rotate X Y Z,
// Alpha. All limit their displacement. SB's own engine fields (bUseLocalSpace true, AverageVelocityFrameCount 4) do not
// exist in Unreal 4.26: the cooked nodes leave them at SB's defaults.
struct FSpring
{
	const TCHAR* Bone;
	float MaxDisplacement, Stiffness, Damping, ErrorReset;
	bool TX, TY, TZ, RX, RY, RZ;
	float Alpha;
};
const FSpring Springs[] = {
	{TEXT("Ab-L-Hip-Reg"), 2, 400, 25, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-R-Hip-Reg"), 2, 400, 25, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-L-Breast"), 1, 400, 20, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-R-Breast"), 1, 400, 20, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-L-Thigh-Tw0"), 2, 300, 30, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-R-Thigh-Tw0"), 2, 300, 30, 255, true, true, true, false, false, false, 1},
	{TEXT("Ac-acc01"), 0.5f, 200, 30, 255, true, true, true, true, true, true, 0.3f},
	{TEXT("Ac-Acc02"), 10, 200, 20, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-Pelvis-AX-R"), 400, 500, 15, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-AxupLK"), 2, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-AxupLF"), 3, 300, 10, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-AxupRK"), 2, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-AxupRF"), 3, 300, 10, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab-AxKR1"), 4, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-AxKL1"), 4, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-AxKL2"), 3, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab-AxKR2"), 3, 300, 10, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab_Acc_ForearmL"), 2, 400, 30, 255, true, true, true, true, false, true, 1},
	{TEXT("Ab_Acc_ForearmR"), 2, 400, 30, 255, true, true, true, true, false, true, 1},
	{TEXT("Ab_RLeg_T01"), 20, 300, 20, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab_RLeg_T02"), 50, 400, 20, 255, true, true, true, true, true, true, 2},
	{TEXT("Ab_LLeg_T01"), 20, 300, 20, 255, true, true, true, true, true, true, 1},
	{TEXT("Ab_LLeg_T02"), 50, 400, 20, 255, true, true, true, true, true, true, 2},
	{TEXT("Ab_ArmR_Spring"), 3, 400, 30, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab_ArmL_Spring"), 3, 400, 30, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab_UpperArmL_Spring"), 5, 400, 30, 255, true, true, true, false, false, false, 1},
	{TEXT("Ab_UpperArmR_Spring"), 5, 400, 30, 255, true, true, true, false, false, false, 1},
};

// Links an output pin of From to an input pin of To through the graph's schema; false when a pin is missing or the
// schema refuses the link.
bool Link(UEdGraphNode* From, FName Out, UEdGraphNode* To, FName In)
{
	UEdGraphPin* A = From->FindPin(Out, EGPD_Output);
	UEdGraphPin* B = To->FindPin(In, EGPD_Input);
	return A && B && From->GetGraph()->GetSchema()->TryCreateConnection(A, B);
}

template <class T> T* Place(UEdGraph& Graph, int32 X, TFunctionRef<void(T*)> Set)
{
	FGraphNodeCreator<T> Creator(Graph);
	T* Node = Creator.CreateNode();
	Node->NodePosX = X;
	Set(Node);
	Creator.Finalize();
	return Node;
}

UK2Node_VariableGet* Get(UEdGraph& Graph, FName Name)
{
	return Place<UK2Node_VariableGet>(Graph, -900, [Name](UK2Node_VariableGet* N) { N->VariableReference.SetSelfMember(Name); });
}

UAnimGraphNode_SequencePlayer* Sequence(UEdGraph& Graph, UAnimSequenceBase* Clip, bool Loop)
{
	return Place<UAnimGraphNode_SequencePlayer>(Graph, -400, [Clip, Loop](UAnimGraphNode_SequencePlayer* N) {
		N->Node.Sequence = Clip;
		N->Node.bLoopAnimation = Loop;
	});
}

UAnimStateNode* State(UAnimationStateMachineGraph& Machine, const TCHAR* Name, int32 X)
{
	UAnimStateNode* S = Place<UAnimStateNode>(Machine, X, [](UAnimStateNode*) {});
	FBlueprintEditorUtils::RenameGraph(S->BoundGraph, Name);
	return S;
}

// A state's pose into its result node.
bool Result(UAnimStateNode* S, UEdGraphNode* Pose)
{
	return Link(Pose, TEXT("Pose"), CastChecked<UAnimationStateGraph>(S->BoundGraph)->MyResultNode, TEXT("Result"));
}

// A transition From -> To with its priority; Rule null: at the end of From's clip (automatic rule), else a byte
// comparison Var Fn Value (a KismetMathLibrary function of two bytes) into its result.
UAnimStateTransitionNode* Transition(UAnimationStateMachineGraph& Machine, UAnimStateNode* From, UAnimStateNode* To,
	int32 Priority, const TCHAR* Fn, FName Var, const TCHAR* Value)
{
	if (!Machine.GetSchema()->TryCreateConnection(From->GetOutputPin(), To->GetInputPin())) return nullptr;
	UAnimStateTransitionNode* T = nullptr;
	for (UEdGraphNode* N : Machine.Nodes)
	{
		UAnimStateTransitionNode* Candidate = Cast<UAnimStateTransitionNode>(N);
		if (Candidate && Candidate->GetPreviousState() == From && Candidate->GetNextState() == To) T = Candidate;
	}
	if (!T) return nullptr;
	T->PriorityOrder = Priority;
	T->CrossfadeDuration = 0.15f;
	if (!Fn)
	{
		T->bAutomaticRuleBasedOnSequencePlayerInState = true;
		return T;
	}
	UAnimationTransitionGraph* Rule = CastChecked<UAnimationTransitionGraph>(T->BoundGraph);
	UK2Node_VariableGet* V = Get(*Rule, Var);
	UK2Node_CallFunction* Call = Place<UK2Node_CallFunction>(*Rule, -400, [Fn](UK2Node_CallFunction* N) {
		N->SetFromFunction(UKismetMathLibrary::StaticClass()->FindFunctionByName(Fn));
	});
	UEdGraphPin* B = Call->FindPin(TEXT("B"), EGPD_Input);
	if (!B) return nullptr;
	B->DefaultValue = Value;
	if (!Link(V, Var, Call, TEXT("A")) || !Link(Call, TEXT("ReturnValue"), Rule->MyResultNode, TEXT("bCanEnterTransition")))
		return nullptr;
	return T;
}
}

UFactory* USBORealmBuildLibrary::BlendSpaceFactory(USkeleton* Skeleton)
{
	UBlendSpaceFactoryNew* Factory = NewObject<UBlendSpaceFactoryNew>();
	Factory->TargetSkeleton = Skeleton;
	return Factory;
}

UFactory* USBORealmBuildLibrary::OneAxisBlendSpaceFactory(USkeleton* Skeleton)
{
	UBlendSpaceFactory1D* Factory = NewObject<UBlendSpaceFactory1D>();
	Factory->TargetSkeleton = Skeleton;
	return Factory;
}

UFactory* USBORealmBuildLibrary::SequenceFactory(USkeleton* Skeleton)
{
	UAnimSequenceFactory* Factory = NewObject<UAnimSequenceFactory>();
	Factory->TargetSkeleton = Skeleton;
	return Factory;
}

FString USBORealmBuildLibrary::WireRealm(UAnimBlueprint* Blueprint, UBlendSpaceBase* Peaceful, UBlendSpaceBase* Battle,
	UAnimSequenceBase* JumpStart, UAnimSequenceBase* JumpDouble, UAnimSequenceBase* Fall, UAnimSequenceBase* Land)
{
	if (!Blueprint || !Peaceful || !Battle || !JumpStart || !JumpDouble || !Fall || !Land)
		return TEXT("an argument is missing");
	UEdGraph* Graph = nullptr;
	for (UEdGraph* G : Blueprint->FunctionGraphs)
		if (G && G->GetFName() == UEdGraphSchema_K2::GN_AnimGraph) Graph = G;
	if (!Graph) return TEXT("the AnimBP has no AnimGraph");
	TArray<UAnimGraphNode_Root*> Roots;
	Graph->GetNodesOfClass(Roots);
	if (Roots.Num() != 1) return FString::Printf(TEXT("%d output pose nodes, expected 1"), Roots.Num());
	if (Graph->Nodes.Num() != 1) return TEXT("the AnimGraph is not new: it holds more than its output pose");

	// The variables, then a compile so that the variable get nodes below resolve them on the new class.
	FEdGraphPinType Float, Byte, Bool;
	Float.PinCategory = UEdGraphSchema_K2::PC_Float;
	Byte.PinCategory = UEdGraphSchema_K2::PC_Byte;
	Bool.PinCategory = UEdGraphSchema_K2::PC_Boolean;
	struct FVar { const TCHAR* Key; FEdGraphPinType* Value; };
	const FVar Vars[] = {
		{TEXT("Speed"), &Float}, {TEXT("Direction"), &Float}, {TEXT("Mode"), &Byte}, {TEXT("JumpKind"), &Byte},
		{TEXT("Sprint"), &Bool}, {TEXT("Battle"), &Bool}, {TEXT("LockOn"), &Bool}, {TEXT("Rifle"), &Bool},
		{TEXT("EvePonytail"), &Bool}};
	for (const FVar& V : Vars)
		if (!FBlueprintEditorUtils::AddMemberVariable(Blueprint, V.Key, *V.Value))
			return FString::Printf(TEXT("the variable %s could not be added"), V.Key);
	FKismetEditorUtilities::CompileBlueprint(Blueprint);

	// The state machine and its states.
	UAnimGraphNode_StateMachine* MachineNode = Place<UAnimGraphNode_StateMachine>(*Graph, -1600, [](UAnimGraphNode_StateMachine*) {});
	UAnimationStateMachineGraph* Machine = MachineNode->EditorStateMachineGraph;
	if (!Machine || !Machine->EntryNode) return TEXT("the state machine has no graph or entry");
	FBlueprintEditorUtils::RenameGraph(Machine, TEXT("Move"));
	UAnimStateNode* Ground = State(*Machine, TEXT("Ground"), 0);
	UAnimStateNode* Jump = State(*Machine, TEXT("Jump"), 300);
	UAnimStateNode* DoubleJump = State(*Machine, TEXT("DoubleJump"), 600);
	UAnimStateNode* InAir = State(*Machine, TEXT("Fall"), 900);
	UAnimStateNode* Landing = State(*Machine, TEXT("Land"), 1200);
	if (!Machine->GetSchema()->TryCreateConnection(Machine->EntryNode->Pins[0], Ground->GetInputPin()))
		return TEXT("the entry could not be linked to Ground");

	// Ground: Battle picks the battle blend space (X Speed) or the peaceful one (X Speed, Y Direction).
	UEdGraph& G = *Ground->BoundGraph;
	UAnimGraphNode_BlendSpacePlayer* Calm = Place<UAnimGraphNode_BlendSpacePlayer>(G, -600, [Peaceful](UAnimGraphNode_BlendSpacePlayer* N) { N->Node.BlendSpace = Peaceful; });
	UAnimGraphNode_BlendSpacePlayer* Fight = Place<UAnimGraphNode_BlendSpacePlayer>(G, -600, [Battle](UAnimGraphNode_BlendSpacePlayer* N) { N->Node.BlendSpace = Battle; });
	UAnimGraphNode_BlendListByBool* ByBattle = Place<UAnimGraphNode_BlendListByBool>(G, -250, [](UAnimGraphNode_BlendListByBool*) {});
	if (!Link(Get(G, TEXT("Speed")), TEXT("Speed"), Calm, TEXT("X")) || !Link(Get(G, TEXT("Direction")), TEXT("Direction"), Calm, TEXT("Y")) ||
		!Link(Get(G, TEXT("Speed")), TEXT("Speed"), Fight, TEXT("X")) ||
		!Link(Get(G, TEXT("Battle")), TEXT("Battle"), ByBattle, TEXT("bActiveValue")) ||
		!Link(Fight, TEXT("Pose"), ByBattle, TEXT("BlendPose_0")) || !Link(Calm, TEXT("Pose"), ByBattle, TEXT("BlendPose_1")) ||
		!Result(Ground, ByBattle))
		return TEXT("Ground could not be wired");
	if (!Result(Jump, Sequence(*Jump->BoundGraph, JumpStart, false)) ||
		!Result(DoubleJump, Sequence(*DoubleJump->BoundGraph, JumpDouble, false)) ||
		!Result(InAir, Sequence(*InAir->BoundGraph, Fall, true)) || !Result(Landing, Sequence(*Landing->BoundGraph, Land, false)))
		return TEXT("a jump, fall or land state could not be wired");

	// Mode 1 is the air (online/mmo/acts/acts.h kModeAir).
	const bool Linked =
		Transition(*Machine, Ground, Jump, 0, TEXT("EqualEqual_ByteByte"), TEXT("JumpKind"), TEXT("1")) &&
		Transition(*Machine, Ground, InAir, 1, TEXT("EqualEqual_ByteByte"), TEXT("Mode"), TEXT("1")) &&
		Transition(*Machine, Jump, DoubleJump, 0, TEXT("EqualEqual_ByteByte"), TEXT("JumpKind"), TEXT("2")) &&
		Transition(*Machine, Jump, InAir, 1, nullptr, NAME_None, nullptr) &&
		Transition(*Machine, InAir, DoubleJump, 0, TEXT("EqualEqual_ByteByte"), TEXT("JumpKind"), TEXT("2")) &&
		Transition(*Machine, InAir, Jump, 1, TEXT("EqualEqual_ByteByte"), TEXT("JumpKind"), TEXT("1")) &&
		Transition(*Machine, InAir, Landing, 2, TEXT("NotEqual_ByteByte"), TEXT("Mode"), TEXT("1")) &&
		Transition(*Machine, DoubleJump, InAir, 0, nullptr, NAME_None, nullptr) &&
		Transition(*Machine, Landing, Ground, 0, nullptr, NAME_None, nullptr);
	if (!Linked) return TEXT("a transition could not be made");

	// The montage slots: the machine through DefaultSlot into a cache. A layered blend over the cache takes the cache
	// through UpperSlot from the spine up.
	UAnimGraphNode_Slot* Full = Place<UAnimGraphNode_Slot>(*Graph, -1300, [](UAnimGraphNode_Slot* N) { N->Node.SlotName = TEXT("DefaultSlot"); });
	UAnimGraphNode_SaveCachedPose* Save = Place<UAnimGraphNode_SaveCachedPose>(*Graph, -1100, [](UAnimGraphNode_SaveCachedPose* N) { N->CacheName = TEXT("Body"); });
	UAnimGraphNode_UseCachedPose* Base = Place<UAnimGraphNode_UseCachedPose>(*Graph, -900, [Save](UAnimGraphNode_UseCachedPose* N) { N->SaveCachedPoseNode = Save; });
	UAnimGraphNode_UseCachedPose* ForUpper = Place<UAnimGraphNode_UseCachedPose>(*Graph, -900, [Save](UAnimGraphNode_UseCachedPose* N) { N->SaveCachedPoseNode = Save; });
	UAnimGraphNode_Slot* Upper = Place<UAnimGraphNode_Slot>(*Graph, -700, [](UAnimGraphNode_Slot* N) { N->Node.SlotName = TEXT("UpperSlot"); });
	UAnimGraphNode_LayeredBoneBlend* Layer = Place<UAnimGraphNode_LayeredBoneBlend>(*Graph, -500, [](UAnimGraphNode_LayeredBoneBlend* N) {
		for (const TCHAR* Bone : {TEXT("Bip001-Spine1"), TEXT("Bip001-Prop1"), TEXT("Bip001-Prop2")})
		{
			FBranchFilter Filter;
			Filter.BoneName = Bone;
			Filter.BlendDepth = 1;
			N->Node.LayerSetup[0].BranchFilters.Add(Filter);
		}
	});
	if (!Link(MachineNode, TEXT("Pose"), Full, TEXT("Source")) || !Link(Full, TEXT("Pose"), Save, TEXT("Pose")) ||
		!Link(Base, TEXT("Pose"), Layer, TEXT("BasePose")) || !Link(ForUpper, TEXT("Pose"), Upper, TEXT("Source")) ||
		!Link(Upper, TEXT("Pose"), Layer, TEXT("BlendPoses_0")))
		return TEXT("the montage slots could not be wired");

	// The spring bones in component space.
	UAnimGraphNode_LocalToComponentSpace* ToComponent = Place<UAnimGraphNode_LocalToComponentSpace>(*Graph, -300, [](UAnimGraphNode_LocalToComponentSpace*) {});
	if (!Link(Layer, TEXT("Pose"), ToComponent, TEXT("LocalPose"))) return TEXT("the layer could not reach component space");
	UEdGraphNode* Last = ToComponent;
	FName LastOut = TEXT("ComponentPose"); // LocalToComponentSpace's output; a spring bone's is Pose.
	for (const FSpring& S : Springs)
	{
		UAnimGraphNode_SpringBone* Spring = Place<UAnimGraphNode_SpringBone>(*Graph, -100, [&S](UAnimGraphNode_SpringBone* N) {
			N->Node.SpringBone.BoneName = S.Bone;
			N->Node.bLimitDisplacement = true;
			N->Node.MaxDisplacement = S.MaxDisplacement;
			N->Node.SpringStiffness = S.Stiffness;
			N->Node.SpringDamping = S.Damping;
			N->Node.ErrorResetThresh = S.ErrorReset;
			N->Node.bTranslateX = S.TX, N->Node.bTranslateY = S.TY, N->Node.bTranslateZ = S.TZ;
			N->Node.bRotateX = S.RX, N->Node.bRotateY = S.RY, N->Node.bRotateZ = S.RZ;
			N->Node.Alpha = S.Alpha;
		});
		if (!Link(Last, LastOut, Spring, TEXT("ComponentPose")))
			return FString::Printf(TEXT("the spring bone %s could not be linked"), S.Bone);
		Last = Spring, LastOut = TEXT("Pose");
	}
	UAnimGraphNode_ComponentToLocalSpace* ToLocal = Place<UAnimGraphNode_ComponentToLocalSpace>(*Graph, 100, [](UAnimGraphNode_ComponentToLocalSpace*) {});
	if (!Link(Last, LastOut, ToLocal, TEXT("ComponentPose")) || !Link(ToLocal, TEXT("Pose"), Roots[0], TEXT("Result")))
		return TEXT("the springs could not reach the output pose");

	FBlueprintEditorUtils::MarkBlueprintAsStructurallyModified(Blueprint);
	FKismetEditorUtilities::CompileBlueprint(Blueprint);
	if (Blueprint->Status == BS_Error) return TEXT("the AnimBP did not compile: see the editor log");
	return FString();
}
