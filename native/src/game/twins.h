// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The co-op saves' files (AUTO-COOP-SAVE §4.2): StellarBladeCoop0N.sav, the co-op copy of the player's own
// StellarBladeSave0N.sav, made by the worker at the title before the game's save name is switched (game/slot.h).
//
// A copy reads the player's save between two stats (a torn read is read again once), checks it as the game does (EVAS,
// version 1, GVAS, CRC-32), writes it beside the copy as .coop-tmp (a name Steam Cloud never syncs), renames it over
// the copy and reads it back. StellarCoopSaves.txt holds, per slot, the copy's size and write time after the rename and
// those of the save it came from: a copy that still matches its line is untouched and follows the player's save; one
// that does not, or has no line, was played in co-op and is never replaced. A missing or bad manifest keeps every copy.
// The manifest is written after each copy, so a pass stopped half way never leaves a new copy without its line.
// A refresh (saves refresh N) replaces one slot's copy even when it was played, after a backup of that copy into a new
// folder of the backups' folder. A plant (coop shortcut load, game/shortcut_load.h) writes a save the mod built as one
// slot's copy the same way, while the game uses the copies, and gives it no manifest line, so it counts as played; it
// leaves a mark beside that copy (StellarCoopShortcut0N.txt), which only a later copy of the player's own save there
// removes.
// An export (saves export N M) goes the other way: co-op slot N's copy, read and checked as a copy's source is, and
// refused while it holds what the game without the mod does not know (mod_only) or is a developer save a plant wrote
// (its mark, or developer()), replaces the player's StellarBladeSave0M.sav after a backup of that save; the bytes are
// never changed, the manifest is left as it is.
// Whenever there is no manifest (the first conversion, or one removed since), every StellarBlade*.sav of the account is
// copied into a new folder of %LOCALAPPDATA%\SB\Saved\StellarCoopBackups, outside the synced folder, and read back,
// before any copy is written; the manifest is written as soon as that backup is whole, so a pass stopped after it
// never backs up again. A folder with no save of the player's gets no pass at all, so nothing is written there.
//
// Every write goes through a name check: in the account's folder only the copies, their temporary files, the manifest,
// the plants' marks, the shared quests' record of each co-op slot (StellarCoopQuests0N.txt, game/quests/engine.h's
// Worker) and its SBO session record (StellarCoopSBO0N.bin, game/sbo_record.h); in the backup folder only
// StellarBlade*.sav names. The player's saves are only ever read, except by the
// export's one write, behind a check of its own (exportable).
//
// Switch drives a conversion one job per worker pass and switches the name at its end, at the title only. No Windows
// types: the file functions (Fs) come from the caller, Windows in glue/steam.cpp, a temporary folder in
// tests/native/game/twins_test.cpp:
//   Stat stat(name); bool read(name, out, max); bool write(name, bytes); bool rename(from, to); bool remove(name);
//   std::vector<std::string> list(); std::string backup_dir(); bool backup_write(name, bytes);
//   bool backup_read(name, out, max);
// where every name is a file name in the account's folder (backup_*: in the backup folder backup_dir made, whose path
// it returns, or empty when it could not make one), read fails when the file is missing, unreadable or over max bytes,
// and write creates or truncates and flushes.
#pragma once

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <string>
#include <utility>
#include <vector>

#include "link/protocol.h" // number(), split(), SavesAsk
#include "game/slot.h"     // Saves, not_title()

