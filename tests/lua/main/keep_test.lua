-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The keep (core/keep.lua; core/keep_test tests it) through main.lua: set up once the link exists, coop-keep.txt
-- written through link.write_file by the 250 ms pass, which runs it after coop off too, so the status line's
-- reason=coop_off turns it off and a talk asked then never waits for good.
-- The path budget: Keep.MAX is game/keep.h's kMaxPaths, and the paths the modules want while main.lua builds them fit
-- in it, with no "paths kept already" line. Modules want their paths when they are made (core/keep.lua). Most of them
-- are fakes in fixture.lua, so this counts only the real ones the fixture loads (core/actors.lua, the Online page, day
-- and night, the Xion lift, SBO Xion's people): the kit's assets and parts, the scenes, gun mode, Matrix 13's moves and
-- breakables and the other faked modules' paths are not counted.
dofile('tests/lua/main/fixture.lua')
local Keep=require('core.keep')
local PATH='/Game/T/Kept.Kept'
local h=assert(io.open('native/src/game/keep.h')):read('a')
assert(Keep.MAX==tonumber(h:match('constexpr int kMaxPaths = (%d+);')),"Keep.MAX is game/keep.h's kMaxPaths")
Keep.reset()
local wanted,want={},Keep.want -- Every valid path a module wants, counted once, kept or not.
local function count() local n=0; for _ in pairs(wanted) do n=n+1 end; return n end
Keep.want=function(paths)
    for _,p in ipairs(paths) do if Keep.path_ok(p) then wanted[p]=true end end
    return want(paths)
end
settings_text,status_text,in_world='',plain,true
load_main(true)
assert(count()>0 and count()<=Keep.MAX,count()..' paths wanted at the boot, at most '..Keep.MAX)
assert(not table.concat(printed,'|'):find('paths kept already',1,true),'No path refused for a full keep')
Keep.want=want
Keep.want({PATH})
status_text='mod=v proto=3 steam=ready\nengine=on keep=0 0 0\nlink=none lobby=0\nlast=#1 ready\n'
quarter()
assert((link_files['coop-keep.txt'] or ''):find(PATH..'\n',1,true),'The pass wrote coop-keep.txt')
assert(Keep.wanted(PATH) and not Keep.ready(),'Waits for the native part')
coop('off')
status_text='mod=v proto=3 steam=ready\nengine=off reason=coop_off\nlink=none lobby=0\nlast=#1 ready\n'
quarter()
assert(Keep.ready() and not Keep.wanted(PATH),'Off after coop off')
assert(logged('keep: off for this Lua load (the native part is off: coop_off); assets load as before'))
Keep.reset()
io.stdout:write('main keep_test ok\n')
