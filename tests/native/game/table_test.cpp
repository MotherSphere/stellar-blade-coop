// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The component table and the display file on the build machine: round trips, every refusal one defect at a time,
// the mesh path rule (material and cloth paths too, the game's folders and a mod's), the cloth, mod, value and hide
// lines, the capture's effect lines and the display's effect boxes, free parts (her drone) with their light and free
// boxes, and mutated tables, which must re-format to the same bytes whenever they are accepted; and the ghost slots'
// file names.
#include "game/table.h"

#include <algorithm>
#include <cassert>
#include <cstdio>
#include <random>
#include <regex>
#include <string>

using namespace coop::pose;

namespace {
const std::string kBody = "/Game/Art/Character/PC/CH_P_EVE_52/CH_P_EVE_52_TypeB.CH_P_EVE_52_TypeB",
                  kFace = "/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3",
                  kNikke = "/Game/DLC_2/Art/Character/PC/EVE_HR_Nikke_02/EVE_HR_Nikke_02.EVE_HR_Nikke_02",
                  kNier = "/Game/DLC_1/Art/Character/PC/EVE_HR_Nier_01/EVE_HR_Nier_01.EVE_HR_Nier_01",
                  kMods = "/Game/Mods/HD-ATOOL_P/data/cha/Eve/hair/CH_P_EVE_Hair_PonyTail_2.CH_P_EVE_Hair_PonyTail_2",
                  kSkin = "/Game/Art/Character/PC/CH_P_EVE_52/MI_EVE_52_Skin.MI_EVE_52_Skin",
                  kTypeB = "/Game/Art/Character/PC/00_HR/EVE_HR_01/MI_EVE_HR_01_TypeB.MI_EVE_HR_01_TypeB",
                  kTail = "/Game/Art/Character/PC/00_HR/EVE_HR_01/MI_EVE_HR_01_Tail_TypeB.MI_EVE_HR_01_Tail_TypeB",
                  kCloth = "/Game/Art/Character/PC/CH_P_EVE_52/CH_P_EVE_52_TypeB_PonytailPhysicsAsset."
                           "CH_P_EVE_52_TypeB_PonytailPhysicsAsset",
                  kIris = "/Game/Mods/DekCNS_P/Textures/T_Iris.T_Iris";
const std::string kSbt = "SBT " + std::to_string(coop::kProtocol) + "\n";
const std::string kDrone = "/Game/Art/Character/NPC/CH_NPC_Drone/CH_NPC_Drone.CH_NPC_Drone";
// Her drone: part 1 is free, a leader hung from nothing that the pose's free block places.
const std::string kFreeTable = kSbt + "generation 7\nmap /game/x\npart 0 - - - 1 2 Body " + kBody + "\nnames 0 a b\n"
                               "part 1 - - - 1 3 CharacterMesh0 " + kDrone + "\nfree 1\nnames 1 c d e\n";
// Its capture file: the read lines, and the drone's SpotLight after its read line.
const std::string kFreeLocal = "generation 7\nmap /game/x\npart 0 - - - 1 2 Body " + kBody + "\nnames 0 a b\n"
                               "read 0 0x10 0x20 0x30\npart 1 - - - 1 3 CharacterMesh0 " + kDrone + "\nfree 1\n"
                               "names 1 c d e\nread 1 0x40 0x50 0x60\nlight 1 0x70\n";

// EVE as Lua captures her, cut down: the body, the face following it, the hair (a leader on the head socket) with the
// ponytail following it, hidden, with its cloth's collision, and the blade. The blade's mesh comes from a mod's own
// folder: it travels with its label. The body and the hair are dyed; the hair's slot 1 material sits in no folder, so
// it does not travel at all. Two of Lua's effect systems were found: entries 1 and 19.
const std::string kLocal = "generation 100001\n"
                           "map /game/art/bg/worldmap/level_p/e04\n"
                           "part 0 - - - 1 3 CharacterMesh0 " + kBody + "\n"
                           "material 0 2 " + kSkin + "\n"
                           "value 0 2 v RootColor 1 .1 0 1\n"
                           "value 0 2 s Iris~UV~Radius 0.5\n"
                           "value 0 2 t IrisColor " + kIris + "\n"
                           "hide 0 1 5 63\n"
                           "names 0 Root Bip001 Bip001-Pelvis\n"
                           "read 0 0x1000 0xC1A55 0xAE5\n"
                           "part 1 0 0 - 1 0 Mesh_Face " + kFace + "\n"
                           "place 1 0 0 0 1 0 0 0 1 1 1\n"
                           "part 2 - 0 Bip001-Head 1 2 SBHair " + kNikke + "\n"
                           "place 2 0 0 0.70710678 0.70710678 1.5 -2 0.25 1 1 1\n"
                           "material 2 0 " + kTypeB + "\n"
                           "material 2 1 /Game/X.X\n"
                           "material 2 3 " + kTail + "\n"
                           "names 2 Bip001-Head Hair_01\n"
                           "read 2 0x1200 0xc1a55 0xae7\n"
                           "part 3 2 2 - 0 0 SBPonytail " + kNier + "\n"
                           "place 3 0 0 0 1 0 0 0 1 1 1\n"
                           "cloth 3 " + kCloth + "\n"
                           "part 4 - 0 SC_SwordingPoint 1 1 SBSkeletalMeshComponent_7 " + kMods + "\n"
                           "place 4 0 0 0 -1 10.25 0 1e-05 1 1 1\n"
                           "mod 4 Mods/HD-ATOOL_P\n"
                           "names 4 Root\n"
                           "read 4 0x1400 0xc1a55 0xae8\n"
                           "effects 0xC0FF 0x2f8\n"
                           "effect 1 0x5000\n"
                           "effect 19 0x5100\n";
// Its wire form: no read or effect lines, floats as %.9g, the material in no folder left out.
const std::string kWire = kSbt +
                          "generation 100001\n"
                          "map /game/art/bg/worldmap/level_p/e04\n"
                          "part 0 - - - 1 3 CharacterMesh0 " + kBody + "\n"
                          "material 0 2 " + kSkin + "\n"
                          "value 0 2 v RootColor 1 0.100000001 0 1\n"
                          "value 0 2 s Iris~UV~Radius 0.5\n"
                          "value 0 2 t IrisColor " + kIris + "\n"
                          "hide 0 1 5 63\n"
                          "names 0 Root Bip001 Bip001-Pelvis\n"
                          "part 1 0 0 - 1 0 Mesh_Face " + kFace + "\n"
                          "place 1 0 0 0 1 0 0 0 1 1 1\n"
                          "part 2 - 0 Bip001-Head 1 2 SBHair " + kNikke + "\n"
                          "place 2 0 0 0.707106769 0.707106769 1.5 -2 0.25 1 1 1\n"
                          "material 2 0 " + kTypeB + "\n"
                          "material 2 3 " + kTail + "\n"
                          "names 2 Bip001-Head Hair_01\n"
                          "part 3 2 2 - 0 0 SBPonytail " + kNier + "\n"
                          "place 3 0 0 0 1 0 0 0 1 1 1\n"
                          "cloth 3 " + kCloth + "\n"
                          "part 4 - 0 SC_SwordingPoint 1 1 SBSkeletalMeshComponent_7 " + kMods + "\n"
                          "place 4 0 0 0 -1 10.25 0 9.99999975e-06 1 1 1\n"
                          "mod 4 Mods/HD-ATOOL_P\n"
                          "names 4 Root\n";

// The text with its first 'from' replaced: from must be there, so each case can only fail for its own defect.
std::string with(std::string text, const std::string &from, const std::string &to) {
  size_t at = text.find(from);
  assert(at != std::string::npos);
  return text.replace(at, from.size(), to);
}

bool same(const Table &a, const Table &b, bool addresses) {
  if (a.generation != b.generation || a.map != b.map || a.eve.size() != b.eve.size() || a.look.size() != b.eve.size() ||
      b.look.size() != b.eve.size() || a.fx_paths != b.fx_paths)
    return false;
  for (size_t i = 0; i < a.eve.size(); ++i) {
    const Part &p = a.eve[i], &q = b.eve[i];
    const Look &l = a.look[i], &m = b.look[i];
    if (p.bones != q.bones || p.leader != q.leader || p.free != q.free ||
        (addresses && (p.object != q.object || p.cls != q.cls || p.mesh != q.mesh ||
                       a.look[i].light != b.look[i].light || a.look[i].morph_read != b.look[i].morph_read)))
      return false;
    if (l.name != m.name || l.path != m.path || l.socket != m.socket || l.lead != m.lead || l.parent != m.parent ||
        l.shown != m.shown || l.names != m.names || l.materials != m.materials || l.cloth != m.cloth ||
        l.label != m.label || l.values != m.values || l.hidden != m.hidden || l.morphs != m.morphs)
      return false;
    for (int k = 0; k < 10; ++k)
      if (l.place[k] != m.place[k])
        return false;
  }
  return true;
}

// A wire table that must be read, so no case looks into a refused one.
Table wire_table(const std::string &text) {
  auto t = parse_table(text, false);
  assert(t);
  return *t;
}

// The table with part 4's path replaced.
std::string blade(const std::string &path) {
  return with(kWire, "SBSkeletalMeshComponent_7 " + kMods + "\n", "SBSkeletalMeshComponent_7 " + path + "\n");
}

// A free part: a leader with no parent and a free line in place of its place line. It counts 1 + kFreeBytes in a pose.
void test_free_part() {
  const std::string &t = kFreeTable;
  auto got = parse_table(t, false);
  assert(got && got->eve[1].free && got->eve[1].leader && got->look[1].parent == -1 && !got->eve[0].free);
  assert(format_table(*got) == t && free_count(*got) == 1 && !got->look[1].light);
  assert(pose_size(*got) == 29 + 6 * 15 + 4 * 19 + (1 + 24 + 2 * 18) + (1 + 25 + 3 * 18)); // 336
  for (const std::string &bad : {
           with(t, "free 1\n", ""),                                         // '-' parent needs free
           with(t, "free 1\n", "place 1 0 0 0 1 0 0 0 1 1 1\nfree 1\n"),    // a place line too
           with(t, "free 1\n", "free 1\nplace 1 0 0 0 1 0 0 0 1 1 1\n"),    // after it
           with(t, "part 1 - - - 1 3 CharacterMesh0 " + kDrone + "\nfree 1\nnames 1 c d e\n",
                "part 1 0 - - 1 0 CharacterMesh0 " + kDrone + "\nfree 1\n"), // a follower is never free
           with(t, "free 1\n", "free 2\n"),                                 // another part's
           with(t, "free 1\n", "free\n"),                                   // no index
           with(t, "free 1\n", "free 1 1\n"),                               // a word more
           with(t, "names 1 c d e\n", "names 1 c d e\nlight 1 0x70\n"),     // a light line on the wire
           with(t, "part 0 - - - 1 2 Body " + kBody + "\nnames 0 a b\n",
                "part 0 - - - 1 2 Body " + kBody + "\nfree 0\nnames 0 a b\n"), // part 0 is never free
       })
    assert(!parse_table(bad, false));
  // The capture file's light line, local only and never formatted: the SpotLight on a free part, after its read line.
  auto local = parse_table(kFreeLocal, true);
  assert(local && local->look[1].light == 0x70 && !local->look[0].light && local->eve[1].object == 0x40);
  assert(format_table(*local) == t);
  auto dark = parse_table(with(kFreeLocal, "light 1 0x70\n", ""), true); // optional
  assert(dark && !dark->look[1].light);
  for (const std::string &bad : {
           with(kFreeLocal, "light 1 0x70", "light 1 0x0"),                  // null
           with(kFreeLocal, "light 1 0x70", "light 1 70"),                   // not hex
           with(kFreeLocal, "light 1 0x70", "light 0 0x70"),                 // another part's
           with(kFreeLocal, "light 1 0x70\n", "light 1 0x70\nlight 1 0x71\n"), // twice
           with(with(kFreeLocal, "light 1 0x70\n", ""), "read 1 0x40 0x50 0x60\n",
                "light 1 0x70\nread 1 0x40 0x50 0x60\n"),                     // before the read line
           with(kFreeLocal, "read 0 0x10 0x20 0x30\n", "read 0 0x10 0x20 0x30\nlight 0 0x70\n"), // on a hung part
       })
    assert(!parse_table(bad, true));
}

// A display's free lines: after effects (6 boxes), before the drive lines, one box per free part the ghost draws.
void test_display_free_box() {
  auto remote = *parse_table(kFreeTable, false);
  const std::string head = "display 7\nmailbox 0x10 0x20\neffects 0x31 0x32 0x33 0x34 0x35 0x36\n",
                    drive = "drive 0 0x50 0x60 0x70 2\ndrive 1 0x51 0x60 0x71 3\n";
  auto d = parse_display(head + "free 1 0x40\n" + drive, remote);
  assert(d && d->free_box[1] == 0x40 && !d->free_box[0] && d->effects[5] == 0x36);
  assert(parse_display(head + drive, remote) && !parse_display(head + drive, remote)->free_box[1]); // not drawn
  auto plain = parse_display("display 7\nmailbox 0x10 0x20\nfree 1 0x40\n" + drive, remote); // effects off
  assert(plain && plain->free_box[1] == 0x40 && !plain->effects[0]);
  assert(!parse_display(head + "free 1 0x10\n" + drive, remote));                  // the mailbox
  assert(!parse_display(head + "free 1 0x33\n" + drive, remote));                  // an effect box
  assert(!parse_display(head + "free 0 0x40\n" + drive, remote));                  // part 0 is never free
  assert(!parse_display(head + "free 2 0x40\n" + drive, remote));                  // no such part
  assert(!parse_display(head + "free 1 0x0\n" + drive, remote));                   // null
  assert(!parse_display(head + "free 1 0x40\nfree 1 0x41\n" + drive, remote));     // twice
  assert(!parse_display(head + drive + "free 1 0x40\n", remote));                  // after the drive lines
  assert(!parse_display(std::string("display 7\nmailbox 0x10 0x20\nfree 1 0x40\n") +
                            "effects 0x31 0x32 0x33 0x34 0x35 0x36\n" + drive, remote)); // before effects
  assert(!parse_display("display 7\nmailbox 0x10 0x20\neffects 0x31 0x32 0x33 0x34\n" + drive, remote)); // 4 boxes
}

// Her face and shape keys: kFreeTable with part 0's morph target names, and a follower (her face on part 0).
const std::string kFollower = "part 2 0 0 - 1 0 Mesh_Face " + kFace + "\nplace 2 0 0 0 1 0 0 0 1 1 1\n";
std::string with_morphs() {
  return with(kFreeTable, "names 0 a b\n", "names 0 a b\nmorphs 0 EyeL_Up EyeL_Down Smile\n");
}
std::string names_of(int n, const std::string &stem) { // " <stem>0 <stem>1 ..."
  std::string s;
  for (int i = 0; i < n; ++i)
    s += " " + stem + std::to_string(i);
  return s;
}

// A morphs line after a part's last line, one byte a morph in each pose; in the capture file a leader's comes before
// its read line and a follower's is followed by its morph_read line.
void test_morphs_line() {
  const std::string t = with_morphs();
  auto got = parse_table(t, false);
  assert(got && got->look[0].morphs.size() == 3 && got->look[0].morphs[2] == "Smile" && got->look[1].morphs.empty());
  assert(format_table(*got) == t && pose_size(*got) == 336 + 3 && morph_count(*got) == 3);
  assert(!same_layout(*got, wire_table(kFreeTable)) && same_layout(*got, *got)); // the morphs change the pose
  const std::string fol = t + kFollower + "morphs 2 Blink\n"; // a follower's weights are its own
  auto f = parse_table(fol, false);
  assert(f && format_table(*f) == fol && pose_size(*f) == 336 + 1 + 3 + 1); // the follower's status byte, 4 morphs
  // The capture file: a leader's morphs before its read line, a follower's morph_read right after its morphs line.
  const std::string local =
      with(kFreeLocal, "names 0 a b\n", "names 0 a b\nmorphs 0 EyeL_Up EyeL_Down Smile\n") + kFollower +
      "morphs 2 Blink\nmorph_read 2 0x5000\n";
  auto l = parse_table(local, true);
  assert(l && l->look[2].morph_read == 0x5000 && !l->look[0].morph_read && l->eve[0].object == 0x10);
  assert(format_table(*l) == fol);
  for (const std::string &bad : {
           fol + "morph_read 2 0x5000\n",                                  // local only
           with(fol, "morphs 2 Blink\n", "morph_read 2 0x5000\nmorphs 2 Blink\n"), // and after the morphs line
       })
    assert(!parse_table(bad, false));
  for (const std::string &bad : {
           with(local, "morph_read 2 0x5000\n", ""),                       // a follower's morphs need their component
           with(local, "morph_read 2 0x5000", "morph_read 2 0x0"),         // null
           with(local, "morph_read 2 0x5000", "morph_read 2 5000"),        // not hex
           with(local, "morph_read 2 0x5000", "morph_read 1 0x5000"),      // another part's
           with(local, "morph_read 2 0x5000\n", "morph_read 2 0x5000\nmorph_read 2 0x5001\n"), // twice
           with(local, "read 0 0x10 0x20 0x30\n", "read 0 0x10 0x20 0x30\nmorph_read 0 0x5000\n"), // a leader: its read
           with(local, "morphs 0 EyeL_Up EyeL_Down Smile\nread 0 0x10 0x20 0x30\n",
                "read 0 0x10 0x20 0x30\nmorphs 0 EyeL_Up EyeL_Down Smile\n"), // a leader's after its read line
           with(local, "morphs 2 Blink\n", ""),                            // a morph_read without morphs
       })
    assert(!parse_table(bad, true));
  // Caps: 256 names on a part, 512 in a table, each name a word of at most 64 bytes.
  const std::string three = "morphs 0 EyeL_Up EyeL_Down Smile";
  assert(!parse_table(with(t, three, "morphs 0" + names_of(257, "m")), false));    // 257 on a part
  std::string over = with(t, three, "morphs 0" + names_of(256, "m"));
  assert(parse_table(over, false) && morph_count(*parse_table(over, false)) == 256);
  over = with(over, "names 1 c d e\n", "names 1 c d e\nmorphs 1" + names_of(256, "n") + "\n"); // 512: the cap
  assert(parse_table(over, false) && !parse_table(over + kFollower + "morphs 2 Blink\n", false)); // 513 refused
  for (const std::string &bad : {
           with(t, "Smile", "Smile " + std::string(65, 'x')),            // a name over 64 bytes
           with(t, "names 0 a b\n" + three + "\n", three + "\nnames 0 a b\n"), // before the names line
           with(t, "Smile\n", "Smile\nmorphs 0 Two\n"),                   // a second morphs line for one part
           with(t, three, "morphs 0"),                                    // no name
           with(t, "morphs 0 ", "morphs 1 "),                             // another part's
           with(fol, "morphs 2 Blink\n", "morphs 2 Blink\nmod 2 Label\n"), // a follower's before its mod line
       })
    assert(!parse_table(bad, false));
  // A pose past kMaxPose with its morphs is refused whole, as one with too many bones: 897 bones take 16366 bytes.
  const std::string big = kSbt + "generation 7\nmap /game/x\npart 0 - - - 1 897 Body " + kBody + "\nnames 0" +
                          names_of(897, "b") + "\n";
  assert(parse_table(big, false) && pose_size(*parse_table(big, false)) == 16366);
  assert(pose_size(*parse_table(big + "morphs 0" + names_of(18, "m") + "\n", false)) == kMaxPose);
  assert(!parse_table(big + "morphs 0" + names_of(19, "m") + "\n", false));
}

// A display's morphs lines, after the drive lines: per remote morph of the part, the index of the morph of that name
// on this PC's mesh or -1; the component written (a leader's drive object, or a follower's own part) and its mesh.
void test_display_morphs() {
  auto remote = *parse_table(with_morphs() + kFollower + "morphs 2 Blink\n", false);
  const std::string head = "display 7\nmailbox 0x10 0x20\n",
                    drive = "drive 0 0x50 0x60 0x70 2\ndrive 1 0x51 0x60 0x71 3\n",
                    morphs = "morphs 0 0x50 0x70 2 -1 0\nmorphs 2 0x52 0x72 -1\n";
  auto d = parse_display(head + drive + morphs, remote);
  assert(d && d->morph_map[0] == std::vector<int16_t>({2, -1, 0}) && d->morph_map[1].empty() &&
         d->morph_map[2] == std::vector<int16_t>({-1}));
  assert(d->morph_part[0].object == 0x50 && d->morph_part[0].mesh == 0x70 && d->morph_part[2].object == 0x52 &&
         d->morph_part[2].mesh == 0x72 && !d->morph_part[1].object);
  auto plain = parse_display(head + drive, remote); // faces off: no morphs line
  assert(plain && plain->morph_map.size() == 3 && plain->morph_map[0].empty() && plain->morph_map[2].empty());
  assert(parse_display(head + drive + "morphs 2 0x52 0x72 0\n", remote));
  for (const std::string &bad : {
           head + drive + "morphs 0 0x50 0x70 2 -1\n",           // a word short
           head + drive + "morphs 0 0x50 0x70 2 -1 0 1\n",       // a word more
           head + drive + "morphs 0 0x50 0x70 2 -1 256\n",       // past 255
           head + drive + "morphs 0 0x50 0x70 2 -2 0\n",         // below -1
           head + drive + "morphs 0 0x50 0x70 2 x 0\n",          // not a number
           head + drive + "morphs 0 0x50 0x70 2 2 0\n",          // two remote morphs on one of this mesh
           head + drive + "morphs 1 0x51 0x71 0\n",              // a part without morphs
           head + drive + "morphs 0 0x59 0x70 2 -1 0\n",         // a leader not on its drive object
           head + drive + "morphs 0 0x50 0x79 2 -1 0\n",         // nor its loaded mesh
           head + drive + "morphs 2 0x0 0x72 -1\n",              // null
           head + drive + "morphs 2 0x52 0x0 -1\n",
           head + drive + "morphs 2 0x52 0x72 -1\nmorphs 2 0x52 0x72 -1\n", // twice
           head + "morphs 2 0x52 0x72 -1\n" + drive,             // before the drive lines
           head + drive + "morphs 2 0x52 0x72 -1\ndrive 1 0x51 0x60 0x71 3\n", // a drive line after it
       })
    assert(!parse_display(bad, remote));
}
} // namespace

