# Character rebuild tools

The mod does not run these scripts. They rebuild an SB character's body and face on EVE's skeleton
(`/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton`) so that the `characters` module can put them on EVE's
pawn, where EVE's AnimBP and moves drive them. The output is the optional pak `zSBO_Characters_P`. Nothing the scripts
read or write goes into this repository: the inputs are exports of your own game files and the outputs stay in the
work folder you name.

## What each script does

| Script | What it does |
| --- | --- |
| `blender/rebind.py` | Blender 5.x, background. Builds an armature with EVE's bone names, parents and local rotations. By default (`--rest eve`) her meshes are first posed onto EVE's rest directions with her own bone lengths; `--rest kaya` keeps her joint positions instead. Moves the weights by bone name through the map, copies EVE's breast and hip spring weights onto the body, keeps materials, shape keys and vertex colours. With `--hair`, cuts the hair slot out of the body and rebinds it on an SB hair rig (see below). Writes `<asset>.fbx` per mesh, `manifest.json` and `rebind.log`. Without `--face` it rebuilds the body alone (Hazel's head is the helmet of her body). Exits 1 when its self-check fails |
| `bonemaps/scavenger.json` | The bone map of SB's scavenger skeleton (`CH_NPC_ScavengerFemale_A_Skeleton`: Hazel, Olivia, Kara), by the place of the skin each bone carries along its limb segment. Its `about` field gives the measures behind each target |
| `bonemaps/iberis.json` | Iberis: the body slots of her merged mesh `CH_NPC_Iberis` (her head slots are cut out of the glb first) and Lily's face `CH_NPC_01_Face_JALI2` on the same armature with Iberis's own eye, lash, tearline and teeth materials. Run with `--face` set to Lily's face glb |
| `bonemaps/lily_base.json` | The bone map of Lily's skeleton (`CH_NPC_01_Skeleton`), the `base` of her seven outfit maps `bonemaps/lily*.json`. Each outfit is a row of its own. Her hair is cut once from the Off-duty body (`bonemaps/lily_hair.json`): every outfit build writes a hair mesh, only the Off-duty one is cooked and every Lily row wears it |
| `bonemaps/<id>.json` | One file per character: the family map it builds on (`base`, its bones and drop under the character's own), output asset names and folder, material slots in order, bones to drop, bones EVE lacks or that must follow another EVE bone and the EVE bone (or bones, with shares) that gets their weight, the slot that goes rigid on one bone, the slots, bones and zones the joint zones leave alone (`joints`), the weight smoothing, the neck seam band, the spring weight settings. A body with a skirt adds `chains`, `to_nearest_chain` and the body's `post_process_anim` (see below) |
| `bonemaps/joint_zones.json` | The joint zones of `--joints eve`, for any character: each zone's joint, its end joints, its main bones, its sizes in cm, the EVE body its weights come from and its diffusion time; the slots of `CH_P_EVE_08` that count as skin and the EVE spring and Kawaii bones no weight may land on |
| `bonemaps/<id>_hair.json` | The hair mesh: its asset name, the body slot it comes from, its material slot, the SB hair rig's skeleton, the socket and relative rotation the hair rows of `EquipmentTable` use on `SBHair` (all 14 `Hair_*_Part1` rows: `Bip001-Head`, position 0, rotation -90, 0, -90; no row wears `EVE_HR_Nier_03`), the rig's AnimBP class, the rig root for her head bone and one rig chain per hair chain of hers, or `weights_from` for a hair without strand bones |
| `unreal/import_cook.py` | Run with plain Python. Makes a content-only Unreal 4.26 project named `SB` when the folder has none, imports the FBX files on a stand-in of EVE's skeleton into the map's folder, then cooks that folder for `LinuxNoEditor` from an empty output folder. A part with `post_process_anim` gets a stand-in AnimBP at that game path, named as the mesh's `PostProcessAnimBlueprint`; the stand-in is never cooked. A cook whose log does not end in `Success - 0 error(s)` stops the run |
| `unreal/refpatch.py` | Called by `import_cook.py` after the cook. Writes the manifest's local bone transforms into each cooked mesh's RefSkeleton. Unreal's import turns some spine and head bones by up to 1.6 degrees and drops the scale of 16 EVE helper bones |
| `pack.py` | Packs the cooked `/Game/Art/Character/SBO/` folder into `zSBO_Characters_P` with retoc. Nothing outside that folder goes in. With `--install`, copies its three files into `SB/Content/Paks/~mods` (refused while the game runs) |
| `bonetree.py` | Writes `mod/StellarCoop/Scripts/core/eve_bones.lua`, the BoneTree slots `core/skeleton_size.lua` sets to AnimationScaled, from the eve-extract json of EVE's skeleton |
| `posetest.py` | Blender 5.x, background. Drives a rebuilt body and face and EVE's worn body and face with the same poses (arms overhead, arm forward with the elbow bent, wrist bent, deep crouch, running stride, sprint stride with both knees bent 120 degrees, knee raised 90 degrees with the knee at 90, walking stride, torso twist, head turn), the way Unreal 4.26 applies AnimationScaled. Prints per body region the edge stretch of both (max and p99), the stretch of the skin ring around each knee and elbow (p99 and max) and its volume loss, the joint errors, the neck seam gap and the gap between vertices that share a spot in the bind. Exits 1 when the character's p99 stretch is more than EVE's plus 10 points in a region or in a knee or elbow ring, its joint volume loss more than EVE's plus 5 points, a joint is off by 0.1 cm or more, or the seam or a split vertex opens by 0.05 cm or more. A build without a face has no seam to check. With `--face <glb>` a game face is worn as it is on such a build, master-posed as `Mesh_Face` is in game (the body's bone of the same name, else the face's own ref under its parent): its rest is where it lands on her body. The rest pose also prints how far that is from the face's bind. The max column is printed for the record |
| `motion.py` | Blender 5.x, background. For a rebuilt hair or body and the AnimBP that moves it (the hair rig's, or the body's `post_process_anim`), from the eve-extract json of that AnimBP and of its `KawaiiLimitsData` assets: per Kawaii node whose root is in the mesh, the bone the chain hangs from (marked when it moves with the legs), the part's weight on the moved bones, the chain length, and the rest distance of each moved bone to the node's capsule and sphere limits, with how many touch a leg capsule (within 0.5 cm). With `--ref <glb>` the game mesh of that AnimBP is printed the same way. With `--poses` each mesh also takes `posetest.py`'s walking and running strides (thighs and calves only; the chain bones keep their rest locals) and the table lists, per node with a leg capsule, how many moved bones then touch a leg capsule and the deepest one: the bones the Kawaii node pushes out. Exits 1 when a moved bone of a node that carries weight rests more than 2.5 cm inside a limit (SB's own worst case on the Nier_03 hair rig) |
| `verify.py` | Reads the meshes back from the pak with eve-extract and checks them against the manifest and against the game's own skeleton each mesh is on. The bones of a map's `lengths` (the manifest's `lengths`) must have that length in the pak. The pak holds every SBO character: run it once per character's manifest |

## How a mesh is rebuilt

- Bones: every bone of EVE's two bodies `CH_P_EVE_08` and `CH_P_EVE_01_Body`, every bone a weight uses, and their
  parents. With all of EVE's body bones the sockets, IK and prop bones the game uses on EVE exist on the character.
- Rotation and scale of each bone: `CH_P_EVE_08`'s mesh ref pose when the bone is in it, else the skeleton's.
- Translation of each bone, in this order: `Root` and the 8 breast bones whose retargeting mode is `Skeleton` keep EVE's
  translation. With `--rest eve`, a `Bip001` bone gets her length from its EVE parent along the direction of the
  skeleton's ref translation. EVE's moves scale that translation to the mesh's length, so each joint lands where her
  skin was bound. A map's `lengths` (`--rest eve` only) sets another length for a `Bip001` bone, in cm or as
  `{"ratio": x}` of hers: the segment from its parent's joint to it. Kaya's thighs are 37.9 cm and her calves 33.4 cm
  (EVE's thigh to calf ratio, her leg length kept). The bones under it follow, the EVE offsets of her limb scaled by the
  new length. With `--rest kaya`, a bone that also exists in the character's rig, or that the map names for one
  of her bones, sits at her world position. A bone with no offset in EVE keeps none. Any other bone keeps EVE's offset
  times the ratio of her limb length to EVE's.
- With `--rest eve`, her body, face and hair are posed onto the new joints before the bind, with her own weights. Each
  `Bip001` bone of hers turns so its segment points along the new one: with one child, the smallest turn on top of her
  parent's; with more, the best fit over all children. Her twist bones take the share of the next joint's twist that
  matches their place along the limb. `Bip001`, the head and the feet only move: the face keeps its look, the soles
  stay flat and the hair mesh is unchanged. A segment that the map's `lengths` changes stretches her skin along it
  before the turn: the skin on her thigh bone and its twist bones by 37.9 / 39.4, the knee shape moving with the joint. Shape keys and custom normals follow the pose. The log gives each bone's
  turn and the edge length change of the posed meshes; `rest.json` holds each bone's turn and move.
- Vertex positions come from the glb bytes. Blender's glb importer moves the vertices of joints with a scale (the
  elbow and knee helpers) and of mirrored joints, so the script writes the bind positions back.
- Spring weights: EVE's reference body is moved onto the new joints, each vertex by its own bones' offsets. A vertex
  of the character that already carries weight on the spine, pelvis or thighs gets the `Ab-L/R-Breast` and
  `Ab-L/R-Hip-Reg` weights of its nearest EVE vertices (inverse distance over 8 neighbours, faded out between 5 and
  10 cm). Vertices on the map's `joints.keep_vertices_on` bones (straps, bags) get none. A spring bone of one side skips a vertex that has more than 0.05 weight on the other side's bones. Its other
  weights shrink by the same amount.
- Joint zones (`--joints eve`, the default, with `bonemaps/joint_zones.json`): near the knees, hips, ankles, shoulders,
  elbows and wrists her body skin takes EVE's own skin weights, which bring EVE's knee and elbow helper bones with
  them. EVE's body (`CH_P_EVE_01_Body` or the skin slots of `CH_P_EVE_08`, per zone) is first moved onto the new
  joints: each vertex follows its Bip001 bones. A Bip001 bone with one Bip001 child is also stretched along its
  segment, so EVE's child joint lands on hers. Each of her vertices then takes the weights at the nearest point of that body
  (barycentric over the triangle), among triangles that face her vertex's way (normals within 72 degrees) and lie on
  her vertex's side. A vertex is in a zone by its weight share on the zone's main bones (0.3 to 0.7) and by its
  distance to the joint, measured along the limb: full EVE weights up to `full_cm`, her own weights again at
  `fade_cm`. The EVE weights and the blend are then spread over her skin by heat diffusion (`diffuse_cm2`, a blur of
  about the square root of 2 t cm whatever her mesh density). Nothing spreads between a left node and a right node.
  A zone's `exclude` bones keep her own weights on skin that holds more than 0.05 of them (the shoulder zone stops at
  the neck). Each zone vertex and the vertex at its mirror place (within 0.05 cm, all vertices of its spot) then both
  take the mean of the two, bone sides swapped, so both sides bend alike. Her breast and hip spring weights (the map's
  spring groups) get back the exact weight they had before the zones. EVE's spring and Kawaii bones of the zone table
  carry no weight. The map's
  `joints` lists the slots the zones skip, the bones whose vertices keep their own weights (the belt straps) and the
  zones that stay off (`zones_off`, by their names in the zone table, `X` for both sides). Its `from` gives a zone
  another EVE body than the zone table's (Kaya: `{"X knee": "eve-body"}`). The log gives each zone's
  vertex count, the distance from her skin to EVE's and the left/right weight difference.
  `--joints kaya` keeps her own weights everywhere.