namespace coop::twins {

constexpr int kSlots = slot::kSlots;
constexpr size_t kMaxSave = 64 << 20; // The game's are 2 to 20 MB.
constexpr size_t kMaxManifest = 4096, kMaxBackups = 64;
constexpr char kManifest[] = "StellarCoopSaves.txt", kTemp[] = ".coop-tmp";

struct Stat {
  bool exists = false;
  uint64_t size = 0, time = 0; // time: the last write time, as the file system gives it.
};
inline bool same(const Stat &a, const Stat &b) { return a.exists && b.exists && a.size == b.size && a.time == b.time; }

inline std::string main_name(int n) { return "StellarBladeSave0" + std::to_string(n) + ".sav"; }
inline std::string twin_name(int n) { return "StellarBladeCoop0" + std::to_string(n) + ".sav"; }
// The shared quests' record beside co-op slot n: a .txt, which Steam Cloud never syncs.
inline std::string quests_name(int n) { return "StellarCoopQuests0" + std::to_string(n) + ".txt"; }
// A plant's mark beside co-op slot n: the copy there is a developer save coop shortcut load wrote, played since or not.
// A .txt too.
inline std::string shortcut_name(int n) { return "StellarCoopShortcut0" + std::to_string(n) + ".txt"; }
// The SBO session record beside co-op slot n (game/sbo_record.h): a .bin, which Steam Cloud never syncs either.
inline std::string sidecar_name(int n) { return "StellarCoopSBO0" + std::to_string(n) + ".bin"; }

// The only names written, renamed onto or removed in the account's folder.
inline bool writable(const std::string &name) {
  for (int n = 0; n < kSlots; ++n)
    if (name == twin_name(n) || name == twin_name(n) + kTemp || name == quests_name(n) ||
        name == quests_name(n) + kTemp || name == shortcut_name(n) || name == shortcut_name(n) + kTemp ||
        name == sidecar_name(n) || name == sidecar_name(n) + kTemp)
      return true;
  return name == kManifest || name == std::string(kManifest) + kTemp;
}
// The only calls that write, rename or remove in the account's folder, each behind the name check.
template <class Fs> bool write(Fs &fs, const std::string &name, const std::string &bytes) {
  return writable(name) && fs.write(name, bytes);
}
template <class Fs> bool rename(Fs &fs, const std::string &from, const std::string &to) {
  return writable(from) && writable(to) && fs.rename(from, to);
}
template <class Fs> void remove(Fs &fs, const std::string &name) {
  if (writable(name))
    fs.remove(name);
}
// A whole file: written beside, then renamed over it; the temporary file goes on a failure.
template <class Fs> bool put(Fs &fs, const std::string &name, const std::string &bytes) {
  const std::string temp = name + kTemp;
  if (write(fs, temp, bytes) && rename(fs, temp, name))
    return true;
  remove(fs, temp);
  return false;
}
// The export's names (saves export): the player's saves and their temporary files. Only put_own writes them.
inline bool exportable(const std::string &name) {
  for (int n = 0; n < kSlots; ++n)
    if (name == main_name(n) || name == main_name(n) + kTemp)
      return true;
  return false;
}
// The export's one write: the player's save m whole, written beside, then renamed over it; the temporary file goes on a
// failure, which leaves the save as it was.
template <class Fs> bool put_own(Fs &fs, int m, const std::string &bytes) {
  const std::string name = main_name(m), temp = name + kTemp;
  if (!exportable(name) || !exportable(temp))
    return false;
  if (fs.write(temp, bytes) && fs.rename(temp, name))
    return true;
  fs.remove(temp);
  return false;
}
// The only names written in a backup folder: a StellarBlade*.sav file of the account (ASCII case ignored, as Windows
// names files), no folder in it.
inline bool backup_name(const std::string &name) {
  auto lower = [](std::string s) {
    for (char &c : s)
      if (c >= 'A' && c <= 'Z')
        c = char(c - 'A' + 'a');
    return s;
  };
  const std::string l = lower(name);
  return l.size() > 16 && !l.compare(0, 12, "stellarblade") && !l.compare(l.size() - 4, 4, ".sav") &&
         name.find_first_of("/\\:") == std::string::npos;
}

// zlib's CRC-32.
inline uint32_t crc32(const void *data, size_t n) {
  static const std::array<uint32_t, 256> table = [] {
    std::array<uint32_t, 256> t{};
    for (uint32_t i = 0; i < 256; ++i) {
      uint32_t c = i;
      for (int k = 0; k < 8; ++k)
        c = c & 1 ? 0xedb88320 ^ (c >> 1) : c >> 1;
      t[i] = c;
    }
    return t;
  }();
  uint32_t c = 0xffffffff;
  for (size_t i = 0; i < n; ++i)
    c = table[(c ^ static_cast<const uint8_t *>(data)[i]) & 0xff] ^ (c >> 8);
  return ~c;
}
// The game's own load check (tools/save_guard.py's game_save): EVAS, version 1, a GVAS body, then the little-endian
// CRC-32 of bytes [8, size - 4).
inline bool game_save(const std::string &b) {
  if (b.size() < 16 || b.compare(0, 4, "EVAS") || b[4] != 1 || b.compare(8, 4, "GVAS"))
    return false;
  uint32_t stored = 0;
  std::memcpy(&stored, b.data() + b.size() - 4, 4);
  return crc32(b.data() + 8, b.size() - 12) == stored;
}

// A name as a save's GVAS body holds it, an FName and an FString alike: its int32 length with the NUL, its ASCII
// characters, the NUL.
inline std::string fstring(const std::string &s) {
  const int32_t n = int32_t(s.size() + 1);
  return std::string(reinterpret_cast<const char *>(&n), 4) + s + '\0';
}
// A NameProperty field with its value: the field's name, the type's, the value's int64 size, no GUID, the value.
inline std::string name_field(const std::string &field, const std::string &value) {
  const int64_t size = int64_t(value.size() + 5);
  return fstring(field) + fstring("NameProperty") + std::string(reinterpret_cast<const char *>(&size), 8) + '\0' +
         fstring(value);
}
// The items the mod's rows add to the game's ItemTable (fight/bosses/lion_rows.lua, the Night Operation shop's): none
// of them is in the game's own tables.
struct ModItem {
  const char *alias, *name;
};
constexpr ModItem kModItems[] = {{"HP2Burst_Potion", "Burst Stimpack"},
                                 {"Buff_HP2MP", "Beta Stimpack"},
                                 {"Bullet_Shock", "Shock Bolt"},
                                 {"Money_NightOperation", "Beta Seed"}};
// coop mxiii's place: the Matrix XIII dungeon's map, and how every name of its rows starts. The game's tables have 162
// ZoneEnvSpawnTable rows named DLC02_, all in Zone_DLC02_10 to 40, and no ZoneCampTable row; the mod's camp there
// (DLC02_10_Camp_01, a full camp: world/maps/matrix13/mxiii_rows.h's kMxiiiPatches keep its CampType 3) and its rows
// (DLC02_10_EnvS_900, the kit 901 to 906) are named the same way, so no released-game save holds such a name as a camp.
constexpr char kMxiiiMap[] = "MXIII_P", kMxiiiRows[] = "DLC02_";
// The team shop's items (world/teamshop): every alias tools/teamshop_rows.py writes starts with it, so a new item needs
// no line here.
constexpr char kTeamItems[] = "SBOTeam_";
// The ammo SB ships in its const BulletItemSlotArray (rows/shock.h's kShippedBullets); rows/shock.h appends the Shock
// Bolt after them, so a selected ammo index of 5 or more is the Shock Bolt.
constexpr int32_t kShippedBullets = 5;
// The New Game+ snapshot: the NewGamePlusBaseData StructProperty, a copy of the inventory and the camps apart from the
// save as played, which playing on does not change (three saves of one account, months of play apart, hold it byte for
// byte). Its first byte and the end of its value, or the file's size twice when the save has none or its header reads
// out of range.
// struct_at: the first StructProperty named field at or after from, the same way: its first byte and the end of its
// value, or the file's size twice.
inline std::pair<size_t, size_t> struct_at(const std::string &b, const std::string &field, size_t from = 0) {
  const std::string head = fstring(field) + fstring("StructProperty");
  const size_t at = b.find(head, from);
  int64_t size = -1;
  int32_t name = -1;
  if (at != std::string::npos && at + head.size() + 12 <= b.size()) {
    std::memcpy(&size, b.data() + at + head.size(), 8);
    std::memcpy(&name, b.data() + at + head.size() + 8, 4);
  }
  // The value follows its int64 size, its struct's name (an FString), the GUID and the GUID's flag.
  const uint64_t end = uint64_t(at) + head.size() + 12 + uint64_t(name) + 17 + uint64_t(size);
  if (size < 0 || name < 0 || end > b.size())
    return {b.size(), b.size()};
  return {at, size_t(end)};
}
inline std::pair<size_t, size_t> snapshot(const std::string &b) { return struct_at(b, "NewGamePlusBaseData"); }
// What a save holds that the game without the mod does not know, for the export's refusal, or empty. Read from a
// released-game save, where every name is an FString: an item held, in the inventory or a pickup left in the world,
// is an ItemAlias field; a quick slot is a name in ItemQuickSlotArray; the selected ammo is BulletItemSlotIndex, an
// IntProperty indexing BulletItemSlotArray; the save's map is DataMap_FString's MapName entry, its camp
// DataMap_FString's CampAlias and the player's CampEnvSpawnAlias (the same ZoneEnvSpawnTable row in each of the user's
// 15 saves), and the last camps rested at the LastFullCamp- and LastSimplyCampEnvSpawnAlias fields, which only a rest
// at a camp of that kind changes. Any name of the dungeon's (kMxiiiRows) there counts: after the kit's activation they
// hold DLC02_10_EnvS_906, not the mod's first row. Every world and zone of the
// game's tables, Matrix XIII's DLCMatrix13 and Zone_DLC02_10 to 40 included, is in every save, and ItemOtaineSet keeps
// every item ever held, so neither counts. What the New Game+ snapshot holds is said apart: playing cannot clear it.
// The mod's quests, the prologue A Second Signal (Quest_Sub_MX13_00) and On Time (Quest_Sub_MX13_01,
// world/maps/matrix13/signal_rows.h's signal batch), count wherever their alias is: the save keys quests by alias, the
// tracked one included, and keeps a finished one's in CompleteQuestList, so no play takes them out.
// Matrix XIII's records (the mxrecords batch) count as well: the save keeps their unlock achievements and red dots by
// alias, and nothing takes a record out.
// A team shop item (kTeamItems) counts where the mod's items do, by any alias with the prefix, except in SBShopHistory,
// the game's record of limited buys (SBSaveGameData_ShopLimitedItemHistory: Purchase, a map from the shop to its
// items' ItemAlias and PurchaseCount). A buy adds to it through FUN_141cc48a0 when the ShopItemTable row's
// LimitedCount (+0x28) is above 0: FUN_141f4be40, which also skips a row whose ShopType (+0x14) is Sell (3), and
// FUN_141e28ff0. FUN_141cc48a0 only adds, so a sell leaves the name there. Its reader FUN_141cc49d0 gives a shop's
// count for a name.
// A team item counts while EVE holds it, as the refusal says.
inline std::string mod_only(const std::string &b) {
  const std::pair<size_t, size_t> kept = snapshot(b);
  // Where bytes at an offset are: 1 the save as played, 2 its New Game+ snapshot; where(bytes) ors them, 0 nowhere.
  auto in = [&kept](size_t at) { return at >= kept.first && at < kept.second ? 2 : 1; };
  auto where = [&](const std::string &bytes) {
    int w = 0;
    for (size_t at = b.find(bytes); at != std::string::npos; at = b.find(bytes, at + 1))
      w |= in(at);
    return w;
  };
  // Where a camp field's value is a row of the dungeon: head is the field up to the value, skip the bytes between.
  std::vector<size_t> camp_values; // Where those values start, which the dungeon's other names below leave out.
  auto cut = [&](const std::string &head, size_t skip) {
    int w = 0;
    for (size_t at = b.find(head); at != std::string::npos; at = b.find(head, at + 1)) {
      const size_t value = std::min<size_t>(at + head.size() + skip + 4, b.size()); // Past the FString's length.
      if (b.compare(value, sizeof kMxiiiRows - 1, kMxiiiRows) == 0)
        w |= in(at), camp_values.push_back(value);
    }
    return w;
  };
  // A NameProperty: its int64 size and the GUID's flag before the value.
  auto camp = [&](const char *field) { return cut(fstring(field) + fstring("NameProperty"), 9); };
  // The quick slots' arrays: their bodies, after the header (the names' type and no GUID), and where each is.
  std::vector<std::pair<std::string, int>> slots;
  const std::string head = fstring("ItemQuickSlotArray") + fstring("ArrayProperty");
  for (size_t at = b.find(head); at != std::string::npos; at = b.find(head, at + 1)) {
    const size_t body = at + head.size() + 8 + fstring("NameProperty").size() + 1;
    int64_t size = 0;
    if (body > b.size())
      break;
    std::memcpy(&size, b.data() + at + head.size(), 8);
    slots.push_back(
        {b.substr(body, size_t(std::min<int64_t>(std::max<int64_t>(size, 0), int64_t(b.size() - body)))), in(at)});
  }
  // The selected ammo: the IntProperty's value after its int64 size and no GUID.
  int shock = 0;
  const std::string ammo = fstring("BulletItemSlotIndex") + fstring("IntProperty");
  for (size_t at = b.find(ammo); at != std::string::npos && at + ammo.size() + 13 <= b.size();
       at = b.find(ammo, at + 1)) {
    int32_t index = 0;
    std::memcpy(&index, b.data() + at + ammo.size() + 9, 4);
    if (index >= kShippedBullets)
      shock |= in(at);
  }
  // The team shop's items: an FString whose characters start at `at` of s with kTeamItems, its length before them
  // ending on its NUL, kept once by where (w).
  std::vector<std::string> team[3];
  auto team_item = [&team](const std::string &s, size_t at, int w) {
    int32_t n = 0;
    if (at < 4 || at > s.size() || s.compare(at, sizeof kTeamItems - 1, kTeamItems))
      return;
    std::memcpy(&n, s.data() + at - 4, 4);
    if (n <= int32_t(sizeof kTeamItems) || at + size_t(n) > s.size() || s[at + size_t(n) - 1] != 0)
      return;
    const std::string alias = s.substr(at, size_t(n) - 1);
    for (int i : {1, 2})
      if ((w & i) && std::find(team[i].begin(), team[i].end(), alias) == team[i].end())
        team[i].push_back(alias);
  };
  // The records of limited buys, whose names the team items leave out.
  std::vector<std::pair<size_t, size_t>> bought;
  for (auto h = struct_at(b, "SBShopHistory"); h.first < b.size(); h = struct_at(b, "SBShopHistory", h.first + 1))
    bought.push_back(h);
  auto in_bought = [&bought](size_t at) {
    return std::any_of(bought.begin(), bought.end(), [at](const auto &h) { return at >= h.first && at < h.second; });
  };
  // An ItemAlias NameProperty's value: its int64 size and the GUID's flag, then the FString's length.
  const std::string field = fstring("ItemAlias") + fstring("NameProperty");
  for (size_t at = b.find(field); at != std::string::npos; at = b.find(field, at + 1))
    if (!in_bought(at))
      team_item(b, at + field.size() + 13, in(at));
  for (const auto &slot : slots)
    for (size_t at = slot.first.find(kTeamItems); at != std::string::npos; at = slot.first.find(kTeamItems, at + 1))
      team_item(slot.first, at, slot.second);
  auto add = [](std::string &list, const std::string &s, const char *comma) {
    list += (list.empty() ? "" : comma) + s;
  };
  std::string items[3], places[3], teams[3]; // By where: [1] the save as played, [2] its New Game+ snapshot.
  for (int i : {1, 2})
    for (const std::string &alias : team[i])
      add(teams[i], alias, ", ");
  for (const ModItem &item : kModItems) {
    int w = where(name_field("ItemAlias", item.alias));
    for (const auto &slot : slots)
      if (slot.first.find(fstring(item.alias)) != std::string::npos)
        w |= slot.second;
    for (int i : {1, 2})
      if (w & i)
        add(items[i], std::string(item.name) + " (" + item.alias + ")", ", ");
  }
  const int simple = camp("LastSimplyCampEnvSpawnAlias");
  const std::pair<const char *, int> place[] = {
      {"its map", where(fstring("MapName") + fstring(kMxiiiMap))},
      {"its camp", cut(fstring("CampAlias"), 0) | camp("CampEnvSpawnAlias")},
      {"its last full camp", camp("LastFullCampEnvSpawnAlias")},
      {"its last simple camp", simple}};
  for (const auto &p : place)
    for (int i : {1, 2})
      if (p.second & i)
        add(places[i], p.first, ", ");
  std::string why, stuck;
  if (!items[1].empty())
    add(why,
        "the mod's items " + items[1] + ": use them up or sell them, and take them off the quick slots (Beta Seeds go "
                                        "back to the wallet when coop nightop shop closes)",
        "; ");
  if (!teams[1].empty()) // Not the mod items' advice: it names the aliases and gives no way out.
    add(why, "the team shop's items " + teams[1] + ": this save stays a co-op save while EVE holds one", "; ");
  if (shock & 1)
    add(why, "Shock Bolts as the selected ammo: switch to another ammo", "; ");
  if (!places[1].empty()) // A full camp's rest sets the camp and the last full camp to it, and moves the map.
    add(why,
        "the cut Matrix XIII dungeon as " + places[1] +
            ": rest at a full camp (one with a phone booth) outside the dungeon" +
            (simple & 1 ? ", then at a simple camp" : ""),
        "; ");
  if (!items[2].empty())
    add(stuck, "the mod's items " + items[2], " and ");
  if (!teams[2].empty())
    add(stuck, "the team shop's items " + teams[2], " and ");
  if (shock & 2)
    add(stuck, "Shock Bolts as the selected ammo", " and ");
  if (!places[2].empty())
    add(stuck, "the cut Matrix XIII dungeon as " + places[2], " and ");
  if (!stuck.empty())
    add(why,
        stuck + " in its New Game+ snapshot: playing does not change that snapshot, so only a copy by hand takes this "
                "save out (docs/players/saves.md)",
        "; ");
  // Any other FString that starts with the dungeon's prefix: the rows of its zones the save keeps once played there
  // (an enemy's death, a box opened, an env state, a pickup), which no released-game save holds (none of the user's 15
  // saves does). Zone_DLC02_ names start otherwise, and every save holds them.
  size_t rows = 0;
  std::string first_row;
  for (size_t at = b.find(kMxiiiRows); at != std::string::npos; at = b.find(kMxiiiRows, at + 1)) {
    int32_t n = 0;
    if (at < 4 || std::find(camp_values.begin(), camp_values.end(), at) != camp_values.end())
      continue;
    std::memcpy(&n, b.data() + at - 4, 4);
    if (n <= int32_t(sizeof kMxiiiRows) || n > 128 || at + size_t(n) > b.size() || b[at + size_t(n) - 1] != 0)
      continue;
    if (!rows++)
      first_row = b.substr(at, size_t(n) - 1);
  }
  std::string quests;
  int held = 0;
  for (const auto &q : {std::pair<const char *, const char *>{"A Second Signal", "Quest_Sub_MX13_00"},
                        std::pair<const char *, const char *>{"On Time", "Quest_Sub_MX13_01"}})
    if (where(fstring(q.second)))
      add(quests, std::string(q.first) + " (" + q.second + ")", " and "), ++held;
  if (stuck.empty() && !why.empty() && teams[1].empty() && !held && !rows)
    why += "; then save and export it again";
  if (rows)
    add(why,
        "the cut Matrix XIII dungeon's rows (" + std::to_string(rows) + (rows > 1 ? " names, first " : " name, ") +
            first_row + "): the save keeps them once it has played there, so this save cannot be exported",
        "; ");
  if (held)
    add(why,
        std::string("the mod's quest") + (held > 1 ? "s " : " ") + quests +
            ": the save keeps a quest's name even once it is done, so this save cannot be exported",
        "; ");
  for (const char *name : {"Ach_Album_Unlock_MX13_", "Records_MX13_"})
    if (const size_t at = b.find(name); at != std::string::npos) {
      add(why,
          "the mod's Matrix XIII records (" + b.substr(at, std::min(b.find('\0', at), b.size()) - at) +
              " among them): nothing takes a record out of a save, so this save cannot be exported",
          "; ");
      break;
    }
  return why;
}

// The CRC-32 each developer save coop shortcut load writes stores at its end: game/shortcut_load.h's clean() output for
// the 12 distinct files of the pinned build (tests/native/game/shortcut_load_test.cpp checks the list against it).
constexpr uint32_t kPlantedCrcs[] = {0xdf136ab8, 0xf2e883ca, 0x76c73f56, 0xdbb285f1, 0xe756fe5f, 0xa00c3d99,
                                     0x38cc8b79, 0x4cd82720, 0x2d33039c, 0x34458277, 0x0b0a0720, 0x3a69ec37};
// Items of those developer saves with no row in the released game's ItemTable, so no save the released game writes
// holds them, in any list (25 of the user's saves, July to October, hold none). BS_Attacker is left out, since the
// released game writes it in BodySuitSlotArray itself, and Buff_HP2MP, the mod's Beta Stimpack, is mod_only's.
constexpr const char *kDeveloperItems[] = {"BS_Defender", "Gear_NarrowVision_Rare", "DesignPattern_Blue_Suit",
                                           "DesignPattern_Sailor_Jean", "DesignPattern_Black_Leather_bikini"};
// Why a checked save (game_save) is one of the developer saves a plant writes, or empty: its stored CRC-32 is one of
// theirs (not played since), or it names one of their cut items anywhere (played since, while the game keeps them;
// not tried in game). A played save of a file with none of those items has only the plant's mark to tell it
// (Convert::begin).
inline std::string developer(const std::string &b) {
  uint32_t stored = 0;
  if (b.size() >= 4)
    std::memcpy(&stored, b.data() + b.size() - 4, 4);
  for (uint32_t crc : kPlantedCrcs)
    if (crc == stored)
      return "it is a developer save that coop shortcut load wrote";
  for (const char *item : kDeveloperItems)
    if (b.find(fstring(item)) != std::string::npos)
      return std::string("it holds ") + item + ", an item of the developer saves coop shortcut load writes, which the "
                                               "released game does not have";
  return {};
}

// The manifest: per slot, the copy's stat after its rename and the stat of the save it came from.
struct Line {
  bool present = false;
  Stat twin, source;
};
using Lines = std::array<Line, kSlots>;
// At most 4096 bytes of '\n' lines (a '\r' before it allowed): blank and '#' lines, and "<slot 0-4> <copy size>
// <copy time> <source size> <source time>" in decimal, one per slot at most. Anything else makes the whole file bad:
// false, and no line at all, so every copy counts as played.
inline bool parse(const std::string &text, Lines &out) {
  out = Lines();
  if (text.size() > kMaxManifest)
    return false;
  for (size_t at = 0, end; at < text.size(); at = end + 1) {
    end = text.find('\n', at);
    if (end == std::string::npos)
      end = text.size();
    std::string line = text.substr(at, end - at);
    if (!line.empty() && line.back() == '\r')
      line.pop_back();
    if (line.empty() || line[0] == '#')
      continue;
    std::string f[5];
    uint64_t v[4];
    if (!split(line, f, 5, nullptr) || f[0].size() != 1 || f[0][0] < '0' || f[0][0] >= '0' + kSlots ||
        out[f[0][0] - '0'].present) {
      out = Lines();
      return false;
    }
    for (int i = 0; i < 4; ++i)
      if (!number(f[i + 1], v[i])) {
        out = Lines();
        return false;
      }
    out[f[0][0] - '0'] = {true, {true, v[0], v[1]}, {true, v[2], v[3]}};
  }
  return true;
}
inline std::string format(const Lines &lines) {
  std::string text = "# StellarCoop co-op saves: slot, co-op copy size and write time, source size and write time.\n"
                     "# A co-op copy that no longer matches its line was played in co-op: the mod never replaces it by "
                     "itself.\n";
  for (int n = 0; n < kSlots; ++n)
    if (lines[n].present)
      text += std::to_string(n) + " " + std::to_string(lines[n].twin.size) + " " + std::to_string(lines[n].twin.time) +
              " " + std::to_string(lines[n].source.size) + " " + std::to_string(lines[n].source.time) + "\n";
  return text;
}

// What a pass does for one slot: nothing (no save of the player's there, or an untouched copy of the save as it is);
// copy (no copy yet); refresh (an untouched copy of an older save); keep (a copy played in co-op, or one with no line).
enum class Act { none, copy, refresh, keep };
inline Act policy(const Stat &main, const Stat &twin, const Line &line) {
  if (!main.exists)
    return Act::none;
  if (!twin.exists)
    return Act::copy;
  if (!line.present || !same(twin, line.twin))
    return Act::keep;
  return same(main, line.source) ? Act::none : Act::refresh;
}

// A pass's plan, from stats and the manifest only (the probe's dry run shows it).
struct Plan {
  bool manifest = false, manifest_ok = false; // The file exists; it parsed.
  Lines old{};                                // Its lines (none when missing or bad).
  std::array<Stat, kSlots> main{}, twin{};
  std::array<Act, kSlots> act{};
  std::vector<std::string> backups; // With no manifest: the files the backup takes first.
};
template <class Fs> Plan plan(Fs &fs) {
  Plan p;
  p.manifest = fs.stat(kManifest).exists;
  std::string text;
  p.manifest_ok = p.manifest && fs.read(kManifest, text, kMaxManifest) && parse(text, p.old);
  if (!p.manifest_ok)
    p.old = Lines();
  if (!p.manifest)
    for (const std::string &name : fs.list())
      if (backup_name(name))
        p.backups.push_back(name);
  for (int n = 0; n < kSlots; ++n) {
    p.main[n] = fs.stat(main_name(n));
    p.twin[n] = fs.stat(twin_name(n));
    p.act[n] = policy(p.main[n], p.twin[n], p.old[n]);
  }
  return p;
}
inline std::string describe(const Plan &p) {
  std::string s = "co-op saves plan: manifest ";
  s += p.manifest_ok ? "ok"
       : p.manifest  ? "bad, every copy counts as played"
                     : "missing, a backup of " + std::to_string(p.backups.size()) + " files first";
  for (int n = 0; n < kSlots; ++n) {
    s += std::string(n ? ", slot " : "; slot ") + std::to_string(n) + " ";
    s += p.act[n] == Act::copy      ? "copy"
         : p.act[n] == Act::refresh ? "refresh"
         : p.act[n] == Act::keep    ? "played"
         : p.main[n].exists         ? "untouched"
         : p.twin[n].exists         ? "no save, copy kept"
                                    : "empty";
  }
  return s;
}

// One conversion pass, a job per step: the backup's files (with no manifest only), each copy, the manifest last. Ready
// at its end when the backup and the manifest were written and every save of the player's has an up-to-date copy
// beside it: a slot whose copy or refresh failed (said in the log) stops it, even with its older copy still there.
class Convert {
public:
  // Plans a pass and removes temporary files an earlier run left. The line for the log.
  template <class Fs> std::string start(Fs &fs) { return begin(fs, -1); }
  // saves refresh: slot n's copy, played in co-op or not, replaced by a new copy of the player's save. The old copy is
  // backed up first into a new backup folder (with no manifest, the first conversion's whole backup), never deleted.
  // Every other slot keeps its copy; a played one loses its line, as at any pass. Ready at its end when that one copy
  // was made.
  template <class Fs> std::string refresh(Fs &fs, int n) { return begin(fs, n); }
  // saves export: co-op slot n's copy over the player's save m, in three jobs: the copy read whole, checked as the game
  // does and scanned for what the game without the mod does not know and for a developer save (a refusal writes
  // nothing); the save backed up into a new backup folder, when there is one; the copy read again, unchanged since its
  // check and scanned again, written over the save, unchanged since its backup, and read back. A copy with a plant's
  // mark is refused at the start. The copies and the manifest stay as they are. Ready at its end when the save reads
  // back whole.
  template <class Fs> std::string export_to(Fs &fs, int n, int m) { return begin(fs, n, m); }
  // coop shortcut load: slot n's copy replaced by bytes the caller built (game/shortcut_load.h's clean(), what names
  // them), while the game uses the copies (Switch::plant's check). The old copy is backed up first, as for a refresh;
  // the new one gets no manifest line, so it counts as played and no pass replaces it by itself (saves refresh N does,
  // after its own backup). Ready at its end when that copy was written and read back.
  template <class Fs> std::string plant(Fs &fs, int n, std::string bytes, const std::string &what) {
    if (busy()) // Before the bytes are taken: a running plant writes its own.
      return "co-op saves: a conversion is under way";
    planted_ = std::move(bytes);
    what_ = what;
    return begin(fs, n, -1, true);
  }