int main() {
  // One ghost slot per other member of a match lobby; slot 0 keeps today's file names.
  static_assert(kMaxRemote == 7);
  assert(slot_file("coop-remote", 0) == "coop-remote.txt" && slot_file("coop-display", 1) == "coop-display-1.txt" &&
         slot_file("coop-puppet", 6) == "coop-puppet-6.txt");

  // The capture file: every field, the addresses from its read lines.
  auto local = parse_table(kLocal, true);
  assert(local && local->generation == 100001 && local->map == "/game/art/bg/worldmap/level_p/e04");
  assert(local->eve.size() == 5 && local->look.size() == 5);
  const Part &body = local->eve[0];
  assert(body.object == 0x1000 && body.cls == 0xc1a55 && body.mesh == 0xae5 && body.bones == 3 && body.leader);
  assert(!local->eve[1].leader && local->eve[1].bones == 0 && !local->eve[1].object && local->eve[4].object == 0x1400);
  const Look &hair = local->look[2], &tail = local->look[3];
  assert(local->look[0].parent == -1 && local->look[0].lead == -1 && local->look[0].path == kBody);
  assert(hair.socket == "Bip001-Head" && hair.parent == 0 && hair.lead == -1 && hair.path == kNikke && hair.shown);
  assert(hair.names == (std::vector<std::string>{"Bip001-Head", "Hair_01"}) && hair.place[2] == 0.70710678f);
  assert(tail.lead == 2 && tail.parent == 2 && tail.socket.empty() && !tail.shown && tail.path == kNier);
  assert(local->look[4].path == kMods && local->look[4].place[3] == -1 && local->look[4].place[9] == 1);
  assert(tail.cloth == kCloth && tail.label.empty() && local->look[4].label == "Mods/HD-ATOOL_P" && hair.cloth.empty());
  using Materials = std::vector<std::pair<uint8_t, std::string>>;
  assert(local->look[0].materials == (Materials{{2, kSkin}}) && local->look[1].materials.empty());
  assert(hair.materials == (Materials{{0, kTypeB}, {3, kTail}})); // Slot 1 dropped, the hair's own kept.
  assert(local->fx.cls == 0xc0ff && local->fx.asset == 0x2f8 && local->fx.assets[1] == 0x5000 &&
         local->fx.assets[19] == 0x5100);
  for (size_t k = 0; k <= kMaxEffectAssets; ++k)
    assert(k == 1 || k == 19 || !local->fx.assets[k]);

  // Round trip: the capture formats to the wire form, which reads back to the same table without the addresses and
  // formats to the same bytes again.
  assert(format_table(*local) == kWire);
  auto wire = parse_table(kWire, false);
  assert(wire && same(*wire, *local, false) && !wire->eve[0].object && format_table(*wire) == kWire && !wire->fx.cls);
  assert(!parse_table(kWire, true) && !parse_table(kLocal, false)); // Each form only where it belongs.
  test_free_part();
  test_display_free_box();
  test_morphs_line();
  test_display_morphs();

  // Refused: the good wire table with exactly one defect each.
  const std::string p0 = "part 0 - - - 1 3 CharacterMesh0 " + kBody + "\n", n0 = "names 0 Root Bip001 Bip001-Pelvis\n",
                    flat = " 0 0 0 1 0 0 0 1 1 1\n";
  std::string full = kWire, over; // kMaxParts parts, and one past them.
  for (size_t i = 5; i < kMaxParts; ++i)
    full += "part " + std::to_string(i) + " 0 0 - 1 0 Extra -\nplace " + std::to_string(i) + flat;
  over = full + "part " + std::to_string(kMaxParts) + " 0 0 - 1 0 Extra -\nplace " + std::to_string(kMaxParts) + flat;
  std::string names_1000 = "names 0";
  for (int b = 0; b < 1000; ++b)
    names_1000 += " b";
  const std::string long_path = "/" + std::string(70000, 'x'); // Over 64 KiB with it, under without.
  std::string materials_16, materials_17; // The cap with the last slot, and one line past the cap.
  for (int k = 0; k < 17; ++k) {
    if (k < 16)
      materials_16 += "material 1 " + std::to_string(48 + k) + " " + kSkin + "\n";
    materials_17 += "material 1 " + std::to_string(k) + " " + kSkin + "\n";
  }
  for (const std::string &bad : {
           with(kWire, kSbt, ""),                                                                // no SBT line
           with(kWire, kSbt, "SBT " + std::to_string(coop::kProtocol + 1) + "\n"),               // another protocol
           with(kWire, "generation 100001\n", ""),                                               // no generation
           with(kWire, "generation 100001", "generation 0"),                                     // generation 0
           with(kWire, "generation 100001", "generation 9007199254740993"),                      // over 2^53
           with(kWire, "generation 100001", "generation 0x10"),                                  // not decimal
           with(kWire, "map /game/art/bg/worldmap/level_p/e04\n", ""),                           // no map
           with(kWire, "map /game/art", "map /game/Art"),                                        // map not lowercased
           with(kWire, "map /game/art", "map game/art"),                                         // map not a path
           with(kWire, "map /game/art", "map /game.art"),                                        // map: another byte
           with(kWire, "map /game/art", "map /" + std::string(128, 'a') + "/art"),               // map over 128 bytes
           with(kWire, "generation 100001\nmap /game/art/bg/worldmap/level_p/e04\n",
                "map /game/art/bg/worldmap/level_p/e04\ngeneration 100001\n"),                   // out of order
           kWire + "bogus\n",                                                                    // an unknown line
           with(kWire, n0, n0 + n0),                                                             // a repeated line
           kSbt + "generation 100001\nmap /game\n",                                              // no parts
           over,                                                                                 // kMaxParts + 1 parts
           with(kWire, "part 1 0 0", "part 2 0 0"),                                              // index gap
           with(kWire, "place 1 0", "place 2 0"),                                                // place index
           with(kWire, "part 0 - - -", "part 0 0 - -"),                                          // part 0 a follower
           with(kWire, "part 0 - - -", "part 0 - 0 -"),                                          // part 0 hung
           with(kWire, "part 1 0 0", "part 1 1 0"),                                              // lead not before
           with(kWire, "part 3 2 2", "part 3 1 2"),                                              // lead a follower
           with(kWire, "part 1 0 0 - 1 0", "part 1 0 0 - 1 3"),                                  // a follower's bones
           with(with(kWire, "1 1 SBSkeletalMesh", "1 0 SBSkeletalMesh"), "names 4 Root", "names 4"), // a leader's 0
           // pose_size refuses a lone leader over 898 bones, but not one whose names count, 2 + bones, wraps to 1.
           with(with(kWire, "1 1 SBSkeletalMesh", "1 18446744073709551615 SBSkeletalMesh"), "names 4 Root",
                "names"),                                                                        // > kMaxBones
           with(with(kWire, "1 3 CharacterMesh0", "1 1000 CharacterMesh0"), n0, names_1000 + "\n"), // pose > 16 KiB
           with(kWire, "part 1 0 0", "part 1 0 -"),                                              // part 1 unhung
           with(kWire, "part 2 - 0", "part 2 - 2"),                                              // parent not before
           with(kWire, "Bip001-Head 1 2", "Bip001-Head 2 2"),                                    // shown not 0 or 1
           with(kWire, "SBHair", std::string(65, 'n')),                                          // name over 64
           with(kWire, "Bip001-Head 1 2", std::string(65, 's') + " 1 2"),                        // socket over 64
           with(kWire, "Hair_01", std::string(65, 'b')),                                         // bone name over 64
           with(kWire, "SBHair", "SB\tHair"),                                                    // a control byte
           with(kWire, "SBHair", "SB\xc3\xa4Hair"),                                              // a byte over '~'
           with(kWire, "SBHair", "SB Hair"),                                                     // a word too many
           with(kWire, "part 0 - -", "part 0  - -"),                                             // two spaces
           with(kWire, n0, "names 0 Root Bip001 Bip001-Pelvis \n"),                              // a trailing space
           with(kWire, kSbt, kSbt + "\n"),                                                       // an empty line
           with(kWire, "part 1 0 0 -", "part 1 0 0 "),                                           // an empty socket
           with(kWire, "SBSkeletalMeshComponent_7 " + kMods, "SBSkeletalMeshComponent_7 "),       // an empty path
           with(kWire, kSbt, "SBT " + std::to_string(coop::kProtocol) + "\r\n"),                 // CRLF
           kWire.substr(0, kWire.size() - 1),                                                    // cut short
           blade(long_path),                                                                     // over 64 KiB
           with(kWire, "1.5 -2", "1.5x -2"),                                                     // not a number
           with(kWire, "1.5 -2", "+1.5 -2"),                                                     // a sign C++ refuses
           with(kWire, "1.5 -2", "nan -2"),                                                      // NaN
           with(kWire, "1.5 -2", "inf -2"),                                                      // infinite
           with(kWire, "1.5 -2", "1e39 -2"),                                                     // over a float
           with(kWire, "1.5 -2", "100000.01 -2"),                                                // |t| over 1e5
           with(kWire, "place 1 0 0 0 1", "place 1 0 0 0 0.9"),                                  // |q|^2 0.81
           with(kWire, "place 1 0 0 0 1", "place 1 0 0 0 1.05"),                                 // |q|^2 1.1025
           with(kWire, "0.25 1 1 1", "0.25 1 1 100.5"),                                          // |s| over 100
           with(kWire, "place 1 0 0 0 1 0 0 0 1 1 1", "place 1 0 0 0 1 0 0 0 1 1"),              // 9 floats
           with(kWire, p0, p0 + "place 0" + flat),                                               // place on part 0
           with(kWire, "place 1" + flat, ""),                                                    // no place
           with(kWire, n0, ""),                                                                  // no names
           with(kWire, n0, "names 0 Root Bip001\n"),                                             // names short
           with(kWire, "place 1" + flat, "place 1" + flat + "names 1 Root\n"),                   // a follower's names
           with(kWire, n0, n0 + "read 0 0x1000 0xc1a55 0xae5\n"),                                // a read line
           with(kWire, "material 2 3 ", "material 2 64 "),                                       // slot over 63
           with(kWire, "material 2 3 ", "material 2 0 "),                                        // a repeated slot
           with(kWire, "material 2 0 ", "material 2 5 "),                                        // a falling slot
           with(kWire, "material 2 0 ", "material 1 0 "),                                        // material index
           with(kWire, "material 2 0 ", "material 2 x "),                                        // slot not a number
           with(kWire, "material 2 0 " + kTypeB, "material 2 0 " + kTypeB + " x"),               // a word too many
           with(kWire, "material 2 0 " + kTypeB, "material 2 0"),                                // no path
           with(kWire, "material 2 0 " + kTypeB, "material 2 0 /" + std::string(255, 'x')),      // path of 256
           with(with(kWire, "material 2 3 " + kTail + "\n", ""), "Hair_01\n",
                "Hair_01\nmaterial 2 3 " + kTail + "\n"),                                       // after names
           with(kWire, "place 1" + flat, "material 1 0 " + kSkin + "\nplace 1" + flat),           // before place
           with(kWire, "place 1" + flat, "place 1" + flat + materials_17),                       // 17 on one part
           with(kWire, "cloth 3 ", "cloth 2 "),                                                  // cloth index
           with(kWire, "cloth 3 " + kCloth, "cloth 3"),                                          // cloth: no path
           with(kWire, "cloth 3 " + kCloth, "cloth 3 " + kCloth + " x"),                         // cloth: a word more
           with(kWire, "cloth 3 " + kCloth, "cloth 3 /" + std::string(255, 'x')),                // cloth path of 256
           with(kWire, "cloth 3 " + kCloth + "\n", "cloth 3 " + kCloth + "\ncloth 3 " + kCloth + "\n"), // twice
           with(with(kWire, "cloth 3 " + kCloth + "\n", ""), "place 3" + flat,
                "cloth 3 " + kCloth + "\nplace 3" + flat),                                       // before place
           with(kWire, "material 2 0 ", "cloth 2 " + kCloth + "\nmaterial 2 0 "),                // before a material
           with(kWire, "mod 4 ", "mod 3 "),                                                      // mod index
           with(kWire, "mod 4 Mods/HD-ATOOL_P", "mod 4"),                                        // mod: no label
           with(kWire, "mod 4 Mods/HD-ATOOL_P", "mod 4 Mods HD-ATOOL_P"),                        // mod: a word more
           with(kWire, "mod 4 Mods/HD-ATOOL_P", "mod 4 " + std::string(65, 'm')),                // label over 64
           with(kWire, "mod 4 Mods/HD-ATOOL_P\n", "mod 4 Mods/HD-ATOOL_P\nmod 4 x\n"),          // twice
           with(with(kWire, "mod 4 Mods/HD-ATOOL_P\n", ""), "names 4 Root\n",
                "names 4 Root\nmod 4 Mods/HD-ATOOL_P\n"),                                       // after names
           with(kWire, "cloth 3 " + kCloth + "\n", "mod 3 x\ncloth 3 " + kCloth + "\n"),        // mod before cloth
           kWire + "effects 0xC0FF 0x2f8\n",                                                     // effects on the wire
           kWire + "effects 0xC0FF 0x2f8\neffect 1 0x5000\n",                                   // and an effect
       })
    assert(!parse_table(bad, false));
  for (const std::string &bad : {
           with(kLocal, "read 0 0x1000 0xC1A55 0xAE5\n", ""),                       // no read line
           with(kLocal, "read 0 0x1000", "read 0 0x0"),                             // a null object
           with(kLocal, "read 0 0x1000 0xC1A55 0xAE5", "read 0 0x1000 0x0 0xAE5"),  // a null class
           with(kLocal, "0xC1A55 0xAE5", "0xC1A55 0x0"),                            // a null mesh
           with(kLocal, "read 0 0x1000", "read 0 1000"),                            // not hex
           with(kLocal, "read 0 0x1000", "read 0 0x12345678901234567"),             // over 64 bits
           with(kLocal, "read 2 0x1200", "read 0 0x1200"),                          // read index
           with(kLocal, "place 1 0 0 0 1 0 0 0 1 1 1\n",
                "place 1 0 0 0 1 0 0 0 1 1 1\nread 1 0x1100 0xc1a55 0xae6\n"),      // a follower's read line
           kSbt + kLocal,                                                           // an SBT line
           with(kLocal, "0xC0FF 0x2f8", "0x0 0x2f8"),                               // no effect class
           with(kLocal, "0x2f8", "0xff"),                                           // an offset under 0x100
           with(kLocal, "0x2f8", "0x1001"),                                         // over 0x1000
           with(kLocal, "0x2f8", "0x104"),                                          // not a multiple of 8
           with(kLocal, "0x2f8", "760"),                                            // not hex
           with(kLocal, "effects 0xC0FF 0x2f8", "effects 0xC0FF"),                  // no offset
           with(kLocal, "effect 1 ", "effect 0 "),                                  // k 0
           with(kLocal, "effect 19 ", "effect 65 "),                                // k over 64
           with(kLocal, "effect 1 0x5000\neffect 19 0x5100\n",
                "effect 19 0x5100\neffect 1 0x5000\n"),                             // a falling k
           with(kLocal, "effect 19 ", "effect 1 "),                                 // a repeated k
           with(kLocal, "effect 1 0x5000", "effect 1 0x0"),                         // a null system
           with(kLocal, "effect 1 0x5000", "effect 1 5000"),                        // not hex
           with(kLocal, "effect 1 0x5000", "effect 1 0x5000 0x1"),                  // a word too many
           with(kLocal, "effects 0xC0FF 0x2f8\n", ""),                              // effect without effects
           kLocal + "effects 0xC0FF 0x2f8\n",                                       // effects twice
           kLocal + "part 5 0 0 - 1 0 Extra -\nplace 5" + flat,                     // a part after them
           with(kLocal, "part 4 ", "effects 0xC0FF 0x2f8\npart 4 "),                // effects before the last part
       })
    assert(!parse_table(bad, true));
  // Effects named by path (fx lines): after the last part in both forms, before the capture's effect lines; kept as
  // read, a path the rule refuses dropped, the wire form carrying them at its end.
  const std::string fx_lines = "fx 20 /Game/Art/FX/Char/Monster/RavenHuman/NS_R.NS_R\nfx 21 /Game/a//b.b\n"
                               "fx 64 /Game/Mods/Queen/NS_Q.NS_Q\n";
  auto named = parse_table(with(kLocal, "effects 0xC0FF", fx_lines + "effects 0xC0FF"), true);
  using Paths = std::vector<std::pair<uint8_t, std::string>>;
  assert(named && named->fx_paths == (Paths{{20, "/Game/Art/FX/Char/Monster/RavenHuman/NS_R.NS_R"},
                                            {64, "/Game/Mods/Queen/NS_Q.NS_Q"}}));
  assert(named->fx.assets[19] == 0x5100 && format_table(*named) ==
         kWire + "fx 20 /Game/Art/FX/Char/Monster/RavenHuman/NS_R.NS_R\nfx 64 /Game/Mods/Queen/NS_Q.NS_Q\n");
  auto named_wire = parse_table(format_table(*named), false);
  assert(named_wire && named_wire->fx_paths == named->fx_paths && format_table(*named_wire) == format_table(*named));
  assert(parse_table(kWire + "fx 20 /Game/X/X.X\n", false)->fx_paths.size() == 1);
  assert(parse_table(with(kLocal, "effects 0xC0FF 0x2f8\neffect 1 0x5000\neffect 19 0x5100\n", "fx 20 /Game/X/X.X\n"),
                     true)->fx_paths.size() == 1); // fx lines and no effect lines.
  const std::string p256 = "/Game/" + std::string(250, 'p');
  for (const std::string &bad : {
           kWire + "fx 19 /Game/X/X.X\n",                         // a fixed entry
           kWire + "fx 65 /Game/X/X.X\n",                         // past kMaxEffectAssets
           kWire + "fx 0 /Game/X/X.X\n",                          // none
           kWire + "fx 21 /Game/X/X.X\nfx 20 /Game/Y/Y.Y\n",       // not rising
           kWire + "fx 20 /Game/X/X.X\nfx 20 /Game/Y/Y.Y\n",       // twice
           kWire + "fx 20 " + p256 + "\n",                         // a path over 255 bytes
           kWire + "fx 20 /Game/X/X.X 1\n",                       // a word too many
           kWire + "fx 20\n",                                     // no path
           kWire + "fx x /Game/X/X.X\n",                          // not a number
           kWire + "fx 20 /Game/X/X.X\npart 5 0 0 - 1 0 Extra -\nplace 5" + flat, // a part after them
           with(kWire, "part 4 ", "fx 20 /Game/X/X.X\npart 4 "),  // before the last part
           kWire + "effects 0xC0FF 0x2f8\n",                      // effect lines on the wire
       })
    assert(!parse_table(bad, false));
  assert(!parse_table(kLocal + "fx 20 /Game/X/X.X\n", true)); // After the capture's effect lines.
  assert(parse_table(kWire + "fx 20 /Game/" + std::string(244, 'p') + "." + "x\n", false)->fx_paths.empty());
  // Effects at their edges: offsets 0x100 and 0x1000, entry 32, none found, and no effect lines at all.
  const std::string no_effects = kLocal.substr(0, kLocal.find("effects "));
  assert(parse_table(with(kLocal, "0x2f8", "0x100"), true)->fx.asset == 0x100);
  assert(parse_table(with(kLocal, "0x2f8", "0x1000"), true)->fx.asset == 0x1000);
  assert(parse_table(with(kLocal, "effect 19 ", "effect 32 "), true)->fx.assets[32] == 0x5100);
  assert(parse_table(with(kLocal, "effect 19 ", "effect 64 "), true)->fx.assets[64] == 0x5100);
  assert(!parse_table(with(kLocal, "effect 19 ", "effect 65 "), true));
  // A system named under the same generation reaches the session's effect read in place; a new generation does not.
  auto fx_was = parse_table(kLocal, true), fx_now = parse_table(with(kLocal, "effect 19 ", "effect 20 "), true);
  assert(fx_was && fx_now && !fx_handover(*fx_was, *fx_was) && fx_handover(*fx_was, *fx_now));
  fx_now->generation += 1;
  assert(!fx_handover(*fx_was, *fx_now));
  auto none_found = parse_table(no_effects + "effects 0xC0FF 0x2f8\n", true);
  assert(none_found && none_found->fx.cls == 0xc0ff && none_found->fx.assets == decltype(none_found->fx.assets){});
  auto no_read = parse_table(no_effects, true);
  assert(no_read && !no_read->fx.cls && format_table(*no_read) == kWire);
  // The edges just inside, and the forms the rules allow.
  assert(parse_table(with(kWire, "generation 100001", "generation 9007199254740992"), false));
  const std::string map_128 = "/" + std::string(127, 'a');
  assert(wire_table(with(kWire, "/game/art/bg/worldmap/level_p/e04", map_128)).map == map_128);
  assert(parse_table(with(kWire, "map /game/art/bg/worldmap/level_p/e04", "map /"), false));
  assert(kMaxParts == 32 && wire_table(full).eve.size() == kMaxParts);
  assert(parse_table(with(kWire, "SBHair", std::string(64, 'n')), false));
  assert(parse_table(with(kWire, "1.5 -2", "100000 -2"), false));
  assert(parse_table(with(kWire, "place 1 0 0 0 1", "place 1 0 0 0 0.95"), false));
  assert(parse_table(with(kWire, "0.25 1 1 1", "0.25 1 -100 1"), false));
  // Materials: 16 on a follower up to slot 63, a path of 255 bytes, one the rule refuses dropped from the wire form.
  auto follower = wire_table(with(kWire, "place 1" + flat, "place 1" + flat + materials_16));
  assert(follower.look[1].materials.size() == 16 && follower.look[1].materials.back().first == 63);
  assert(format_table(follower) == with(kWire, "place 1" + flat, "place 1" + flat + materials_16));
  const std::string p255_material = "/Game/Art/Character/" + std::string(33, 'F') + "/" + std::string(100, 'M') + "." +
                                    std::string(100, 'M');
  assert(wire_table(with(kWire, kTail, p255_material)).look[2].materials[1].second == p255_material);
  auto dropped = wire_table(with(kWire, "material 2 0 " + kTypeB, "material 2 0 /Game/X.X"));
  assert(dropped.look[2].materials == (Materials{{3, kTail}}));
  assert(format_table(dropped) == with(kWire, "material 2 0 " + kTypeB + "\n", ""));
  // Material lines (5), effect slots (6), channel 2 (7), chat (8), deltas (9), scale (10), same-place enemies (11).
  assert(kSbt == "SBT 33\n");
  // Text that is not canonical is read, and passed on in the canonical form only.
  auto loose = parse_table(with(kWire, "generation 100001", "generation 0100001"), false);
  assert(loose && format_table(*loose) == kWire);

  // The mesh path rule. The game's folders: base, NieR (DLC_1) and NIKKE (DLC_2) meshes, the base sword, 255 bytes. A
  // mod's: any folders under /Game, '-' in a name, 255 bytes too; the Lua gate decides whether one loads.
  const std::string folder = "/Game/Art/Character/" + std::string(33, 'F') + "/", asset = std::string(100, 'A');
  const std::string p255 = folder + asset + "." + asset, mod255 = "/Game/" + std::string(47, 'M') + p255.substr(53);
  assert(p255.size() == 255 && mod255.size() == 255);
  const std::string sword = "/Game/Art/Character/Weapon/Sword/CH_W_Sword_01/CH_W_Sword_01.CH_W_Sword_01",
                    dlc_12 = "/Game/DLC_12/Art/Character/PC/X/X.X";
  for (const std::string &good : {
           kBody, kFace, kNikke, kNier, p255, sword, dlc_12, kMods, mod255,
           std::string("/Game/OutfitMods/FooSuit/Meshes/SK_Foo-Suit.SK_Foo-Suit"),
           std::string("/Game/Mods/DekCNS_P/Textures/Eyes/T_EVE_EyeIris_Heart.T_EVE_EyeIris_Heart"),
           std::string("/Game/Mods/Art/Character/PC/X/X.X"),
           std::string("/Game/Art/Character/X.X"), // Folders Art and Character: a mod's form.
           std::string("/Game/DLC_123/Art/Character/PC/X/X.X"),
           std::string("/Game/Art/Character/PC/X-1/X.X"),
           std::string("/Game/Art/CharacterX/PC/X/X.X"),
           std::string("/Game/-/-.-"),
       })
    assert(path_allowed(good));
  for (const std::string &bad : {
           std::string("/Game/Art/Character/PC/../../Mods/X/X.X"),
           std::string("/Game/Art/Character/PC/..X/X.X"),
           std::string("/Game/Art/Character/PC//X/X.X"),
           std::string("/Game/Art/Character//PC/X.X"),
           std::string("/Game//X/X.X"),
           std::string("/Game/Art/Character/PC\\X/X.X"),
           "/Game/Art/Character/" + std::string(34, 'F') + "/" + asset + "." + asset, // 256 bytes
           "/Game/" + std::string(48, 'M') + p255.substr(53),                          // a mod's, 256 bytes
           std::string("/Game/Art/Character/PC/CH_P_EVE_52/CH_P_EVE_52_TypeB.CH_P_EVE_08"), // not its own asset
           std::string("/Game/Art/Character/PC/CH_P_EVE_52/CH_P_EVE_52_TypeB"),             // a package, no object
           std::string("/Game/Mods/DekCNS_P/ModActor.ModActor_C"),                          // a Blueprint class
           std::string("/Game/Mods/X/X.X:PersistentLevel"),                                 // a sub-object
           std::string("/Game/Art/Character/PC/X/X.X:Sub"),
           std::string("/Game/Art/Character/PC/X/X.X.X"),
           std::string("/Game/X.X"), // no folder
           std::string("/Game/Art/Character/PC/X/.X"),
           std::string("/Game/Art/Character/PC/X/"),
           std::string("/Game/Mods/HD+ATOOL/X.X"),
           std::string("/Game/Mods/HD ATOOL/X.X"),
           std::string("/Game/Mods/\xc3\xa9/X.X"),
           std::string("/game/art/character/pc/x/x.x"),
           std::string("Game/Art/Character/PC/X/X.X"),
           std::string("/Engine/Mods/X/X.X"),
           std::string("/Script/Engine.Actor"),
           std::string("-"),
           std::string(),
       }) {
    assert(!path_allowed(bad));
    // In a table, a refused path is no refusal: the part is drawn on a fallback.
    if (!bad.empty() && std::all_of(bad.begin(), bad.end(), [](char c) { return c > ' ' && c <= '~'; })) {
      auto t = parse_table(blade(bad), false);
      assert(t && t->look[4].path.empty() && format_table(*t) == blade("-"));
    }
  }
  assert(wire_table(blade(kNier)).look[4].path == kNier);
  assert(wire_table(blade("/" + std::string(60000, 'x'))).look[4].path.empty()); // Long, under 64 KiB.
  // The cloth line: a path the rule refuses is dropped, the line with it; a 64-byte label is read.
  auto no_cloth = wire_table(with(kWire, "cloth 3 " + kCloth, "cloth 3 /Game/X.X"));
  assert(no_cloth.look[3].cloth.empty() && format_table(no_cloth) == with(kWire, "cloth 3 " + kCloth + "\n", ""));
  assert(wire_table(with(kWire, "cloth 3 " + kCloth, "cloth 3 " + kMods)).look[3].cloth == kMods);
  const std::string label_64(64, '~');
  assert(wire_table(with(kWire, "mod 4 Mods/HD-ATOOL_P", "mod 4 " + label_64)).look[4].label == label_64);
  // Both on one part, in their order, on a leader too.
  const std::string both = with(kWire, "names 2 ", "cloth 2 " + kCloth + "\nmod 2 Hair\nnames 2 ");
  auto on_hair = wire_table(both);
  assert(on_hair.look[2].cloth == kCloth && on_hair.look[2].label == "Hair" && format_table(on_hair) == both);
  assert(same_layout(*wire, on_hair) && same_layout(*wire, no_cloth)); // Never the layout.

  // Value lines: each kind read, in its place; a changed value keeps the layout.
  const std::vector<Value> &colour = wire->look[0].values;
  assert(colour.size() == 3 && !wire->ignored && !local->ignored);
  assert(colour[0].kind == 'v' && colour[0].slot == 2 && colour[0].name == "RootColor" && colour[0].x[0] == 1 &&
         colour[0].x[1] == .1f && colour[0].x[3] == 1);
  assert(colour[1].kind == 's' && colour[1].name == "Iris~UV~Radius" && colour[1].x[0] == .5f);
  assert(colour[2].kind == 't' && colour[2].path == kIris);
  assert(same_layout(*wire, wire_table(with(kWire, "Radius 0.5", "Radius 2"))));
  // Ignored one at a time, the table still taken without it: nan, inf, past the bound, past a float, not a number, too
  // many or too few numbers, another kind, another part, a slot past the last, not a number or with no kept material
  // (2 none, 1 dropped by the path rule), a name too long, a path the rule refuses, a repeat, too short a line.
  const std::string hair_tail = "material 2 3 " + kTail + "\n", good_one = "value 2 0 s Good 1\n";
  const std::string with_good = with(kWire, hair_tail, hair_tail + good_one);
  const std::string on_dropped = with(with_good, "material 2 0 " + kTypeB + "\n",
                                      "material 2 0 " + kTypeB + "\nmaterial 2 1 /Game/X.X\n");
  for (const std::string &bad : std::vector<std::string>{
           "value 2 0 s X nan\n", "value 2 0 s X inf\n", "value 2 0 s X 1e6\n", "value 2 0 s X -100001\n",
           "value 2 0 s X 1e-300\n", "value 2 0 s X 1e300\n", "value 2 0 s X one\n", "value 2 0 s X 1 2\n",
           "value 2 0 v X 1 2 3\n", "value 2 0 v X 1 2 3 nan\n", "value 2 0 q X 1\n", "value 2 0 ss X 1\n",
           "value 1 0 s X 1\n", "value 2 64 s X 1\n", "value 2 x s X 1\n", "value 2 2 s X 1\n", "value 2 1 s X 1\n",
           "value 2 0 s " + std::string(65, 'n') + " 1\n", "value 2 0 t X /Engine/Transient.T\n",
           "value 2 0 t X /Game/A/B.C\n", "value 2 0 s Good 2\n", "value\n", "value 2 0 s\n"}) {
    const Table got = wire_table(with(on_dropped, good_one, good_one + bad));
    assert(got.ignored == 1 && got.look[2].values.size() == 1 && got.look[2].values[0].name == "Good" &&
           format_table(got) == with_good);
  }
  const Table falling = wire_table(with(kWire, hair_tail, hair_tail + "value 2 3 s A 1\nvalue 2 0 s B 1\n"));
  assert(falling.ignored == 1 && falling.look[2].values.size() == 1 && falling.look[2].values[0].slot == 3);
  // Out of its place it is an unknown line, as any.
  assert(!parse_table(with(kWire, "names 0 ", "cloth 0 " + kCloth + "\nvalue 0 2 s A 1\nnames 0 "), false));
  assert(!parse_table(kWire + "value 4 0 s A 1\n", false));
  // The caps: 32 a slot, 512 a table; and thousands of bad lines are only a count.
  std::string slot_33, table_528 = kSbt + "generation 1\nmap /m\npart 0 - - - 1 1 Body " + kBody + "\n", junk;
  for (int k = 0; k < 33; ++k)
    slot_33 += "value 2 0 s N" + std::to_string(k) + " 1\n";
  const Table capped = wire_table(with(kWire, hair_tail, hair_tail + slot_33));
  assert(capped.look[2].values.size() == 32 && capped.ignored == 1);
  for (int k = 0; k < 16; ++k)
    table_528 += "material 0 " + std::to_string(k) + " " + kSkin + "\n";
  for (int k = 0; k < 16; ++k)
    for (int n = 0; n < 33; ++n)
      table_528 += "value 0 " + std::to_string(k) + " s N" + std::to_string(n) + " 1\n";
  const Table many = wire_table(table_528 + "names 0 Root\n");
  assert(many.look[0].values.size() == kMaxValues && many.ignored == 16 * 33 - kMaxValues);
  for (int k = 0; k < 3000; ++k)
    junk += "value 2 0 s X nan\n";
  const Table flood = wire_table(with(kWire, hair_tail, hair_tail + junk));
  assert(flood.ignored == 3000 && format_table(flood) == kWire);

  // Hide lines: read in their place, any slot (overridden or not), never the layout.
  assert(wire->look[0].hidden == ((uint64_t(1) << 1) | (uint64_t(1) << 5) | (uint64_t(1) << 63)));
  assert(same_layout(*wire, wire_table(with(kWire, "hide 0 1 5 63\n", ""))));
  // Ignored one at a time, the table still taken without it: a slot past the last, not rising, repeated, not a number,
  // no slot, another part, a second hide line.
  const std::string hide_one = "hide 2 0\n";
  const std::string with_shape = with(kWire, hair_tail, hair_tail + hide_one);
  for (const auto &[after, bad] : std::vector<std::pair<std::string, std::string>>{
           {"", "hide 2 64\n"}, {"", "hide 2 3 1\n"}, {"", "hide 2 1 1\n"}, {"", "hide 2 x\n"}, {"", "hide 2\n"},
           {"", "hide 1 0\n"}, {hide_one, "hide 2 4\n"}}) {
    const std::string text =
        after.empty() ? with(with_shape, hide_one, bad + hide_one) : with(with_shape, after, after + bad);
    const Table got = wire_table(text);
    assert(got.ignored == 1 && got.look[2].hidden == 1 && format_table(got) == with_shape);
  }
  // Out of its place a hide line is an unknown line, as is a shape key's line (no ghost part could draw one).
  assert(!parse_table(with(kWire, "cloth 3 " + kCloth + "\n", "cloth 3 " + kCloth + "\nhide 3 0\n"), false));
  assert(!parse_table(with(with_shape, hide_one, hide_one + "morph 2 Good 1\n"), false));
  // All 64 slots in one line.
  std::string all_slots = "hide 2";
  for (int k = 0; k < 64; ++k)
    all_slots += " " + std::to_string(k);
  const Table every = wire_table(with(kWire, hair_tail, hair_tail + all_slots + "\n"));
  assert(every.ignored == 0 && every.look[2].hidden == ~uint64_t(0));
  assert(wire_table(format_table(every)).look[2].hidden == ~uint64_t(0));
  // Values grow as read back too (".1" again), past what the places alone would leave room for: refused here. 897
  // bones keep each pose of these tables under kMaxPose (pose_size), so only the text refuses them.
  std::string growing = kSbt + "generation 1\nmap /m\npart 0 - - - 1 897 Body " + kBody + "\n";
  for (int k = 0; k < 8; ++k)
    growing += "material 0 " + std::to_string(k) + " " + kSkin + "\n";
  for (int k = 0; k < 8; ++k)
    for (int n = 0; n < 32; ++n) // 256 values grow 9,216 bytes, more than the places of kMaxParts parts (4,480).
      growing += "value 0 " + std::to_string(k) + " v N" + std::to_string(n) + " .1 .1 .1 .1\n";
  growing += "names 0";
  for (int b = 0; b < 897; ++b)
    growing += " " + std::string(58, 'b');
  growing += "\n";
  assert(growing.size() + kMaxParts * 10 * 14 <= kMaxTable && !parse_table(growing, false));

  // Under 64 KiB as read but over it as the wire form (".1" comes back as "0.100000001"): refused, as a peer could
  // not read it back. The same table with floats that do not grow passes. The longest map and part name make up for
  // the bones the event slots took.
  std::string near_cap = kSbt + "generation 1\nmap /" + std::string(127, 'm') + "\npart 0 - - - 1 897 " +
                         std::string(64, 'o') + " " + p255 + "\nnames 0";
  for (int b = 0; b < 897; ++b)
    near_cap += " " + std::string(64, 'b');
  near_cap += "\n";
  for (int i = 1; i < 16; ++i)
    near_cap += "part " + std::to_string(i) + " 0 0 " + std::string(64, 's') + " 1 0 " + std::string(64, 'n') + " " +
                p255 + "\nplace " + std::to_string(i) + " .1 0 0 .995 0 0 0 1 1 1\n";
  std::string still = near_cap;
  for (size_t at; (at = still.find(" .1 0 0 .995")) != std::string::npos;)
    still.replace(at, 12, " 0 0 0 1");
  assert(near_cap.size() <= kMaxTable && !parse_table(near_cap, false));
  assert(format_table(wire_table(still)).size() <= kMaxTable && pose_size(wire_table(still)) == 16381);

  // The display file: part 0 on a 4-bone fallback mapped by name, the hair driven as it came, the blade left out.
  const std::string display = "display 100001\n"
                              "mailbox 0x2000 0x5c0\n"
                              "drive 0 0x3000 0xc2 0xa08 4\n"
                              "remap 0 0 1 -1 2\n"
                              "drive 2 0x3200 0xC2 0xae7 2\n";
  auto d = parse_display(display, *wire);
  assert(d && d->generation == 100001 && d->mailbox == 0x2000 && d->mailbox_class == 0x5c0);
  assert(d->puppet.size() == 5 && d->remap.size() == 5);
  const Part &p = d->puppet[0], &h = d->puppet[2];
  assert(p.object == 0x3000 && p.cls == 0xc2 && p.mesh == 0xa08 && p.bones == 4 && p.leader);
  assert(d->remap[0] == (std::vector<int16_t>{0, 1, -1, 2}));
  assert(h.object == 0x3200 && h.cls == 0xc2 && h.bones == 2 && d->remap[2].empty());
  assert(!d->puppet[1].object && !d->puppet[3].object && !d->puppet[4].object); // Followers, and the blade not drawn.
  auto direct = parse_display("display 100001\nmailbox 0x2000 0x5c0\ndrive 0 0x3000 0xc2 0xae5 3\n", *wire);
  assert(direct && direct->remap[0].empty());
  for (uint64_t box : d->effects)
    assert(!box); // No effects line: no boxes.
  // The effect boxes, right after the mailbox: each its own, never 0 or the mailbox.
  const std::string boxes = "effects 0x2100 0x2200 0x2300 0x2400 0x2500 0x2600\n",
                    display_fx = with(display, "0x5c0\n", "0x5c0\n" + boxes);
  auto fx = parse_display(display_fx, *wire);
  assert(fx && fx->effects[0] == 0x2100 && fx->effects[1] == 0x2200 && fx->effects[2] == 0x2300 &&
         fx->effects[3] == 0x2400 && fx->effects[4] == 0x2500 && fx->effects[5] == 0x2600 &&
         fx->puppet[0].object == 0x3000);
  for (const std::string &bad : {
           with(display, "0x5c0\n", "0x5c0\n" + boxes + boxes),                   // twice
           with(display, "display 100001\n", "display 100001\n" + boxes),         // before the mailbox
           display + boxes,                                                       // after the drive lines
           with(display, "drive 2 ", boxes + "drive 2 "),                         // between them
           with(display_fx, "0x2300", "0x2100"),                                  // a repeated box
           with(display_fx, "0x2400", "0x2000"),                                  // the mailbox
           with(display_fx, "0x2200", "0x0"),                                     // a null box
           with(display_fx, " 0x2600", ""),                                       // five boxes
           with(display_fx, "0x2600", "0x2600 0x2700"),                           // seven
           with(display_fx, "0x2600", "0x2500"),                                  // the last one repeated
           with(display_fx, "0x2400", "2400"),                                    // not hex
       })
    assert(!parse_display(bad, *wire));
  for (const std::string &bad : {
           with(display, "display 100001", "display 100000"),                       // a stale generation
           with(display, "display 100001\n", ""),                                   // no display line
           with(display, "mailbox 0x2000 0x5c0\n", ""),                             // no mailbox
           with(display, "mailbox 0x2000", "mailbox 0x0"),                          // a null mailbox
           with(display, "0x2000 0x5c0", "0x2000 0x0"),                             // a null mailbox class
           display + "drive 2 0x3300 0xc2 0xae7 2\n",                               // a repeated index
           with(display, "-1 2\n", "-1 3\n"),                                       // a remap past the remote bones
           with(display, "0 1 -1", "0 1 -2"),                                       // a remap under -1
           with(display, "remap 0 0 1 -1 2", "remap 0 0 1 -1"),                     // a remap short of the bones
           with(display, "remap 0 0 1 -1 2", "remap 0 0 1 -1 2 2"),                 // a remap past the bones
           with(display, "0xae7 2", "0xae7 3"),                                     // a direct drive's count
           with(display, "drive 0 0x3000 0xc2 0xa08 4\nremap 0 0 1 -1 2\n", ""),    // no part 0
           display + "drive 1 0x3100 0xc2 0xae6 1\nremap 1 -1\n",                   // a follower
           display + "drive 5 0x3500 0xc2 0xae6 1\n",                               // no such part
           with(display, "drive 0 0x3000", "drive 0 0x0"),                          // a null object
           with(display, "0x3000 0xc2", "0x3000 0x0"),                              // a null class
           with(display, "0xc2 0xa08", "0xc2 0x0"),                                 // a null mesh
           with(display, "0xa08 4\nremap 0 0 1 -1 2", "0xa08 0\nremap 0"),          // no bones
           with(display, "remap 0 ", "remap 2 "),                                   // a remap for another part
           with(display, "drive 0 0x3000 0xc2 0xa08 4\nremap 0 0 1 -1 2\n",
                "remap 0 0 1 -1 2\ndrive 0 0x3000 0xc2 0xa08 4\n"),                 // a remap before its drive
           display + "bogus\n",                                                     // an unknown line
           display.substr(0, display.size() - 1),                                   // cut short
           display + "remap\n",                                                     // a remap of one word, last
           display + "drive 4 0x3400 0xc2 0xae8 18446744073709551615\nremap\n",     // > kMaxBones
       })
    assert(!parse_display(bad, *wire));

  // A display fits only the layout it was checked against. A part hung elsewhere, shown, hidden or placed elsewhere
  // keeps the ghost; a part more, a leader's bones, a follower's leader or a mesh is a new ghost, generation or not.
  assert(same_layout(*wire, wire_table(with(kWire, "SC_SwordingPoint 1", "SC_Back 0"))));
  assert(same_layout(*wire, wire_table(with(kWire, "1.5 -2 0.25", "3 -2 0.25"))));
  assert(!same_layout(*wire, wire_table(kWire + "part 5 0 0 - 1 0 Extra -\nplace 5" + flat)));
  assert(!same_layout(*wire, wire_table(with(with(kWire, " 1 2 SBHair", " 1 1 SBHair"), "Bip001-Head Hair_01\n",
                                             "Bip001-Head\n"))));
  assert(!same_layout(*wire, wire_table(with(kWire, "part 3 2 2", "part 3 0 2"))));
  assert(!same_layout(*wire, wire_table(with(kWire, "SBPonytail " + kNier, "SBPonytail " + kNikke))));
  assert(!same_layout(*wire, Table()));
  assert(same_layout(*wire, dropped)); // Materials change only with a new generation, and never the layout.

  // Fuzz: mutated wire tables and capture files never crash, and whatever is accepted formats to a wire form that
  // reads back to the same table and the same bytes, with only allowed paths in it.
  std::mt19937_64 rng(11);
  std::uniform_int_distribution<int> any(0, 255);
  const std::string alphabet = "0123456789-.e /\n_x0";
  auto mutate = [&](std::string text) { // One to three bytes changed, added or removed, mostly from the grammar's own.
    for (int edits = 1 + any(rng) % 3; edits--;) {
      size_t at = size_t(any(rng) * 256 + any(rng)) % text.size();
      char c = any(rng) % 8 ? alphabet[size_t(any(rng)) % alphabet.size()] : char(any(rng));
      switch (any(rng) % 4) {
      case 0: text.insert(text.begin() + long(at), c); break;
      case 1: text.erase(at, 1); break;
      default: text[at] = c;
      }
    }
    return text;
  };
  size_t accepted = 0;
  const std::string morph_wire = with_morphs() + kFollower + "morphs 2 Blink\n",
                    morph_local = with(kFreeLocal, "names 0 a b\n", "names 0 a b\nmorphs 0 EyeL_Up EyeL_Down Smile\n") +
                                  kFollower + "morphs 2 Blink\nmorph_read 2 0x5000\n";
  const std::string *seeds_of[2][3] = {{&kWire, &kFreeTable, &morph_wire},
                                       {&kLocal, &kFreeLocal, &morph_local}}; // [local][plain, free, morphs]
  for (int round = 0; round < 200000; ++round) {
    const bool is_local = round % 2;
    auto t = parse_table(mutate(*seeds_of[is_local][round / 2 % 3]), is_local);
    if (!t)
      continue;
    ++accepted;
    const std::string canonical = format_table(*t);
    auto again = parse_table(canonical, false);
    assert(again && !again->ignored && same(*again, *t, false) && format_table(*again) == canonical);
    assert(is_local || !t->fx.cls);
    for (size_t k = 0; k < t->fx_paths.size(); ++k)
      assert(t->fx_paths[k].first > kFixedEffects && t->fx_paths[k].first <= kMaxEffectAssets &&
             (!k || t->fx_paths[k].first > t->fx_paths[k - 1].first) && path_allowed(t->fx_paths[k].second));
    assert(!t->fx.assets[0] && (t->fx.cls ? t->fx.asset >= 0x100 && t->fx.asset <= 0x1000 && t->fx.asset % 8 == 0
                                          : !t->fx.asset && t->fx.assets == decltype(t->fx.assets){}));
    for (size_t i = 0; i < t->eve.size(); ++i) // A free part is a leader after part 0, hung from nothing.
      assert((!t->eve[i].free || (i && t->eve[i].leader && t->look[i].parent == -1)) &&
             (!t->look[i].light || (is_local && t->eve[i].free)));
    for (size_t i = 0; i < t->eve.size(); ++i) // A morph_read line names a follower's own weights, locally.
      assert(t->look[i].morphs.size() <= kMaxPartMorphs &&
             (!t->look[i].morph_read || (is_local && !t->eve[i].leader && !t->look[i].morphs.empty())));
    assert(morph_count(*t) <= kMaxMorphs);
    for (const Look &l : t->look) {
      assert((l.path.empty() || path_allowed(l.path)) && (l.cloth.empty() || path_allowed(l.cloth)));
      assert(l.label.size() <= kMaxWord);
      for (const auto &[slot, path] : l.materials)
        assert(slot < kMaxSlots && path_allowed(path));
    }
  }
  std::printf("pose_table: fuzz accepted %zu of 200000 mutated tables, each re-formatted to the same bytes\n",
              accepted);

  // The path rule alone, fuzzed: mutated paths of both families pass exactly when a second reading of the rule does
  // (/Game, one or more folders, the asset, then '.' and the asset's name again; names of A-Z a-z 0-9 _ -; 255 bytes).
  const std::regex rule(R"(/Game(/[A-Za-z0-9_-]+)+/([A-Za-z0-9_-]+)\.\2)");
  const std::string seeds[] = {kBody, kMods, kNikke, p255, mod255, "/Game/A/B.B", "/Game/Mods/DekCNS_P/T/T_X.T_X"};
  const std::string path_bytes = "/.-_aZ09:\\ ";
  size_t passed = 0;
  for (int round = 0; round < 100000; ++round) {
    std::string path = seeds[size_t(round) % (sizeof seeds / sizeof seeds[0])];
    for (int edits = 1 + any(rng) % 3; edits--;) {
      const size_t at = size_t(any(rng) * 256 + any(rng)) % (path.size() + 1);
      const char c = any(rng) % 8 ? path_bytes[size_t(any(rng)) % path_bytes.size()] : char(any(rng));
      if (any(rng) % 3 == 0 && at < path.size())
        path.erase(at, 1);
      else
        path.insert(path.begin() + long(at), c);
    }
    const bool allowed = path_allowed(path);
    assert(allowed == (path.size() <= kMaxPath && std::regex_match(path, rule)));
    passed += allowed;
  }
  std::printf("pose_table: fuzz passed %zu of 100000 mutated paths, each as a second reading of the rule says\n",
              passed);

  // The display file too: an accepted one drives part 0 and remote leaders only, each on the remote bones or on a remap
  // as long as its mesh's bones, every entry a remote bone or -1.
  size_t drawn = 0;
  for (int round = 0; round < 100000; ++round) {
    auto got = parse_display(mutate(round % 2 ? display_fx : display), *wire);
    if (!got)
      continue;
    ++drawn;
    assert(got->puppet.size() == 5 && got->remap.size() == 5 && got->puppet[0].object);
    const uint64_t *box = got->effects; // None, or six of their own.
    for (size_t n = 0; n < kEffectSlots; ++n)
      assert(!box[0] ? !box[n] : box[n] && box[n] != got->mailbox && std::count(box, box + kEffectSlots, box[n]) == 1);
    for (uint64_t free : got->free_box)
      assert(!free); // kWire has no free part.
    for (size_t i = 0; i < 5; ++i) {
      const Part &part = got->puppet[i];
      const std::vector<int16_t> &map = got->remap[i];
      assert(!part.object ||
             (wire->eve[i].leader && (map.empty() ? part.bones == wire->eve[i].bones : map.size() == part.bones)));
      for (int16_t k : map)
        assert(part.object && k >= -1 && k < int(wire->eve[i].bones));
    }
  }
  std::printf("pose_table: fuzz accepted %zu of 100000 mutated display files, all within the remote table\n", drawn);
  std::puts("pose_table_test: all passed");
}