- Smoothing (map `smooth`): each body and face vertex moves its weights toward its neighbours' mean, for the given
  number of passes. A vertex with more than half its weight on `chains` bones keeps its weights. It spreads sharp weight steps that tear the skin in deep bends. Vertices at one spot (the UV and
  normal splits of the mesh) are smoothed as one vertex, so they keep equal weights and no hole opens between them.
  With `keep_near_face_cm`, body vertices within that distance of a face vertex keep their own weights. Smoothing
  mixes her neck bones further there; a face border on those blended weights then drifts from the body in a head turn
  (Roxanne's collar rim: 0.0509 cm with 10 passes, 0.0492 cm with this rule at 2 cm).
- Neck seam (map `neck_seam`): a face vertex within `full_cm` of the body takes the weights of its nearest body vertex,
  blended back to its own weights at `fade_cm`. The face border and the body's neck then move as one.
- At most 8 influences per vertex, each vertex summing to 1. Unreal 4.26 draws up to 8 with the default GPU skin
  shader (`GpuSkinVertexFactory.ush`). `CH_P_EVE_01_Body` and `CH_P_EVE_08` use 8 in the game. A weight beyond the
  8 largest goes to the nearest of the 8 bones above it in EVE's skeleton. The log gives the weight lost by the cap,
  and the self-check fails above 5 % on a vertex. The FBX is written by the patched exporter `sbfbx_5`,
  which restores the mirror of EVE's right breast chain in the bind pose.

- Skirt chains (map `chains`, `{her first bone: [EVE chain root, bone count]}`): her chain from that bone down is laid
  on the first bones of an EVE chain the way a hair chain is laid on a rig chain (below): the EVE bones sit at equal arc
  lengths on her posed joints, her bone's weight goes to them by the share of her span each covers. Where an EVE chain
  bone has a spring or accessory child beside the next link (`Ab-X-SkirtE-02`, `Ab-R-SkirtQ-01`), the link is the
  child with the root's name and another number. Her chain is posed
  with the bone it hangs from. Bones of `to_nearest_chain` (ribbons) follow the chain bone nearest to their joint. Such a bone hung under
  her chain's last bone ends the chain there (Iberis's cloth ribbons under her front skirt). The
  body's `post_process_anim` names the suit AnimBP of the game that moves those chains: `CH_P_EVE_50` is worn that way,
  its mesh names `CH_P_EVE_50_AnimBP`. EVE's clips have no track on those bones (Walk, proto_sprint_L and
  proto_Add_BasePose read), so they keep the worn mesh's ref pose (UE 4.26 `BoneContainer.cpp:64`, `BonePose.h:266-270`).
  The manifest marks them `chain`; `posetest.py` keeps the mesh's translation on them.