  // The next job; its line for the log, or empty.
  template <class Fs> std::string step(Fs &fs) {
    if (!busy())
      return {};
    const Job job = jobs_[next_++];
    if (job.kind == Job::backup)
      return backup(fs, job.name);
    if (job.kind == Job::copy)
      return copy(fs, job.slot);
    if (job.kind == Job::check || job.kind == Job::send)
      return send(fs, job.kind == Job::send);
    // Why not ready: the manifest, or the first save with no copy beside it or whose copy or refresh failed.
    error_.clear();
    if (!put(fs, kManifest, format(lines_)))
      error_ = "the manifest could not be written";
    for (int n = 0; n < kSlots; ++n)
      if ((only_ < 0 || n == only_) && (plan_.main[n].exists || planting_) && (!present_[n] || !why_[n].empty()) &&
          error_.empty())
        error_ = why_[n].empty() ? "slot " + std::to_string(n) + "'s save has no co-op copy" : why_[n];
    ready_ = error_.empty();
    return ready_ ? "co-op saves ready: " + std::to_string(copied_) + " copied" : "co-op saves not ready: " + error_;
  }

  // coop off, a load, or the name switched meanwhile: no further write; the temporary files go.
  template <class Fs> std::string stop(Fs &fs, const std::string &why) {
    next_ = jobs_.size();
    ready_ = false;
    error_ = why;
    clean(fs);
    return std::string("co-op saves: ") + (to_ >= 0 ? "export" : "conversion") + " stopped: " + why;
  }

