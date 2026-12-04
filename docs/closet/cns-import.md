# Importing CNS-format outfit packs

Stellar Closet reads outfit packs written in the CNS JSON format (`*.dekcns.json`) that the player already has
installed under `~mods`. It reads them in place and never changes, copies or ships them. DekCNS does not need to be
installed.

Clean-room rules for this code (`mod/StellarCoop/Scripts/closet/cns_import.lua`):

- Written only from the format's public docs
  ([cns-json-setup.md](https://github.com/Dekita/SB-CustomNanosuitSystem-Docs/blob/main/guides/cns-json-setup.md),
  [cns-json-advanced.md](https://github.com/Dekita/SB-CustomNanosuitSystem-Docs/blob/main/guides/cns-json-advanced.md))
  and from how creators' packs are written.
- No DekCNS code is opened, copied, called or hooked.
- Files that ship with DekCNS itself (`CustomNanosuitSystem/Cosmetics/DekCNS-*`) are skipped
  (`CnsImport.should_read`). A name without the dot before `dekcns` (`OutfitDekcns.json`) is read too.
- No creator's pack goes into this repository. Tests use small samples written from the docs.

## Mapping

| CNS | Stellar Closet |
| --- | --- |
| `FitMeshType` `Body`, empty or missing | `FullOutfit` |
| `Face`, `Ears`, `Eyes`, `Weapon` | same slot |
| `Hair` | `Hair`; `Ponytail` when `MeshSubType` is `PonyTail` (any case) |
| `UniqueFitID` | item `Id` = `cns:<UniqueFitID>` |
| `OutfitPaths` / `OutfitDatas` | `Variants` (OutfitDatas wins when it has entries) |
| `UserConfigs` | kept as is; missing lists become empty |
| `CharacterID` | `EVE` in any case is imported; `LILY`, `ADAM` and `DRONE` only for `Body` entries; other characters are skipped. A fit is worn only by its own character: EVE's dress, `coop closet wear`, presets and the restore refuse a comrade's fit, a comrade refuses EVE's |

## The pack catalogue

`closet/packs.lua` reads every installed pack into one catalogue of outfits by `UniqueFitID`:

1. At every start the DLL writes `coop-cns-packs.txt` in the mod folder: one `<size> <time> <path>` line per
   `~mods\...*.dekcns.json` file under `Content\Paks`, sorted by path, at most 256. Lua opens files by the Windows
   code page, so it cannot open a path with letters outside ASCII, such as an accented letter. For such a pack the
   DLL first writes a copy, `coop-cns-pack-<n>.json`, in the mod folder, then ends the pack's line with a tab and that
   name. The catalogue reads that pack from its copy. The pack keeps its own path in the catalogue and the log.
2. The catalogue reads that list in steps from the first closet tick (the title screen), 4 ms of reading a frame,
   so it is done before the pause menu opens. A page that opens first and a wear read it whole at once.
   `coop closet rescan` reads every pack again, none taken from the last read or the index. The restore of a kept look and the world Lily wait for the steps instead. The
   catalogue keeps the lines `CnsImport.should_read` accepts. It reads each pack (at most 1 MiB) and parses it with
   `CnsImport.parse`.
3. A pack whose size and time match the last read's keeps its outfits without a read.
4. Each pack's outfits are kept across game sessions in `closet-index.txt` beside `closet-thumbs`
   (`closet/cache/index.lua`): one line a pack with its path, its `size:time` stamp and its outfits as a Lua literal.
   A pack the index holds with the same stamp is not read or parsed. The index's header names the mod's version, so
   an update reads every pack once again. A missing or bad index, or a bad line, is read again in the background
   and written anew (to a temporary file, then renamed).
5. Two packs with one `UniqueFitID`: the first by sorted path wins. The other is logged.
6. A pack that does not open, is larger than 1 MiB or does not parse is logged once per path, size and time. The
   other packs still load. A pack that does not open is not kept or indexed: the next read opens it again. While one
   does not open, the restore of a kept look wears what it can and keeps the missing pieces in `coop-closet.txt`.
7. Without `coop-cns-packs.txt` (an older DLL) the catalogue is empty. It says so once.
8. Each read logs one line: `closet packs: 155 packs (0 reused, 153 from the index, 2 read), 2 new, 0 changed,
   1 removed, 312 outfits, 0 failed, 12 ms in 4 steps`.
9. At each later load (our HUD shown again: a save load, a map change) the load check sizes each listed pack again
   (no read). A pack gone leaves the catalogue; a pack of another size is read again. Its line starts with
   `closet packs: load check:`. A kept look or a preset that names an outfit of a removed pack is worn without it,
   with a line that names it; the kept look and the preset stay.

The DLL lists the packs only at game start. A pack added while the game runs shows after a restart.

## Piece hints

For a Body outfit, each `MaterialToggles` entry names one material slot. Stellar Closet guesses that slot's piece
from the toggle's name (`Heels` → `Shoes`, `Jacket P2` → `Outerwear`, `Nipple piercing` → `NippleL`) and keeps
the guess as `PieceHints`. The options page sorts the outfit's pieces into sections by them. On the outfit worn whole,
each hint gives its material slot a closet slot where the hand fit map gives none (`closet/dress.lua`). The colour
layer colours that material slot by the closet slot's role. A name it cannot place keeps no slot.
