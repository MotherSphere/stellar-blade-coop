# Stellar Closet

Stellar Closet is an outfit system for EVE. EVE wears pieces in slots: base body, skin suit, underwear, stockings, top,
pants, shoes, gloves, belt, coat, cape, jewellery and body hardware. Pieces from different outfits can be worn
together. A full-body outfit overrides the body slots. It leaves the head, the hair and the weapon alone.

## Console words

| Word | Does |
| --- | --- |
| `coop closet` or `coop closet status` | What is worn: pieces, the outfit on the body, how many meshes were added |
| `coop closet wear <fit>[:<Slot>,...] ...` | Wears pieces of one or more outfits by fit map. A fit alone wears the outfit as its pack shows it by default |
| `coop closet off` | Gives EVE her own look back |
| `coop closet fits` | Lists the fit maps and the slots of their pieces |
| `coop closet menu` | Opens the pause menu on its Equipment page, as the SBO menu's Closet row does. See [The Equipment page](#the-equipment-page) |
| `coop closet thumbs [redo] [<fit>]` | Makes a picture of each piece of every installed outfit with a fit map (or of one fit) for our rows and tiles: the ones not cached yet, or all of them again with `redo`. The Make preview pictures row runs it without `redo`. See [Preview pictures](#preview-pictures) |
| `coop closet probe <1-8\|off>` | Runs one in-game test of the game's widget parts (1-5), of the reads for the camera and fit (6), of the live read of the stock hair tables (7) or of the reads for the remaining head rows (8). It writes `probe:` PASS/FAIL lines to UE4SS.log. `off` ends it |
| `coop closet body <auto\|shoes\|first\|<fit>>` | Sets the body rule of the next wears until the next Lua load: `auto` (the default, below), `shoes` (the outfit that supplies the shoes, else the first), `first` (the first outfit) or a fit id with skin, which forces that body |
| `coop closet skin <fit> <slot> on\|off` | Shows or hides one material slot (a number) of that outfit's mesh now, on every LOD, for trying a setup in game. The next wear clears it |
| `coop closet colour <role> <on\|off\|swatch\|r g b>` | Turns one role of the colour palette (`primary`, `secondary`, `accent` or `glow`) on or off (its colour kept), or on with a swatch's colour or with R G B in 0-255. See [Colours](#colours) |
| `coop closet colour off` | Turns every role off, forgets their colours and deletes `coop-closet-colour.txt` |
| `coop closet shape <morph> <0-100>` | Sets one body shape value (a morph target name of the worn meshes) in percent, in steps of 10. `0` takes it off. See [Body shape](#body-shape) |
| `coop closet shape off` | Sets every body shape value back to 0 and deletes `coop-closet-shape.txt` |
| `coop closet rescan` | Reads every installed CNS-format pack again (none taken from the index) and answers how many packs, reused packs, outfits and failed packs it found. See [Importing CNS-format packs](cns-import.md#the-pack-catalogue) |
| `coop closet option <fit> variant <n>` | Sets the variant a pack outfit wears (1 is the pack's first). See [Outfit options](#outfit-options) |
| `coop closet option <fit> toggle <slot> on\|off` | Shows or hides the piece on one material slot (a number) of a pack outfit in the variant it wears. See [Outfit options](#outfit-options) |
| `coop closet preset save [name]` | Keeps the closet's whole look as a new preset. See [Presets and favourites](#presets-and-favourites) |
| `coop closet preset wear\|overwrite\|delete <n>` | Wears preset n, gives it the look now or deletes it |
| `coop closet preset rename <n> [name]` | Names preset n. No name gives it "Preset n" again |
| `coop closet favourite <fit>` | Marks an outfit as a favourite, or takes the mark off |

For example, `coop closet wear AiK_CH27_14595:Chest,Legs AiK_CH46_xSH_14462:Shoes` wears Ocean Maid's top and
stockings with Kunoichi Shadow's boots.

One outfit goes on EVE's body mesh with its own skin. Each other outfit goes on one added mesh that follows her pose
and shows only its chosen pieces. A friend's ghost pays one part per added outfit, however many of its pieces are worn.

The body is the outfit picked with the slot `BaseBody` (`<fit>:BaseBody`, any fit with skin): it shows that outfit's
skin and is never switched. Without a pick the `auto` rule puts the outfit that supplies the shoes on the body, so its
shoes sit on the feet they were shaped for, else the first outfit. A skin slot all of whose regions worn pieces cover
is hidden. When a covered region's skin slot on that body also shows other regions (Ocean Maid has one skin slot for
the whole body), the rule takes the look's outfit whose skin hides the most covered regions instead (Kunoichi
Shadow's arms and hands are slots of their own). Ties go to the shoes' outfit, then to the first. The plan names the
switched body and the covered regions whose skin still shows. Fingernails and Toenails pieces are hidden under a piece
of another outfit that covers the hands or feet. `coop-closet.txt` keeps the picks only: the switch is computed
again at each wear.

A material override stays on her body mesh when the mesh changes. So each wear first takes every override off her body
and then sets only those the look needs (a variant's materials, then the colour layer's instances). A friend's ghost
gets the first 16 overrides, which are then the look's own. `coop closet off` puts back only the overrides her own
suit had. A dynamic material instance she wore (CNS colours, for one) comes back as a new instance of its parent with
her values. After a Lua load it comes back as its parent only.

Once a second the mix is checked. Tachy Mode's suit (`CH_P_EVE_10`) pauses it, with the added meshes hidden, until
Tachy Mode ends. Any other look the game puts on for 2 s, after a map load or a game reset, gets the mix again. So
does an outfit CNS puts on. That body mesh becomes her own look, which `coop closet off` gives back; a closet mesh
never does. The closet's own wears and previews never count as a change. After `coop closet off` nothing is watched
until the next wear. A hidden section the game shows again is hidden again. Her own look and the worn words are kept
in `coop-closet.txt`. In the closet's files each byte of an outfit id outside letters, digits, `_`, `.` and `-` is
written as `%XX`, so a pack's UniqueFitID with a space, a colon or an accented letter reads back the same. `coop closet off` and `coop off` give her own look back and clear the file. At the next Lua
load or game start, once EVE is in the world, the closet gives her own look back and wears the kept words again. A
wear or preview before that (on a loading screen or with the game paused) gives her own look back first and drops the
kept words. Words
it can no longer wear (an outfit pack removed) are dropped with one log line. Her own look stays.

`coop closet wear` and a wear from the Equipment page refuse while SBO itself holds EVE's body or her rig: while she rides the
bike, with the Doro look on (`coop race look`), with the rifle out in gun mode, while an emote plays or while a
[`coop wear`](../eve/eve.md#cut-hairs-and-suits-coop-wear) suit is on. `coop closet off` still works then. `coop wear`
refuses a suit the other way round while a closet look is on EVE or waits to be worn again after a Lua load. So the
closet and `coop wear` never set her body mesh against each other. A `coop wear` hair stays on with a closet look,
since the closet never sets her hair component.

## Packs

The closet reads the outfit packs in the CNS JSON format (`*.dekcns.json`) that the player installed under `~mods`. It
reads them in place: [Importing CNS-format packs](cns-import.md). No DekCNS code is opened, copied, called or hooked.
It reads no other pack format.

## How it works

The files in `mod/StellarCoop/Scripts/closet/` are pure Lua, except `dress.lua`, `thumbs.lua`, `colour.lua` and
`shape.lua`, which make engine calls.

| File | Holds |
| --- | --- |
| `slots.lua` | The slot list: each slot's layer, kind, menu region and glyph, the ten body regions, the apply order |
| `json.lua` | A JSON decoder for packs: comments, trailing commas, a BOM, `\u` escapes. It never raises |
| `cns_import.lua` | Reads a `*.dekcns.json` pack into items, with piece hints from its material toggle names |
| `packs.lua` | The pack catalogue: every installed `*.dekcns.json` pack from the DLL's `coop-cns-packs.txt`, by `UniqueFitID`, read in steps from the first closet tick, the load check at each later load. `coop closet rescan` reads them all again |
| `cache/index.lua` | `closet-index.txt`: each pack's outfits across game sessions, by path, size and time |
| `timer.lua` | The closet pass's timer: a pass over 8 ms logs `closet pass:` with its parts, once per cause |
| `dress.lua` | `coop closet wear`: the plan from fit maps, the mix on EVE, the once-a-second watchdog, her own look kept and given back |
| `fits.lua` | Fit maps: which material slots of a CNS full outfit make each piece and which show the skin (Ocean Maid, Kunoichi Shadow). Each outfit's own picture (its pack's `OutfitImage`) |
| `thumbs.lua` | `coop closet thumbs`: the capture rig (one picture a frame) and the picture cache's folders, files and stamps |
| `colour.lua` | `coop closet colour`: the palette, each slot's role, the swatches and the dynamic material instances on the worn pieces |
| `shape.lua` | `coop closet shape`: the morph names of the worn meshes, the Shape page's rows and the morph values on EVE's body and the added pieces |
| `options.lua` | `coop closet option`: each pack outfit's variant and, per variant, its piece toggles, colours, finishes, numbers and shape keys, kept in `coop-closet-options.txt`; those values on the worn outfit |
| `presets.lua` | `coop closet preset` and `coop closet favourite`: the presets and the favourite outfits, kept in `coop-closet-presets.txt` |
| `suits.lua` | The game's own suits: the NanoSuit rows `head/stock.lua` reads, as Full outfit items under Original. A `_VarN` colour version is a variant of its base suit |

The files in `mod/StellarCoop/Scripts/closet/head/` make the head pieces. `head/wear.lua` makes engine calls.
`head/stock.lua` reaches the game only through its reader's env.

| File | Holds |
| --- | --- |
| `head/stock.lua` | The stock hairs and ponytails: the game's three tables read live as pack-shaped items, their salon colours and colour controls |
| `head/cut.lua` | The two cut hairs (Nyaaa, Mecha Rabbit), their paths read in the game's asset data |
| `head/wear.lua` | The dress's head part: the Hair and Ponytail fits on EVE's own head components, the ponytail rule, field 6 of `coop-closet.txt`, its own watchdog |
| `head/made.lua` | The components the closet makes for Glasses, Headwear and Mask: made, put on the head socket or master-posed to her body, destroyed, an earlier Lua load's swept |

The files in `mod/StellarCoop/Scripts/closet/equip/` put the closet on the pause menu's Equipment page. `rows.lua` and
`page_model.lua` are pure Lua. The others make engine calls.

| File | Holds |
| --- | --- |
| `equip/rows.lua` | Our rows for SB's Nano Suit and Earring lists and our tiles for its Hair Salon grid, with their text, the filter applied to our rows only |
| `equip/list.lua` | Our rows in SB's Nano Suit and Earring lists: copies of SB's row object with DataIndex -1 after SB's rows, added again once after SB rebuilds the list. A row reads its icon only once it is drawn or one page from the last drawn row; until then it shows its slot's glyph |
| `equip/salon.lua` | Our hair tiles in SB's Hair Salon grid after SB's styles, with an inert index past SB's own |
| `equip/studio.lua` | The studio EVE on the Equipment page (`BP_Studio_GameMenu_C`), dressed with the closet's look through a dress and head part of its own. No file, no watchdog |
| `equip/buttons.lua` | Our Exterior icons Head, Torso, Arms, Hips, Legs and Body under SB's seven, each shown only when its region has pieces |
| `equip/region_list.lua` | A region's page or the Custom sort: our own instance of SB's list widget in SB's list box, each slot's None row then its pieces. Icons are read from the first drawn row to two pages on, again at each scroll |
| `equip/hints.lua` | A line of the game's key hints above its hint bar: the studio camera's keys and the closet's sort |
| `equip/detail.lua` | Our row's or tile's name in SB's detail panel. SB's text goes back when the cursor leaves |
| `equip/widget.lua` | The widget reads the Equipment page's files share: a named widget by its property, the Images of a widget's tree |
| `equip/icons.lua` | The icons of our rows and tiles: a preview picture or a glyph imported once as a texture |
| `equip/page_model.lua` | The closet's pages: Colour and options, a preset's page, the name page, the Yes/No pages, the Shape page and a region page's rows |
| `equip/page.lua` | The page's controller: hover, select and wear on our rows and tiles, the favourite key, the Colour key, the page stack, the native hold, camera mode and preview pictures |
| `equip/camera.lua` | The studio camera and lights: zoom, yaw, pan and height on SB's studio actor, the light presets, kept in `coop-closet-studio.txt` |

The files in `mod/StellarCoop/Scripts/closet/ui/` are the closet's data model, its glyphs and the parts probe.

| File | Holds |
| --- | --- |
| `ui/model.lua` | What the rows list: each region's slots, each slot's tiles (the None tile first), the outfits, presets and options rows and the choice edits |
| `ui/probe.lua` | `coop closet probe` |
| `ui/icons/` | The glyph PNGs (see [Glyphs](#glyphs)) |

`wiring.lua` builds `dress.lua` as `M.closet`, `options.lua` as `M.closet_options`, `presets.lua` as
`M.closet_presets`, `colour.lua` as `M.closet_colour`, `shape.lua` as `M.closet_shape`, `thumbs.lua` as
`M.closet_thumbs` and `commands.lua`. It builds `head/wear.lua` as the dress's head part (the options layer gets it
too) and merges the stock hairs of `head/stock.lua` and the stock suits of `suits.lua` into each pack scan. It builds
the studio, the list, the salon, the Exterior icons and the region list in `new`. Its build step `equip`, which
`main/ui.lua` runs with the native part loaded, builds `equip/page.lua` as `M.closet_equip` with the studio camera.
`M.closet_open` is the SBO menu's Closet row. `main/frame.lua` runs the restore at the first tick. Each frame it runs
the dress, head, options, page (list, salon, studio), colour, shape, probe and thumbs ticks, each under a guard of its
own. `coop off` stops them. For its refusals the module reads `eve`, `fight.gunmode` and `online.modes.race` through
their exports (`uses` in `wiring.lua`).

## The Equipment page

All of the closet is on Stellar Blade's pause menu, on its Equipment page (tab 1). The SBO menu's Online tab has a
Closet row under the STELLAR CLOSET header: it closes the SBO menu and opens the pause menu on the Equipment page.
`coop closet menu` does the same. When the game does not open its pause menu then, a notice says to open it: Stellar
Closet is on its Equipment tab. With the Closet module off the SBO menu has no Closet row.

The closet is display only. It never writes the game's equipment, inventory or save. The look goes on EVE through
`coop-closet.txt` as `coop closet wear` does. The game's own rows and their order stay the game's. Our rows always
come after the game's rows: the game equips by the selected index into its own list, so our rows never change what
the game equips. A native hold keeps the game's Confirm (and on a closet page its Cancel) away from our rows.

### Rows in the game's lists

The Nano Suit list (the suit's Exterior button) gets these rows after the game's suits:

- Colour and options: opens the Colour and options page of the suit row hovered last, else of the worn suit.
- Sort: Custom (in the game's own sort modes) or Sort: Default (in the Stock sort): steps the closet's sort, the way
  in and out for the mouse.
- The custom outfits of the installed packs, then the game's own suits the player does not own, marked "(preview
  only)". Such a suit is shown for preview only: it is never added to the inventory.
- Make preview pictures, Clear preview pictures and Reset Stellar Closet, last.

The list's sort is the game's own control (Triangle on a pad, the game's sort key on the keyboard). After the game's
own sort modes come two of the closet's:

- Custom: only the custom outfits, in the closet's own list over the game's list (the game's list and its order stay
  as the game has them, so no Confirm or click of the game's reaches a game item). Its last row, Sort: Stock, steps
  on too. Back returns to the game's list.
- Stock: the game's own suits and the game's suits the player does not own (preview only).

The next sort press returns to the game's own sort. A line above the game's hint bar names the closet's sort. Without
the native hold of the sort key (an older DLL) each sort of the game's steps the closet's sort.

The Earring list gets the pack earrings after the game's earrings. A row of ours shows its preview picture, else the
outfit's own picture from its pack, else the slot's glyph. The game's detail panel shows our row's name.

The row under the cursor shows on the studio EVE at once: our row with the worn look, a game row without the
closet's piece of that list (the game's piece under the kept head pieces and colours). Select (A on a pad, Enter or
Space, a click) on our row wears it at once, with no question. A real equip of the game drops only that list's closet
choice: an equipped suit drops the custom suit, the head pieces and colours stay. A rebuild of the list, a sort (Y)
or a list switch (LB, RB) is no equip. Favourite (R3 on a pad, G on the keyboard: the game's own Favorite keys) marks a
custom outfit as a favourite or takes the mark off. A click on its Favorite hint does the same. F stays the game's
sort key on the Nano Suit list.

The Colour key (D-pad Right on a pad, the Right arrow on the keyboard) opens a page for the row under the cursor: the
Colour and options page on an outfit of ours, Global colours alone on a game suit, a preset's page on a preset. The
Colour and options row and a click on the Colour & options hint are the mouse's ways to the same page. The left
stick's left and right open nothing.

On the Earring list the Colour key and a click on the Colour & options hint open the Colour and options page of our
pack earrings and of our stock earring rows. The game's own earring rows have no options page.

### The Hair Salon

The game's Hair slot opens the game's own Hair Salon page, not a list. Our hairs go there as extra tiles after the
game's own styles: the pack hairs, the pack ponytails and the game's own hairs the player does not own. They get
tiles only in the Hair Salon opened from the Equipment page, never in a hair salon in the world. The tile under the
cursor shows on the studio. Select on our tile wears it through the closet. No salon function of the game (Apply,
purchase, dye) is ever called on our tiles. The game's own hairs, dyes and Apply keep working. Applying a game hair
drops the closet's hair choice, as an equipped suit drops the custom suit.

Every hair tile, ours or the game's, opens the Colour and options page of its hair: Y on a pad, F on the keyboard, a
right click on the tile or a click on the Colour & options hint. A game tile opens the stock hair fit of its alias.
The page reads the hair's parts first (see [Head pieces](#head-pieces)).

### Exterior icons and region pages

Our Exterior icons Head, Torso, Arms, Hips, Legs and Body sit under the game's Exterior section, two to a row as the
game's own, before the Comrades title, in the game's style with our glyphs. Each shows only when its region has
wearable pieces. Select on an icon (A, Enter, Space) or one click opens its region's page in the game's suit-list
style: our own list in the game's list box, below the tab strip. Each slot starts with its None row ("Glasses:
None"), then its pieces. Head has no hair and no earrings: hairs live in the Hair Salon, earrings in the Earring list.
The row under the cursor shows on the studio and in the detail panel (the game's stat and skill lines hide). Select on
a piece or None wears it. Back (B, Esc, a right click) closes the page, the game's list and grid come back and the
focus goes back to the icon. Back on an icon is the game's own Back.

A region page of pieces has two sorts, Default and Favorites: Triangle on a pad, F on the keyboard or a click on its
Sort hint steps them. The game's sort label names the sort. R3, G or a click on the Favorite hint marks the piece under
the cursor as a favourite or takes the mark off. The game's own favourite mark shows on its row.

On the Body page the Colour key (D-pad Right, the Right arrow), the Shape row or a click on the Shape hint opens the
Shape page: one slider per body shape value (see [Body shape](#body-shape)). On a pack piece the Colour key opens the
piece's Colour and options page instead. Back on the Shape page returns to the Body page.

### The closet's pages

The closet's pages show in the game's settings style on the Equipment page, over the game's list (hidden while they
show). The studio EVE stays visible. Up and down walk the rows, left and right change a value, Select runs a row,
Back (B, Esc, a right click) closes the page and goes back one level. A click on a row works too. Each page opened
from another goes on a stack: Back closes one page at a time, the game's list comes back with its selection once the
last one closes.

- Colour and options: Global colours first (see [Colours](#colours)), then the outfit's options (see
  [Outfit options](#outfit-options)) for an outfit that has some. The outfit shows on the studio while it is edited.
  On a game suit or an outfit with no options the page has Global colours only.
- A preset's page: Load, Overwrite with current look, Rename and Delete. Rename opens the name page. Overwrite and
  Delete ask with a Yes/No page.
- The name page: 12 places, each a rolling value of A to Z, a to z, 0 to 9, space and `-`, then Save. It starts from
  the preset's name, cut to 12. Left and right change a place, up and down move between places. Save names the preset.
- Yes/No pages: Reset Stellar Closet ("Every closet piece and colour comes off EVE"), Clear preview pictures and a
  preset's Delete. Yes runs it, No or Back does nothing.

Reset Stellar Closet runs `coop closet off`: every closet piece leaves EVE and `coop-closet.txt` is cleared. It sets
every colour role back to Off (`coop-closet-colour.txt` is deleted), sets every body shape value back to 0
(`coop-closet-shape.txt` is deleted), gives every pack outfit its pack's options back (`coop-closet-options.txt` is
deleted) and puts the studio camera and lights back to the game's. A notice says it is done. Presets stay.

A pause menu that closes, a tab change, `coop ui reset`, `coop ui off` or `coop off` closes every closet page, drops
the native hold and shows the game's list again. `coop off` also takes our rows, tiles and icons out of the game's
widgets. The kept look stays on EVE.

The closet's keys (J, L, I, K, U, O, C, Backspace, V, P, G, Shift+U and Shift+O) are bound when the mod loads, for
every player, since UE4SS cannot take a bind back. They act only while the Equipment page shows. On that page the
closet takes only the arrow keys, Space, Enter, Esc and G of the navigation keys, never W, A, S, D, Z or Q.

### Hints and clicks

Our hints sit in the game's own hint style at the bottom right, beside the game's hint bar. Our hints and the game's
bar take at most two rows, with the same gap between every two hints. Each hint is measured a frame after it is drawn,
then the line is laid out again with the measured widths. When the full labels need a third row, Colour & options
reads Customize. A result message (`<preset> saved`, `Preview picture saved for <name>.`) takes its hint's place for
2 s: it hides the hints it covers and adds no row. On the keyboard a one-key hint shows the game's square key icon
(`KeyIcon_KeyBoard_<key>`). A hint of several keys shows their names with no icon.

A hint with a mouse way is clickable. One left click acts: the game gives a hint its hover a frame after the click, so
a click that finds no hint hovered waits 0.3 s for one. The clickable hints:

| Hint | Where | Pad and keyboard | Click |
| --- | --- | --- | --- |
| Favorite | A custom outfit row of the Nano Suit list, a piece of a region page | R3, G | Marks the piece or takes the mark off |
| Sort | A region page of pieces | Triangle, F | Steps Default and Favorites |
| Colour & options | An outfit row, an earring row of ours, a hair tile, a pack piece of a region page | D-pad Right, the Right arrow (Y, F in the Hair Salon) | Opens its Colour and options page |
| Shape | The Body page off a pack piece | D-pad Right, the Right arrow | Opens the Shape page |
| Save preset | The Exterior grid | View, N | Saves the look as a new preset |
| Make preview | A row or tile of ours | View held, P | Starts Make preview |
| Take picture, Cancel | Make preview | A, Enter; B, Esc | Takes the picture; leaves Make preview |
| Camera/Lighting | Where the studio camera works | L3, C | Turns Camera/Lighting on |
| Light | Camera/Lighting | D-pad Right, V | The next light preset |
| Brightness | Camera/Lighting | Square held with LT or RT, Shift+U or Shift+O | A left click brighter, a right click darker |
| Reset | Camera/Lighting | R3, Backspace | Resets the camera |
| Leave | Camera/Lighting | B, C, Esc | Leaves Camera/Lighting |

### Glyphs

The closet draws its own glyphs: white line art, 41 tile glyphs for the 73 slots (`slots.lua` names each slot's), the
None glyph and 9 small glyphs (Original, Custom, the camera modes, the light presets). The sources are SVG files in
`tools/closet_icons/svg/`. `python3 -I tools/closet_icons/render.py` renders them with headless Edge or Chrome to
`mod/StellarCoop/Scripts/closet/ui/icons/<name>.png` (256 px, the small glyphs 64 px). The PNGs ship with the mod. An
Exterior icon shows its region's glyph (`head.png`, `torso.png`, `arms.png`, `hips.png`, `legs.png`, `body.png`). Render again after a change to an SVG; `tests/tools/closet_icons_test.py` checks each PNG against its SVG.

`equip/icons.lua` imports each glyph or picture it shows once with the engine's `ImportFileAsTexture2D` and gives a
row the texture's object path as its icon. A hidden image in the root set holds each texture, so the engine does not
free it. A texture that reads invalid is imported again.

### Preview pictures

A row or tile of ours shows the first of these that loads: the outfit's whole picture from the cache below, the
outfit's own picture from its pack (`Image` in `fits.lua`, used only when it loads as a texture), the slot's glyph.

Make preview takes a picture of a row or tile of ours from the studio camera: P on the keyboard, View held on a pad
or a click on the Make preview hint. A square guide opens centred on her head (the Head page, the Hair Salon) or on
her body (the other lists). It is projected from her bones on the studio's body mesh: Bip001-Head and Bip001-Neck for a
head, Bip001-Head and Bip001-L-Foot for her body. A head is framed at least 28 cm high. The camera keys, the sticks
and the mouse still move the view under the guide. Take picture (A, Enter or a click on its hint) saves what the guide
frames. Cancel (B, Esc or a click on its hint) leaves without a picture. On a preset row the picture shows the one whole
outfit worn now. The Make preview hint then reads `Preview picture saved for <name>.` or why it failed for 2 s (the
reason in UE4SS.log). The row shows the new picture at once.

`coop closet thumbs` makes the 256x256 pictures of every piece in game. It runs in the game world only, out of combat,
with the SBO menu closed and no cutscene. It does not start while one runs. The Make preview pictures row (Select, A or
a click) starts the same run while the game is paused on the Equipment page. Our rows are filled again when it ends.
Clear preview pictures asks with a Yes/No page, then deletes every picture:

- A capture rig stands 50 m above EVE: a `SceneCapture2D` that draws only its list with the game's final colours. The
  list holds one skeletal mesh, turned as EVE is, with every material section hidden on every LOD but the piece's.
  LOD 0 is forced and the textures are streamed in for 1 s before the outfit's first picture.
- One step a frame: an outfit's mesh, then for each picture its sections, then the capture framed on the piece's region
  (two bones of the mesh: head, torso, arms, hands, hips, legs, feet or the whole body) and its PNG written with
  `ExportRenderTarget`. When the export did not make the outfit's folder, the closet makes it and writes the picture
  again.
- The pictures go to `Mods\StellarCoop\closet-thumbs\<fit>\<slot>.png`, the whole outfit (as its pack shows it) as
  `full.png`. A fit id with characters a folder name may not hold gets those characters turned into `_` and 8 hex
  digits of a hash.
- `<fit>\stamp.txt` names the fit's mesh, skin slots and pieces once all its pictures are there. A fit whose stamp
  changed (its pack's mesh, its fit map) is captured again. `redo` captures every picture again.
- UE4SS.log gets one line an outfit (`closet thumbs: AiK_CH27_14595 12/12`) and the count at the end. A mesh that does
  not load skips its outfit with one line.
- It waits while the SBO menu is open, the game is paused off the Equipment page or shows a screen, EVE is not in the
  world, in a cutscene or in combat. It ends with the rig removed when it is done, at `coop off` and at a map change.
  The rig's path is kept in `coop-closet-thumbs.txt`, so the next Lua load removes a rig a reload left.

The pictures show the creators' assets. They stay on the player's PC: they are never shipped and never committed
(`.gitignore` lists `mod/StellarCoop/closet-thumbs/`). `tools/install.py` leaves that folder out of the install and the
release zip. The framing values are starting values, to tune in game.

### The studio camera

The studio camera works on the game's Equipment page: the Exterior grid, the game's lists, the Custom list and a
region page (the game's studio moves its zoom and yaw only on a list; pan and lights work on all of them). It moves
the game's own studio camera. On a closet page over a region page and in the Hair Salon its keys do nothing (one log
line).

- Keyboard and mouse, at any time on those lists: J and L turn 10 degrees, U and O zoom, I and K raise and lower 5 cm.
  Shift with I or K held raises, Shift with J or L held pans (20 cm/s). A right drag turns, a middle drag pans.
  Backspace resets the camera.
- Camera/Lighting (the camera mode): L3 on a pad, C on the keyboard or a click on its hint turns it on. L3, C, B,
  Esc or a click on the Leave hint leaves it. A closet page over a region page and the Hair Salon leave it too. Its
  hints show its keys (see [Hints and clicks](#hints-and-clicks)): pad glyphs while the game reads a pad, else the
  keys. The game's hint bar is hidden while it is on: the native hold keeps every game action away then. Our hints
  take its row, two rows in all. In Camera/Lighting:
  - Pad: the right stick turns (left and right) and zooms (up zooms in). LT held with the right stick pans and raises
    (20 cm/s at full). LT and RT alone zoom nothing: LT is the pan key. Square held with LT or RT steps the light's
    intensity. Square held with the right stick moves the light around her, with LT held too. D-pad Right takes the
    next light preset in place of the Colour key. R3 resets the camera in place of the favourite.
  - Keyboard: Shift with I, J, K or L pans and raises. Shift+U and Shift+O step the intensity. The Left and Right
    arrows move the light around her. Page Up and Page Down raise and lower it. V takes the next light preset.
    Backspace resets the camera.
  - Mouse: the wheel zooms. Shift with a right drag moves the light. A click on the Light, Brightness or Reset hint
    does what its keys do (a right click on Brightness makes it darker).

  The left stick keeps walking the game's list. A native stick hold keeps the game's own right stick turn and zoom
  still.

Out of camera mode the game's own rotate and zoom on the right stick keep working: the closet's steps go from the
studio's live values. Pan and height move the studio's camera carrier (the components tagged `Spline_Root`) up to
40 cm either way from where it stood when camera mode started. A reset puts zoom and yaw back to 0 and the carrier
back there, then nudges the zoom for 0.1 s so the studio camera moves back. Leaving the page puts the carrier back.

### Preview lighting

The studio's own four lights hang on EVE's hair and light only her head. A preset adds the old closet's point lights
close around her (in the studio camera's frame, so they follow its turn: a key in front, a fill at her side, rims
behind her) and dims the studio's hair lights so ours light her whole body. V, D-pad Right in Camera/Lighting or a
click on its Light hint takes the next one:

| Preset | Our lights | The studio's hair lights |
| --- | --- | --- |
| Game (the default) | None | Their own |
| Studio | A white key, a fill and a back rim | 0.3 times as bright, white |
| Warm | A warm key and fill | 0.3 times as bright, warm |
| Cool | A cool key and fill | 0.3 times as bright, cool |
| Rim | Two strong back lights and a weak key | The two rim lights as they are, the others 0.3 times |

Shift+O and Shift+U step the intensity of both up and down by 0.25, from x0.25 to x2. On a pad Square held with LT
or RT steps it in Camera/Lighting. A left or right click on the Brightness hint steps it there too. The light set in
Camera/Lighting stays on every closet page, list and row: no page changes it. The preset and the intensity are saved in `coop-closet-studio.txt` at each change and
survive a restart. Leaving the page, another tab, a map change or `coop off` takes our lights off and gives the studio
its own lights back. The preset goes on again at the next visit. Reset Stellar Closet sets Game at x1 again. The
values are starting values, to tune in game.

### Colours

One palette colours every worn piece, whatever pack it comes from. It has four roles:

| Role | What it colours | Parameter |
| --- | --- | --- |
| Primary | Main garments: tops, bottoms, bras, underwear, jackets, capes, hats, skin suits, full outfits | `Base Color Tint` |
| Secondary | Gloves, sleeves, shoes, legwear, belts, garters, thigh straps, harnesses, armbands, masks | `Base Color Tint` |
| Accent | Jewellery, piercings, rings, collars, glasses, hair accessories | `Base Color Tint` |
| Glow | Body glows (`Dermal`) | `EmissiveColor` |

A material slot takes the role of the closet slot its piece sits in (`Colour.SLOTS` in `colour.lua` lists all 73).
Her skin, tattoos, makeup, hair, face, eyes, nails and the weapon have no role. Each role is Off (the pack's own
colours) or On with its own colour: linear R, G and B, each 0 to 1.

The Global colours section on top of the Colour and options page has one row for each role. The row shows On or Off.
Left, right, Select or a click on the row turns it on or off. While a role is on, three slider rows follow it: Red,
Green and Blue, in 0-255 (the settings menu's own slider, `WB_Setting_Slider_Slot`). Left and right step a slider. A
click on its bar sets it there. A role turned on for the first time starts at 226 226 226 (the White swatch), which
keeps the look. A role turned off keeps its colour for the next time it is on. A colour change shows on the studio
and on EVE at once. It is saved at once in `coop-closet-colour.txt`, apart from the look. The palette survives a restart. The file holds one word for each role with a colour
(`primary=on:0.515,0.007,0.021`). A word of the earlier swatch file (`primary=crimson`) reads as that swatch's
colour, on. `coop closet colour <role> <swatch>` still takes the 14 swatch names: White, Black, Charcoal, Silver,
Gold, Crimson, Wine, Rose, Violet, Navy, Azure, Teal, Emerald and Sand.

On each shown material slot of a worn piece that a set role reaches, the closet makes a dynamic material instance
(it reuses one the game put there) and sets the role's parameter. `Base Color Tint` multiplies the piece's base
colour texture: the truest colour comes on a piece whose texture is white. A glow keeps its brightness and takes the
role's hue. A piece whose glow is off keeps it off. The glow of a piece in another role's slot (a jacket's, a
watch's) keeps the pack's colour. A piece whose material has no such parameter keeps its look. A slot with a colour
control of its pack outfit belongs to the outfit's options (see [Outfit options](#outfit-options)): the palette never
paints it.
The palette goes on again after every wear and mix again, in the same frame. A role set back to Off
gives each slot its own material back. Nothing changes while Tachy Mode pauses the mix. `coop off` and
`coop closet off` give EVE her own materials back. Reset Stellar Closet sets every role back to Off.

### Outfit options

The Colour key (D-pad Right on a pad, the Right arrow on the keyboard) on an outfit's row of the Nano Suit list, or
the Colour and options row, opens the outfit's Colour and options page: Global colours, then the outfit's options. The
studio shows the outfit while it is edited, worn or not. The option values apply to the outfit wherever it is worn.
An outfit with one variant and no toggle, colour, finish, number or shape key in its pack has Global colours only.

The page lists the outfit's name as a header row, then Variant when the pack has two variants or more, then a row
per section, each followed by its pieces. A piece is a material toggle of the pack. Its section is the slot of the
hand fit's piece on its material slot when there is one, else the slot its piece hint guesses from its name, else a
word of `Model.SECTION_WORDS` in its name, else Other. Sections follow the slot order, Other last. A follower
(`ControlledBy`) has no row: it takes its leader's value. A second toggle on one material slot has no row either.
The outfit's name and each section are header rows on the page.

- Variant shows the variant's name (`OutfitNames`), else its number of the count. Left and right step through the
  variants. A variant whose mesh does not load is skipped and logged once. The variant's mesh goes on with its
  `Materials` (an empty path keeps the mesh's own), then its `Parameters` (scalar, colour and texture values on the
  slot's dynamic material instance) and its `HiddenMats`. An asset that does not load is left out and logged once.
  `PonyPhysics` is not applied yet.
- A section row shows how many of its pieces show (`2/3`). Left, right, Select or a click turns every piece of the
  section off when all show, else on.
- A piece row shows On or Off. Left and right turn it. On a piece without controls, Select or a click turns it too.
- On a piece with controls (a colour, finish or number of the pack on its material slot or a follower's slot),
  Select or a click opens its controls as rows right below it. Select again closes them. Each row says its kind (Finish, Colour or Number), then the pack's `DisplayName` when
  that differs from the piece's name ("Colour: Bolero colour", or "Colour" alone under a piece named as the control).
  The rows are:
  - Finish (`TextureOptions`): the option's name (`OptionNames`). Left and right step through the options whose
    texture loads. A texture that does not load is left out and logged once.
  - Colour (`VectorControls`): Pack colour, a swatch's name or `R G B` in 0-255. Left and right step through Pack
    colour, the 14 swatches of `colour.lua` (with the pack's alpha) and Custom. Custom adds a row per channel its `Sliders` show (R, G and B when left out), in 0-255. Left and right
    step a channel by 1/20 of its `Min`..`Max` range (0..1 when left out).
  - Number (`ScalarControls`): the value with the decimals of its step. Left and right step it by the pack's `Step`,
    else 1/20 of its range (0..1 when left out), within `Min` and `Max`.
- The controls on a material slot that no piece has close the Other section, always shown.
- The Shape section lists the outfit's shape keys (`ShapeKeys`), each in its range and step as a number is.
- The last row, Reset this outfit, gives every value of the outfit its pack value back with Select or a click.

A pack value outside its range (an HDR glow above its `Max`) stays as it is until it is moved: a step puts it in the
range. A follower (`ControlledBy`) of a colour, finish, number or shape key has no row and takes its leader's value.
A colour channel, a number and a shape key show on the settings menu's slider row (`WB_Setting_Slider_Slot`), whose bar
shows the value's place in its range. A click on the bar sets the value at that place.

Back (B, Esc, a right click) closes the page. The game's list comes back as it was.

On a worn pack outfit the options layer writes every colour, number, finish and shape key it has, the pack value or
the kept one, so no value another mod set stays on screen. Colours, numbers and finishes go on the material slot's
dynamic instance (`SetVectorParameterValue`, `SetScalarParameterValue`, `SetTextureParameterValue`), after the
variant's `Parameters`. Shape keys go on the outfit's mesh with `SetMorphTarget` (`ShapeKeyName`, else `DisplayName`;
0 takes the curve off). They go on again in the same frame after each wear, map load, cutscene, rest and revive.
They are read back once a second, as the body shape is, so they come back after gun mode rebuilds her body. Only a
key that reads 0 for a value away from 0 counts as gone.
They also go on again after each change. A slot with a pack colour control belongs to the options layer: the Global
colours palette never paints it. `coop off` takes the shape keys off.

Each change is saved at once in `coop-closet-options.txt` per outfit and variant, apart from the look: only values
that differ from the pack's are kept. On a worn outfit a toggle change
shows on her at the next frame on the meshes she wears; a variant change puts the look on again. The toggles go into
every plan of the dress, so a wear, a map load, a cutscene or the watchdog's mix again keeps them. A kept value for an
outfit, variant or material slot that is no longer installed is ignored and logged once after each pack scan.

### Presets and favourites

The Presets button, first on the Exterior page, opens the Presets page in the game's suit-list style: Save current
look, then one row per preset. The row under the cursor shows its look on the studio.

- Save current look (pad A, Enter, Space or a left click) keeps the closet's whole look as preset n, the first free
  number, then opens the name page. With no name it shows as "Preset n". `coop closet preset rename <n> <name>`
  names a preset too.
- A preset row shows its look on the studio. A, Enter, Space or a left click opens its page: Load, Overwrite with
  current look, Rename and Delete. B, Esc or a right click goes back. A preset with a piece whose pack is gone shows
  "Missing pieces": Load wears the rest. A preset with none of its pieces left does not wear.

A preset holds every closet choice (whole outfit, region pieces, head pieces, pack earrings), each worn piece's
variant and option values, the four global colours and every Body Shape value. Load sets each of them, then wears
the choices. A failed wear puts every layer back.

A preset is a snapshot of how EVE looks. It holds SB's own suit, hair, earring and face accessory too, in each slot
with no closet choice, as the closet's stock piece of the same row. Load shows them through the closet: SB's save is
never written.
- An earring or face accessory slot SB leaves empty stays empty at Load: the closet hides what SB has equipped there
  then. Another closet choice in that slot, coop closet off and coop off show SB's piece again.
- An SB row the closet has no stock piece for yet is kept as its row. Load wears it once the closet knows it. Until
  then SB's own stays in that slot. The log says so.
- SB's ponytail is kept as shown: long, short or none, unless the preset has a ponytail of the closet's.
- An empty suit or hair slot is kept as its row only. No closet piece shows nothing there, so Load leaves SB's own.
- On an outfit's row R3 (pad), G (keyboard) or a click on the Favorite hint marks the outfit as a favourite or takes
  the mark off.
- On the Exterior grid View (pad), N (keyboard) or a click on the Save preset hint saves the look as a new preset. Its
  hint then reads `<preset> saved` for 2 s.

Presets and favourites are kept in `coop-closet-presets.txt`.

### Body shape

A pack's meshes can carry morph targets: the FitBase family, Muse and UPS, Minervha and Ayane's body and outfit
pairs declare them. The closet reads the morph target names of each worn mesh once per mesh path. The Shape page
(the Colour key or the Shape row on the Body region page) lists one slider per name that EVE's body mesh has or that
two worn meshes share. The slider shows its value from 0 to 100% in steps of 10. Left and right change it by 10. The
Body page has no Shape row while there is no such name. Neither fit map of today (Ocean Maid, Kunoichi Shadow) has morph targets: their looks show no shape row.
A mesh without morph targets cannot be refitted at run time.

A name EVE's body has goes on her body with `SetMorphTarget`. Every added piece whose mesh has the same name follows
it: the engine adds the body's morphs to each follower by name. A name her body lacks goes on each added piece that
has it. A value of 0 takes the name off. The shape goes on again in the same frame after every wear
and mix again. It also goes on again when a value changes. Once a second the closet reads its names back with
`GetMorphTarget`. Gun mode rebuilds her body by putting another body mesh on and hers back in one frame, which empties
the morph curves. A name that reads 0 is gone and puts the whole shape on again. So does a name that reads the value
of the pack's shape key on that piece: after the rebuild the options layer writes it back first. A name that reads
any other value is left alone: another mod wrote it last. A look that drops a name takes it off. Her own look (`coop closet off`, the None tile on the last piece) and `coop off` take the closet's names off her
body. A morph set by another mod stays. Nothing changes while Tachy Mode pauses the mix.

A shape change shows on the studio and on EVE at once. It is saved at once in `coop-closet-shape.txt`, apart from the
look. The shape survives a restart. Reset Stellar Closet sets every value back to 0.

### Head pieces

Hairs and ponytails go in the game's Hair Salon as tiles of ours (see [The Hair Salon](#the-hair-salon)): the pack
hairs and ponytails, then the game's own hairs the player does not own. The Head region page lists the other head
slots (face, eyes, glasses, headwear, mask) with None first: None leaves the game's own piece on her head. A head
pick never takes the worn suit off. A whole outfit keeps the worn head pieces. Head pieces are display only: her
equipment and the saves are never read or written. The closet swaps every piece itself.

- Stock pieces come from the game's own tables (`ItemTable`, `EquipmentTable`, `EquipmentMaterialTable`), read live
  at the first pack scan. Every hair row of the Hair category whose equipment row and mesh exist is listed: a row
  left out is logged once with why. Their ids are `SB.<ItemTable row>` (`SB.Hair_003`). The ponytails are
  `SB.Ponytail_Long`, `SB.Ponytail_Short` and `SB.Ponytail_None` (the No ponytail tile, never locked: it has nothing
  to load). A pack item whose id starts with `SB.` is refused, with a log line each scan.
- Two hairs the game ships without a table row are added by hand, their paths read in the game's asset data: Nyaaa
  (`SB.Hair_024`, `EVE_HR_14`) and Mecha Rabbit (`SB.Hair_025`, `EVE_HR_15`). Each has one variant (the mesh's own
  materials), no colour controls and no rotation. The stock ponytail rule below applies to them.
- A failed read is logged once. It leaves the stock rows out and keeps the two cut hairs. The read is made again at
  the next map load.

The ponytail rule: one ponytail shows at a time. A stock hair brings its own: `SB.Ponytail_Short` when the game's
ponytail is the short mesh (the game's ponytail length option), else `SB.Ponytail_Long`. A stock hair whose row hides
the ponytail hides it. A picked ponytail wins over the hair's own. A pack hair hides the game's ponytail: the detail of
a pack ponytail says that pack hairs usually carry their own. No ponytail hides it. The ponytail's cloth collision is
the hair's or ponytail's `PonyPhysics`, else the one the game names from her body mesh.

Colour: a stock hair's variants are its salon colours (the variations of its material group). Its options (set with
`coop closet option`: the Equipment page has no options page for a hair yet) are the Variant and, for each material whose parent chain reaches
`MA_CH_Hair`, Root colour and Tip colour (Dye colour too where the instance sets one) with R, G and B sliders. Other
masters (the Nikke hair, a hairpin) get no colour row. A stock ponytail worn with a stock hair that has colour
controls follows the hair's variant and colours. Under a stock hair with no colour controls (the two cut hairs among
them) or a pack hair the ponytail keeps its own variant and values.
A pack hair or ponytail has the options of its pack as a pack outfit does. The colour palette never paints a hair.

A hair's Colour and options page has a Parts section: the pack's own toggles, else one toggle per material slot of
its mesh, named `Part N (<slot name>)` (`Part N` for a slot with no name). A part turned off is hidden by its material
slot on EVE and on the studio, on a closet hair and on the game's own hair (through the stock hair fit that wears its
mesh, once a second). The hair's colour controls stay rows of Other. Taking the hair off and `coop off` show every
part again.

On EVE the Hair piece goes on her own `SBHair` component: its mesh, its AnimBP class, its physics asset (a cut hair's
own, else the mesh's own, else the one the game names after the mesh, as the game does), its variant's materials and a
stock row's rotation. The ponytail goes on `SBPonytail`. `SBPonytailShort` is hidden while the closet holds the
ponytail. The game's own pieces on these three components are read before the first change.

Once a second, unless the game is paused or shows one of its screens, the head part checks its pieces. A component
the game changed for 2 s (the Hair Salon, photo mode, a map load with a new EVE) gets the game's new look as the one to
give back and gets the closet's piece again. When something outside undoes every re-wear 5 times within 15 s, the
closet leaves her hair until the next wear, with one log line. `coop closet off` and `coop off` give the game's own
pieces back.

`coop-closet.txt` has a sixth field for the head: EVE's path, then one entry per component,
`|<name>;<mark>;<mesh>;<anim>;<physics>;<slot>=<material>,...;<visible 1|0>;<cloth>;<pitch>,<yaw>,<roll>`. It holds
the game's own pieces with a mark: `+` when the closet wears a piece there, `-` when it hides it, nothing when it
leaves it. The dress writes the line before each wear and again after a head wear that went on, so the marks are the
worn ones. At the next Lua load, once the catalogue is read, only a marked component is looked at. A `+` one still
showing a head piece's mesh or material, or a `-` one still hidden, gets the game's own pieces back. A salon change
the closet never wore over stays. When the kept look is worn again, a head piece whose pack is gone or whose mesh does
not load is left out and logged: the suit and the rest of the look are worn and kept. A look of gone head pieces only
leaves the file for a later Lua load. When the head part refuses five tries in a row, the look is worn without its
head pieces.

Presets keep the worn head pieces with their variants and values. A preset head piece whose pack is gone is left
out and logged: the preset still wears. A preset from an older file with no head piece leaves the worn ones on.
`coop closet thumbs` makes no picture of a head piece. A head piece has no body shape.

## Online sessions

The ghost's capture (`online/partner/capture.lua`) reads every skeletal mesh component on EVE. Pieces on EVE show on
the friend's ghost up to the native part's limit of 32 parts (`kMaxParts`, `native/src/game/core.h`). A mod mesh shows
on the ghost only when `link.mod_assets()` lists it: the assets the installed CNS packs declare (`coop-cns.txt`, from
the native scan in `native/src/link/pak_list.h`) and those of a mod both players have.

## The parts probe

`coop closet probe <n>` tests Stellar Blade's own widget parts (1-5) and the reads
for its camera and fit maps (6). Run one test at a time in the game world, out of combat, with the Steam link (the
kit needs it). Each check writes `probe: PASS <n> <check>` or `probe: FAIL <n> <check>: <why>` to UE4SS.log. The first FAIL ends the test. Each test
ends with `probe: END <n> <passed>/<total>`. `NOTE` lines say what to do or what was seen.

| Test | What it shows | What to do |
| --- | --- | --- |
| 1 | The hair salon's grid filled with 8 data objects: the tiles, a selection, a GC | Click tiles for 10 s at the end |
| 2 | One grid slot alone: icon, name, focus glow, equipped and locked marks | Nothing |
| 3 | 9 pause-menu tab buttons: labels, the focus walked along them | Move the mouse over the tabs for 10 s at the end |
| 4 | The NanoSuit detail panel in its three craft states | Nothing |
| 5 | Focus and input with the parts on screen, then a map change | Press Esc when asked, then fast travel |
| 6 | Reads for the camera and fit work: EVE's bones, the camera's FOV, mesh slot names, LODs, skin parameters | Nothing |
| 7 | The live read of the stock hair tables for the head pieces | Nothing |

A test ends by itself after 30 s (test 5: 90 s, test 6: 300 s). `coop closet probe off` ends it at once. While a test
holds the input (the mouse windows of tests 1, 3 and 5), `coop ui reset` gives it back and ends the test. In test 5 the
game gets its keys back before the fast travel. Tests 1-5 touch only their own widgets. Test 6 reads EVE and loads
meshes. Test 7 reads the tables and loads the hair materials. No test writes to EVE, the closet's look or a save.

Test 6 logs one line per check:

- `PASS 6 bones: <n> bones; head=<i> neck=<i> spine=<i> upperarm_l=<i> ...`: the index of the first bone whose name
  holds each part (`-` when none). `NOTE 6 bones <first>-<last>:` lines list every bone name, 40 to a line.
- `PASS 6 fov:` the local player's `AspectRatioAxisConstraint`, the camera's `GetFOVAngle()` and the kit's UI
  viewport.
- `NOTE 6 slots: <path> <index>=<slot name> ...` for each of the four body-only meshes and the game suits' meshes
  (`Probe.MESHES`, one load a frame), then `PASS 6 slots: <n> meshes, <k> not found`.
- `PASS 6 lods:` for each fit-mapped outfit (Ocean Maid, Kunoichi Shadow), its LOD count and the size of each
  LOD1+ `LODMaterialMap`.
- `PASS 6 skin: <fit> <slot> <material> tex=<names> vec=<names>; ...` for each skin slot of the fit on EVE's body,
  or `no closet fit on the body (<mesh>)`.

A read that raises logs `SKIP 6 <check>: not verified: <why>` and the test goes on. A SKIP does not count as passed.

Test 7 runs the stock read (`head/stock.lua`'s `Stock.build`) once and logs
`probe: PASS 7 stock: <n> hairs, <m> ponytails`, or `probe: FAIL 7 stock: <why>` when the read fails. The two cut
hairs are always there, so 2 hairs or fewer fail too (`no stock hair row read`). It passed in game on 27 Nov 2026 with
25 hairs and 3 ponytails.

## Tests

The Lua tests are in `tests/lua/closet/`. All but `off_test.lua` and `closet_test.lua` run their named checks through
`run.lua`, with the assertions of `helpers.lua`.

- `off_test.lua` checks that a failure of this module at load turns this module off alone.
- `closet_test.lua` checks `coop closet`: its status line, the use line and `coop closet thumbs`.
- `wiring_test.lua` runs `wiring.lua` over stub parts: `coop off` stops each part under a guard of its own. The dress
  refuses while SBO's own state holds EVE's body, read through its modules' exports. It checks the Equipment page's
  gates, the pack catalogue read at the page's first show, the list and salon pace, the Closet row and that no
  `closet_menu` or `closet_tab` export is left.
- `native_test.lua` runs `native.lua` over a fake DLL: the pad, key, arrow and click reads, the holds, the open on
  Equipment and the read of SB's equipped items. Each export gets the count of arguments the native part expects. An
  older DLL without an export gives nil and one log line.
- `slots_test.lua` checks the slot list: unique ids, the apply order by layer, each slot's kind and menu, the
  ghost-part rule, the adult menu, the menu lists, the left and right pairs and each slot's glyph PNG.
- `fits_test.lua` checks the fit maps: each names every material slot of its mesh once, in known slots and regions;
  the lookups.
- `json_test.lua` runs the JSON decoder: values, escapes, errors by line, a BOM, comments and trailing commas; no
  raise on bad text.
- `cns_import_test.lua` runs the CNS-format import on samples written from the format's docs: the slot of each
  `FitMeshType`, the variants, `UserConfigs`, the piece hints, bad entries, `CnsImport.should_read` and the merge of
  packs by `UniqueFitID`.
- `packs_test.lua` runs the pack catalogue: the DLL's `coop-cns-packs.txt`, the read of each pack, the stamp cache,
  the log said once and the catalogue by `UniqueFitID`.
- `dress_test.lua` runs `coop closet wear` over fake UE4SS objects: the plan, the mix on EVE, her own look kept and
  given back, the watchdog, the body rule, the copy of the ghost's resolve and skeleton guard; the refusals.
- `colour_test.lua` runs the colour layer on a fake dress and fake components: every slot's role, the swatches, a
  role on and off with its channels, instances only where a set role reaches, the parameter names, the palette put on
  again after a wear, Off giving the materials back, the palette file and `coop closet colour`.
- `shape_test.lua` runs the shape layer on a fake dress and fake components and meshes: the morph
  names read once per mesh path, the rows the rule allows, the steps from 0 to 100, the values on the body and on the
  pieces for the names the body lacks, the shape put on again after a wear, her own look, the shape file, `coop off`
  and `coop closet shape`.
- `options_test.lua` runs the options layer on a fake dress: followers, values per outfit and variant
  kept only when they differ from the pack, gone values said once, the tick, reset and off. On fake components it
  checks the colours (swatches and Custom channels), a value above its range, the steps, the finishes and a missing
  texture, the numbers, the shape keys and the values written again after a new look. With the shape layer on the
  same component and the same name it checks that nothing is written again after the first paint. It runs
  `coop closet option` too.
- `presets_test.lua` runs the presets over the real options layer and a fake dress: a save and a
  wear of the outfit, its variant and its values, the numbers after a delete, a rename, a preset of a gone outfit,
  the favourites, the file read back and `coop closet preset` and `coop closet favourite`.
- `thumbs_test.lua` runs `coop closet thumbs` on a fake game: the queue, one capture a frame, the
  sections, the rig's settings and its removal on each end path, the refusals, the SBO menu's wait and the framing.
- `model_test.lua` checks the closet's data model: the regions, the rows, the tiles and the choice edits.
- `equip/` holds the Equipment page's tests, over the fake widgets of `equip/fakes.lua`: `rows_test.lua` (our rows
  and the filter), `list_test.lua` (our rows in the game's lists, added once after a rebuild, a freed list never read),
  `salon_test.lua` (our Hair Salon tiles), `studio_test.lua` (the studio EVE's look), `buttons_test.lua` (the Exterior
  icons), `region_list_test.lua` (a region's page), `icons_test.lua` (the imported icons), `page_test.lua` (hover,
  select, wear, the favourite and Colour keys, the page stack, the native hold, camera mode and preview pictures, each
  on the pad and on the keyboard and mouse), `page_model_test.lua` (the Colour and options page, the preset, name,
  Yes/No and Shape pages) and `camera_test.lua` (the studio camera and lights).
- The HUD entry's test moved with the entry to `tests/lua/ui/kit/menu_hud_test.lua`: the SBO menu owns the entry now.
- `probe_test.lua` runs `coop closet probe` over a fake kit and fake widgets: the runner, its console words and the
  tests of the game's parts.
- `pin_test.lua` runs the hairpin band (`pin.lua`) over fake UE4SS objects: a worn body with no `SC_HairACC` socket
  takes the pin on the socket's bone, a body with the socket leaves it, the give-back, a socket that does not read and
  a pin left on the bone by a reload.
- `suits_test.lua` runs the game's own suits (`suits.lua`): each NanoSuit row as a Full outfit fit under Original, the
  colour versions as variants of their base, a variant's mesh, rows on one alias and a step that raises.
- `head/stock_test.lua` runs the stock read on fake tables and materials: the rows, a missing or raising table, a
  material row with no index, the cut hairs, the build with a failed read, the colour controls on hair materials only,
  a colour from a parent, the stock ponytails, a hair that hides the ponytail and rows left out.
- `head/wear_test.lua` runs the head part on a fake EVE: a stock hair and its ponytail in its colour, a pack hair's
  AnimBP, cloth collision and hidden ponytails, No ponytail, off, field 6 and the restore (after two wears, a salon hair
  with nothing worn), the watchdog's re-wear after 2 s, the fight limit, a new EVE, `parts`, `rewear`, a refusal,
  the hair physics rule; the made Glasses, Headwear and Mask pieces: worn, one per slot, taken off, swept at the
  next load, made again on a new EVE.
- `head/made_test.lua` runs `head/made.lua` on a fake EVE: the head socket and its rotation, the master pose for a
  piece on the body's skeleton, a component that is not made, the destroy and the sweep.

`tests/tools/closet_icons_test.py` checks each glyph PNG against its SVG: its size, RGBA and the SVG's style. The
native tests `tests/native/closet/keys_test.cpp` and `tests/native/closet/packs_test.cpp` check the closet's reads as
the DLL hands them to Lua (`closet/keys.h`) and the CNS pack list (`closet/packs.h`). `equip_hold_test.cpp` checks the
native hold on the game's Equipment and Hair Salon input (`closet/equip_hold.h`). `pause_open_test.cpp` checks the
pause menu's open on its Equipment page for the Closet row (`closet/pause_open.h`).