  bool busy() const { return next_ < jobs_.size(); }
  bool ready() const { return ready_ && !busy(); }
  bool whole() const { return only_ < 0; }    // Every slot, not a refresh's, a plant's or an export's one.
  bool exporting() const { return to_ >= 0; } // The pass is an export's.
  bool planting() const { return planting_; } // The last pass was a plant.
  int slot() const { return only_; }          // A refresh's or a plant's slot, an export's co-op slot, or -1.
  const std::string &error() const { return error_; }
  // "idle" before any pass, "busy <done>/<jobs>", "done" (ready) or "error:<why>".
  std::string status() const {
    return !started_ ? "idle"
           : busy()  ? "busy " + std::to_string(next_) + "/" + std::to_string(jobs_.size())
           : ready_  ? "done"
                     : "error:" + error_;
  }

private:
  struct Job {
    enum Kind { backup, copy, manifest, check, send } kind;
    int slot;
    std::string name;
  };

  // The temporary files an earlier run or a stopped pass left: the copies', the manifest's and the export's.
  template <class Fs> static void clean(Fs &fs) {
    for (int n = 0; n <= kSlots; ++n) {
      const std::string temp = (n < kSlots ? twin_name(n) : std::string(kManifest)) + kTemp;
      if (fs.stat(temp).exists)
        remove(fs, temp);
      if (n < kSlots && exportable(main_name(n) + kTemp) && fs.stat(main_name(n) + kTemp).exists)
        fs.remove(main_name(n) + kTemp);
    }
  }