- A chain may be written as `{"to": EVE chain root, "bones": count}` with options. `share` (a number, or `[top, bottom]`
  from her chain's first joint to its end, read at the middle of each of her bones) sends that part of her chain's
  weight to the chain and the rest to the EVE bone `rest`. Smoothing keeps those vertices as it keeps a chain's.
  Mother Sphere's front panel: `[0, 0.35]` on the thigh-hung `Ab-X-SkirtD-01`, the rest on `Bip001-Pelvis`. A ribbon of
  `to_nearest_chain` whose nearest bone is on such a chain takes the chain's share at its end, the rest on `rest`, so it
  moves with the hem it hangs from (Iberis's cloth ribbons under her front panel).
  `offset_cm` moves the chain bones after the first by that vector (UE cm, body space) at rest. The skin keeps its place.
  The simulated bones then start where the map wants them against the suit AnimBP's leg capsules (`motion.py`). Ribbons
  of `to_nearest_chain` still follow the chain bone nearest to their joint before the offset.

## How the hair is rebuilt (`--hair`)

- The hair map's slot leaves the body. The body keeps its other slots in order. `from` may list several body slots
  (Roxanne: her hair and her hoses); the hair map's `slots` then name them in body order.
- The hair goes into the hair component's space: the rebuilt `Bip001-Head` frame turned by the rotation of the
  `Hair_*_Part1` equipment rows (`RelativeRotation` on `SBHair`). The mod sets that rotation and a zero
  `RelativeLocation` on `SBHair`.
- Bones: every bone of the rig's skeleton, with its names, parents, local rotations and scales. The rig chain mapped to
  one of her chains (by position, in the map) lies on her strand: its bones sit at equal arc lengths from her chain's
  first joint to its last one. Every other bone keeps the rig's local offset.
- Weights: her root bone's weight goes to the rig root. A weight on her chain bone goes to the rig bones by the share
  of her bone's span (from its joint to the next one) that each rig bone covers. Her last bone goes to the last rig
  bone.
- A chain may be written as `{"to": rig chain root}` with options. `own_length: true` keeps the rig chain's bone lengths
  from her first joint: the part of her strand past the rig chain's end goes to its last bone and moves rigid with it
  (Mother Sphere's 40 cm front locks on the 17-18 cm `Ab-Side-L-A` and `Ab-Side-R-A`). `also: {"to": rig chain root,
  "share": s}` lays a second rig chain at its own lengths on the top of her strand: share `s` of the weight in its span
  goes to it, the rest to the first chain (Mother Sphere's long side strands: 0.4 of their top 22 cm on the Side chains,
  which take a larger share of a head turn than the Long chains). With `"whole": true` in `also` the second chain is
  laid at equal arc lengths on all of her strand instead. Its root bone gets no weight: the span of that bone stays on
  the first chain. Below it the second chain takes share `s` (Rael's 60 cm ponytail: 0.4 on `Ab-Side-L-D-01`).
- A hair with no strand bones of its own (Kara's: every vertex on her head bone) names the rig's own mesh in the hair
  map's `weights_from` and is run with `--hair-mesh <the rig mesh glb>`. A vertex held by her root bone alone then
  takes the weights of the nearest vertices of that mesh (inverse distance over `neighbours`, 8). The map's `fit`
  (3 x 4, component space, cm) first moves the rig mesh and its ref pose onto her hair. The rig bones then sit where
  that moved ref pose has them. Rig bones the mesh lacks keep the skeleton's offsets and get no weight. With
  `root_from_mesh` in `weights_from`, the rig root also takes the turn of the rig mesh's ref pose instead of the
  skeleton's. Kawaii limits driven by the root then sit on her head where they sit on the rig mesh
  (`EVE_HR_01`: its mesh and its skeleton turn `Root` 90 degrees apart).
- The rig's AnimBP then simulates her strands. No AnimBP is cooked: the mesh is worn with the game's own class.

## Commands

```
blender -b --factory-startup --python-exit-code 1 -P tools/characters/blender/rebind.py -- \
  --body CH_NPC_Kaya_Body.glb --face CH_NPC_Kaya_Facial.glb --eve-skeleton CH_P_EVE_01_Skeleton.json \
  --eve-body CH_P_EVE_08.glb --eve-ref CH_P_EVE_01_Body.glb --map tools/characters/bonemaps/kaya.json \
  --sbfbx <folder that holds sbfbx_5/io_scene_fbx> --out <work>/build/kaya \
  --hair tools/characters/bonemaps/kaya_hair.json --hair-skeleton EVE_HR_Nier_03_Skeleton.json --joints eve
blender -b --factory-startup --python-exit-code 1 -P tools/characters/posetest.py -- --build <work>/build/kaya \
  --eve-skeleton CH_P_EVE_01_Skeleton.json --eve-body CH_P_EVE_08.glb --eve-face CH_P_EVE_Face_Jali3.glb --out <work>/posetest.txt
blender -b --factory-startup --python-exit-code 1 -P tools/characters/motion.py -- --build <work>/build/kaya --part hair \
  --anim EVE_HR_Nier_03_AnimBP.json --limits <folder of KawaiiLimitsData_*.json> --ref EVE_HR_Nier_03.glb --out <work>/motion-hair.txt
python3 -I tools/characters/unreal/import_cook.py --engine ~/UE_4.26 --project <work>/ue/SB --manifest <work>/build/kaya/manifest.json
python3 -I tools/characters/pack.py --cooked <work>/ue/SB/Saved/Cooked/LinuxNoEditor --retoc <retoc> --work <work> --out <work>/out
python3 -I tools/characters/verify.py --manifest <work>/build/kaya/manifest.json --pak <work>/out --paks <game>/SB/Content/Paks \
  --eve-extract <eve-extract> --usmap <Mappings.usmap> --oodle <liboodle-data-shared.so> --retoc <retoc> \
  --cooked <work>/ue/SB/Saved/Cooked/LinuxNoEditor --pak-index <list of the game's pak files> --work <work>/verify
python3 -I tools/characters/pack.py --install --out <work>/out
python3 -I tools/characters/bonetree.py --skeleton CH_P_EVE_01_Skeleton.json --out mod/StellarCoop/Scripts/core/eve_bones.lua
```

The glb and JSON inputs are eve-extract exports of the game's paks (`export` and `json` modes). Run the heavy steps
under `nice -n 10 taskset -c 3-7,11-15`. `import_cook.py` stops when another Unreal editor runs or less than 6 GB of
memory is free. It runs the editor headless only and kills it once a step is done, because the editor hangs at exit.

## What the project and the pak hold

The Unreal project keeps stand-ins at the game's paths: each skeleton a mesh is on (made again on every run from the
first FBX on it) and one empty material instance per material path of the map. Its `DefaultGame.ini`, written on every
run, never cooks `/Game/Art/Character/PC`, `/Game/Art/Character/NPC` or a stand-in's folder, so the pak holds only the
rebuilt meshes. They reference the game's own skeleton and
materials by path. The cook is tagged (no `-unversioned`), as for the Matrix XIII cook.