  // A pass: every slot (only -1), or the one slot a refresh or a plant replaces, or the copy an export (to: the player's
  // slot) writes over the player's save.
  template <class Fs> std::string begin(Fs &fs, int only, int to = -1, bool plant = false) {
    if (busy())
      return "co-op saves: a conversion is under way";
    plan_ = plan(fs);
    jobs_.clear();
    next_ = copied_ = 0;
    started_ = true;
    ready_ = false;
    error_.clear();
    folder_.clear();
    lines_ = Lines();
    why_ = {};
    only_ = only;
    to_ = to;
    planting_ = plant;
    if (!plant)
      planted_.clear();
    clean(fs);
    if (to >= 0) {
      if (!plan_.twin[only].exists)
        return stop(fs, "co-op slot " + std::to_string(only) + " has no co-op save to export");
      if (fs.stat(shortcut_name(only)).exists)
        return stop(fs, twin_name(only) + " was not exported: " + shortcut_name(only) + " marks it as a developer save "
                        "that coop shortcut load wrote, and the developer's progress and cut items would land in "
                        "your own save; coop saves refresh " + std::to_string(only) + " puts a copy of your own save "
                        "back in that co-op slot");
      backed_ = plan_.main[to];
      jobs_.push_back({Job::check, only, {}});
      if (plan_.main[to].exists)
        jobs_.push_back({Job::backup, -1, main_name(to)});
      jobs_.push_back({Job::send, only, {}});
      return "co-op saves: exporting " + twin_name(only) + " over your save " + main_name(to) +
             (plan_.main[to].exists ? " (backed up first)" : "");
    }
    bool any = false; // A fresh player, or a folder that is not the game's: no manifest, so the backup waits for saves.
    for (int n = 0; n < kSlots; ++n)
      any = any || plan_.main[n].exists;
    if (only >= 0 && !plant && !plan_.main[only].exists)
      return stop(fs, "slot " + std::to_string(only) + " has no save of yours to copy");
    if (!any)
      return stop(fs, "no save of yours in this account's folder");
    if (plan_.backups.size() > kMaxBackups)
      return stop(fs, "too many save files to back up");
    for (size_t i = 0; i < plan_.backups.size(); ++i)
      jobs_.push_back({Job::backup, -1, plan_.backups[i]});
    if (only >= 0 && plan_.manifest && plan_.twin[only].exists) // The copy about to be replaced.
      jobs_.push_back({Job::backup, -1, twin_name(only)});
    for (int n = 0; n < kSlots; ++n) {
      present_[n] = plan_.twin[n].exists;
      if (only >= 0 ? n == only : plan_.act[n] == Act::copy || plan_.act[n] == Act::refresh)
        jobs_.push_back({Job::copy, n, {}});
      if (plan_.act[n] == Act::refresh || (plan_.act[n] == Act::none && same(plan_.twin[n], plan_.old[n].twin)))
        lines_[n] = plan_.old[n]; // Untouched: its line stays (until a refresh replaces it).
    }
    jobs_.push_back({Job::manifest, -1, {}});
    const std::string backed = !plan_.manifest ? " (a backup of " + std::to_string(plan_.backups.size()) + " files first)"
                               : only >= 0 && plan_.twin[only].exists ? " (the old one is backed up first)"
                                                                      : "";
    if (plant)
      return "co-op saves: writing " + what_ + " as slot " + std::to_string(only) + "'s co-op copy" + backed;
    if (only >= 0)
      return "co-op saves: replacing slot " + std::to_string(only) + "'s co-op copy" + backed;
    return "co-op saves: converting" + backed + describe(plan_).substr(describe(plan_).find(';'));
  }

  template <class Fs> std::string backup(Fs &fs, const std::string &name) {
    if (folder_.empty()) { // The pass's first backup.
      folder_ = fs.backup_dir();
      if (folder_.empty())
        return stop(fs, "the backup folder could not be made");
    }
    std::string bytes, back;
    Stat stat;
    if (const std::string why = read_whole(fs, name, bytes, stat, false); !why.empty())
      return stop(fs, "the backup stopped: " + name + " " + why);
    if (!backup_name(name) || !fs.backup_write(name, bytes) || !fs.backup_read(name, back, kMaxSave) || back != bytes)
      return stop(fs, "the backup of " + name + " could not be written");
    if (jobs_[next_].kind == Job::backup)
      return {};
    if (to_ >= 0) { // An export leaves the manifest as it is.
      backed_ = stat;
      return "co-op saves: " + name + " backed up in " + folder_;
    }
    // The backup is whole: the manifest now (no line yet), so a pass stopped before its end backs up nothing again. A
    // failure here is the last job's to say.
    put(fs, kManifest, format(lines_));
    return "co-op saves: " + std::to_string(next_) + " files backed up in " + folder_;
  }

public:
  // A file of the account read whole between two equal stats, once more when it changed meanwhile (the game writing
  // it) or, for a save, failed the game's own check (a torn read): empty, or why not. Also the SBO entry's reads of a
  // co-op save (online/lobby/sbo_game.inc, E3 and E5).
  template <class Fs>
  static std::string read_whole(Fs &fs, const std::string &name, std::string &bytes, Stat &stat, bool save) {
    std::string why;
    for (int attempt = 0; attempt < 2; ++attempt) {
      stat = fs.stat(name);
      why = !stat.exists                                              ? "is gone"
            : stat.size > kMaxSave                                    ? "is over 64 MB"
            : !fs.read(name, bytes, kMaxSave)                         ? "is unreadable"
            : bytes.size() != stat.size || !same(fs.stat(name), stat) ? "changed while it was read"
            : save && !game_save(bytes)                               ? "fails the game's own check"
                                                                      : "";
      if (why.empty())
        break;
    }
    return why;
  }

private:
  // One copy: the player's save read whole and checked (a plant's bytes instead, which the game's check must pass too,
  // after its mark), then written beside the copy, renamed over it and read back. A failure leaves the copy as it was,
  // except one that reads back different: removed. A copy of the player's save removes a plant's mark.
  template <class Fs> std::string copy(Fs &fs, int n) {
    const std::string slot = "slot " + std::to_string(n) + "'s ", twin = twin_name(n), temp = twin + kTemp,
                      mark = shortcut_name(n);
    const bool marked = fs.stat(mark).exists; // By an earlier plant.
    std::string bytes;
    Stat before;
    if (planting_) {
      bytes.swap(planted_);
      if (!game_save(bytes))
        return fail(n, what_ + " fails the game's own check, so it was not written");
      // The mark first: a stop before the rename leaves the old copy marked at worst, never a developer save unmarked.
      if (!put(fs, mark, what_ + "\n"))
        return fail(n, slot + "mark " + mark + " could not be written, so " + what_ + " was not written");
    } else if (const std::string why = read_whole(fs, main_name(n), bytes, before, true); !why.empty()) {
      return fail(n, slot + "save " + why + ", so it was not copied");
    }
    auto undo = [&] { // Before the rename: the old copy stays, with only the mark it had.
      remove(fs, temp);
      if (planting_ && !marked)
        remove(fs, mark);
    };
    if (!write(fs, temp, bytes)) {
      undo();
      return fail(n, slot + "copy could not be written");
    }
    if (!rename(fs, temp, twin)) {
      undo();
      return fail(n, slot + "copy could not replace " + twin);
    }
    std::string back;
    if (!fs.read(twin, back, kMaxSave) || back != bytes) {
      remove(fs, twin);
      present_[n] = false;
      lines_[n] = Line();
      return fail(n, slot + "copy read back different, so it was removed");
    }
    present_[n] = true;
    if (!planting_ && marked) // The developer save is gone from that slot.
      remove(fs, mark);
    lines_[n] = planting_ ? Line() : Line{true, fs.stat(twin), before}; // A plant has none: it counts as played.
    ++copied_;
    // Its line now, so a stop before the manifest job leaves it untouched, not played. lines_ holds the old line of
    // every refresh not yet made and none for a copy not yet made. A failure here is the last job's to say.
    put(fs, kManifest, format(lines_));
    return "co-op saves: slot " + std::to_string(n) +
           (planting_                            ? "'s co-op copy is now " + what_ + " ("
            : n == only_ && plan_.twin[n].exists ? "'s co-op copy replaced ("
            : plan_.act[n] == Act::refresh       ? " refreshed ("
                                                 : " copied (") +
           std::to_string(bytes.size()) + " bytes)";
  }
  std::string fail(int n, const std::string &why) {
    why_[n] = why;
    return "co-op saves: " + why;
  }

  // The export's check (write false) and its write: the copy read whole, checked as the game does and scanned each
  // time, so the bytes written are the bytes scanned, and for the write unchanged since that check; written over the
  // player's save, which must be as its backup read it (or still missing), and read back. A failure stops the pass; a
  // save that reads back different stays, its backup said.
  template <class Fs> std::string send(Fs &fs, bool write) {
    const std::string twin = twin_name(only_), own = main_name(to_);
    std::string bytes;
    Stat stat;
    if (const std::string why = read_whole(fs, twin, bytes, stat, true); !why.empty())
      return stop(fs, twin + " " + why + ", so it was not exported");
    if (const std::string why = developer(bytes); !why.empty())
      return stop(fs, twin + " was not exported: " + why + ", and the developer's progress and cut items would land "
                                                           "in your own save");
    if (const std::string why = mod_only(bytes); !why.empty())
      return stop(fs, twin + " was not exported: it holds what the game without the mod does not know, " + why);
    if (!write) {
      checked_ = stat;
      return "co-op saves: " + twin + " checked (" + std::to_string(bytes.size()) + " bytes)";
    }
    if (!same(stat, checked_))
      return stop(fs, twin + " changed since its check, so it was not exported");
    if (const Stat now = fs.stat(own); now.exists != backed_.exists || (now.exists && !same(now, backed_)))
      return stop(fs, own + " changed during the export, so it was not replaced");
    if (!put_own(fs, to_, bytes))
      return stop(fs, own + " could not be replaced, so it is as it was");
    std::string back;
    if (!fs.read(own, back, kMaxSave) || back != bytes)
      return stop(fs, own + " read back different" +
                          (folder_.empty() ? std::string() : ": its backup is in " + folder_));
    ready_ = true;
    return "co-op saves: " + twin + " exported to " + own + " (" + std::to_string(bytes.size()) + " bytes)";
  }

  Plan plan_;
  std::vector<Job> jobs_;
  size_t next_ = 0, copied_ = 0;
  int only_ = -1;                       // A refresh's one slot, an export's co-op slot, or -1.
  int to_ = -1;                         // An export's slot of the player's, or -1.
  Stat checked_;                        // The export's copy as its check read it.
  Stat backed_;                         // The export's target as its backup read it, or as planned when missing.
  Lines lines_{};                       // The manifest as this pass will write it.
  std::array<bool, kSlots> present_{};  // A copy is beside the slot's save now.
  std::array<std::string, kSlots> why_; // Why the slot's copy failed this pass.
  std::string folder_, error_;
  bool started_ = false, ready_ = false;
  bool planting_ = false;      // This pass writes planted_ (what_ names it) as slot only_'s copy.
  std::string planted_, what_; // The plant's bytes, until its copy job takes them.
};

// The co-op saves' requests and the worker's passes (AUTO-COOP-SAVE §4.3, §4.5). Game is the caller's view of the game:
//   slot::Saves saves() (the name as last read back), std::string why() (why it reads off or ?), bool world() (Lua
//   says a save is loaded), bool title() (Lua says the title screen is shown), int load_mode() (client +0x86c),
//   int reloading() (client +0x2f9c's byte, SB's own reload), std::string swap(bool coop) (game/slot.h's Names::swap,
//   empty once switched).
// saves convert makes the copies; saves coop makes them, then switches the name at the pass's end; saves main switches
// back, or withdraws the switch a running saves coop pass would make; saves refresh N replaces slot N's copy (Convert's
// refresh), while the game uses the player's saves, and saves coop is refused until its end; saves export N M writes
// co-op slot N's copy over the player's save M (Convert's export_to) while the game uses either saves, switching
// nothing, and saves coop is refused until its end; all at the title only.
// The title's slot list is the game's, rebuilt from the files only at its own load points (0x141cd7310, at StartClient
// and at each return to the title). The mod never calls that rebuild: it reads and loads every slot on the game thread,
// and the game follows it with its own UI updates. So once a co-op save was loaded, the title lists the copies, and a
// switch back would load the player's saves through that list: refused until the game restarts. coop off and a fault
// never switch back: the name stays until the game exits.
class Switch {
public:
  template <class Fs, class Game> std::string ask(SavesAsk what, Fs *fs, Game &game, int slot = -1, int to = -1) {
    const slot::Saves now = game.saves();
    if (what == SavesAsk::main && now == slot::Saves::main) { // Withdraws a switch asked for after the pass.
      if (!asked_)
        return "co-op saves are already off: the game uses your own saves";
      asked_ = false;
      return "co-op saves stay off: the switch asked for after this conversion is cancelled";
    }
    if (what == SavesAsk::coop && now == slot::Saves::coop)
      return "co-op saves are already on";
    if ((what == SavesAsk::convert || what == SavesAsk::refresh) && now == slot::Saves::coop)
      return "co-op saves refused: copies are made only while the game uses your own saves";
    if (now != slot::Saves::main && now != slot::Saves::coop)
      return std::string("co-op saves refused: the save name reads ") + slot::saves_name(now) +
             (game.why().empty() ? "" : ": " + game.why());
    if (std::string why = slot::not_title(game.world(), game.title(), game.load_mode(), game.reloading()); !why.empty())
      return "co-op saves refused: " + why;
    if (what == SavesAsk::main) {
      if (played_)
        return "co-op saves refused: co-op saves were played this launch: restart the game to play your own saves";
      const std::string why = game.swap(false);
      return why.empty() ? "co-op saves off: the game uses your own saves again" : "co-op saves switch failed: " + why;
    }
    const bool one = what == SavesAsk::refresh || what == SavesAsk::export_; // One slot's pass.
    if (one && (slot < 0 || slot >= kSlots))
      return "co-op saves refused: there is no slot " + std::to_string(slot);
    if (what == SavesAsk::export_ && (to < 0 || to >= kSlots))
      return "co-op saves refused: there is no slot " + std::to_string(to);
    if (!fs)
      return "co-op saves refused: the Steam account is not known yet";
    if (one && convert_.busy())
      return "co-op saves refused: a conversion is under way";
    if (what == SavesAsk::coop && convert_.busy() && !convert_.whole()) // Its end vouches for no slot but its own.
      return std::string("co-op saves refused: ") + (convert_.exporting() ? "an export" : "a refresh") +
             " is under way: ask again after it";
    if (convert_.busy()) {
      asked_ = asked_ || what == SavesAsk::coop;
      return asked_ ? "co-op saves: a conversion is under way; the switch follows it"
                    : "co-op saves: a conversion is under way";
    }
    const std::string line = what == SavesAsk::export_   ? convert_.export_to(*fs, slot, to)
                             : what == SavesAsk::refresh ? convert_.refresh(*fs, slot)
                                                         : convert_.start(*fs);
    asked_ = what == SavesAsk::coop && convert_.busy(); // A pass that stopped at its start switches nothing.
    at_ = now;
    return line;
  }

  // coop shortcut load (glue/steam.cpp): why a save may not be planted in a co-op slot now, or empty. Only while the
  // game uses the co-op copies, so the slot's next load reads the new copy and the player's own saves stay out of it,
  // at the title, with the account known and no pass under way.
  template <class Fs, class Game> std::string plant_refusal(Fs *fs, Game &game) {
    const slot::Saves now = game.saves();
    if (now == slot::Saves::main)
      return "co-op saves are off: turn them on first (Convert and play co-op at the title, or coop saves coop)";
    if (now != slot::Saves::coop)
      return std::string("the save name reads ") + slot::saves_name(now) +
             (game.why().empty() ? "" : ": " + game.why());
    if (std::string why = slot::not_title(game.world(), game.title(), game.load_mode(), game.reloading()); !why.empty())
      return why;
    if (!fs)
      return "the Steam account is not known yet";
    if (convert_.busy())
      return "a conversion is under way";
    return {};
  }
  // Slot n's co-op copy replaced by bytes (what names them) after plant_refusal's checks: Convert::plant's pass, which
  // stops like any pass when the title is left, coop goes off or the name changes.
  template <class Fs, class Game>
  std::string plant(Fs *fs, Game &game, int n, std::string bytes, const std::string &what) {
    if (std::string why = plant_refusal(fs, game); !why.empty())
      return "shortcut load refused: " + why;
    at_ = slot::Saves::coop;
    asked_ = false;
    return convert_.plant(*fs, n, std::move(bytes), what);
  }

  // Every worker pass: a running pass stops off the title, after coop off or once the name changed; else its next job,
  // then the switch asked at its end. The lines for the log.
  template <class Fs, class Game> std::vector<std::string> pass(Fs *fs, Game &game, bool off) {
    const slot::Saves now = game.saves();
    played_ = played_ || (now == slot::Saves::coop && game.world());
    std::vector<std::string> lines;
    if (!fs || !convert_.busy())
      return lines;
    std::string why = off         ? "coop off"
                      : now != at_ ? "the save name changed"
                                   : slot::not_title(game.world(), game.title(), game.load_mode(), game.reloading());
    if (!why.empty()) {
      asked_ = false;
      lines.push_back(convert_.stop(*fs, why));
      return lines;
    }
    if (std::string line = convert_.step(*fs); !line.empty())
      lines.push_back(line);
    if (!convert_.busy() && convert_.planting() && convert_.ready())
      lines.push_back("shortcut save ready in co-op slot " + std::to_string(convert_.slot() + 1) +
                      ": choose Load Game at the title, then that slot");
    if (convert_.busy() || !asked_)
      return lines;
    asked_ = false;
    if (!convert_.ready())
      lines.push_back("co-op saves stay off: " + convert_.error());
    else if (why = slot::not_title(game.world(), game.title(), game.load_mode(), game.reloading()); !why.empty())
      lines.push_back("co-op saves refused: " + why);
    else if (why = game.swap(true); !why.empty())
      lines.push_back("co-op saves switch failed: " + why);
    else
      lines.push_back("co-op saves on: the game now uses StellarBladeCoop00.sav to 04.sav; your own saves are not "
                      "changed");
    return lines;
  }

  std::string status() const { return "convert=" + convert_.status(); }

private:
  Convert convert_;
  bool asked_ = false;  // saves coop: switch at the end of the pass.
  bool played_ = false; // A save was loaded while the name was the co-op one.
  // The name when the running pass was asked: main, or coop for an export's or a plant's (always coop).
  slot::Saves at_ = slot::Saves::main;
};

} // namespace coop::twins
