-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The pack catalogue (closet/packs.lua): the DLL's pack list (coop-cns-packs.txt), the read of each pack, the stamp
-- cache, the log said once and the catalogue by UniqueFitID. Samples are written here; no creator's pack is copied.
local run=dofile('tests/lua/closet/run.lua')
local Packs=require('closet.packs')
local Index=require('closet.cache.index')

local PAKS='C:\\SB\\Content\\Paks'
local LIST='C:\\SB\\Binaries\\Win64\\Mods\\StellarCoop\\coop-cns-packs.txt'

local function pack(id,name,extra)
    return ('[{"UniqueFitID":"%s","DisplayName":"%s","OutfitPaths":["/Game/M/A.A"]%s}]'):format(id,name,extra or '')
end

-- A loader on fake files: list = the list file's text (nil: no file), files = {[path from Content\Paks] = text or
-- false for a file io.open cannot open}, copies = {[name] = text} of the DLL's copies beside the list. Returns the
-- loader, the log lines and the reads by full path.
local DIR=LIST:match('^(.*)\\')
-- more: the loader's other fields (index, size, clock).
local function fake(list,files,copies,more)
    local env={list_text=list,files=files,copies=copies or {},logs={},reads={}}
    more=more or {}
    env.loader=Packs.new({paks=PAKS,list=LIST,log=function(m) env.logs[#env.logs+1]=m end,
        index=more.index,size=more.size,clock=more.clock,
        read=function(path,limit)
            env.reads[path]=(env.reads[path] or 0)+1
            if path==LIST then
                if env.list_text==nil then return nil,LIST..': No such file or directory',2 end
                return env.list_text
            end
            local text
            if path:sub(1,#DIR+1)==DIR..'\\' then text=env.copies[path:sub(#DIR+2)]
            else text=env.files[path:sub(#PAKS+2)] end
            if not text then return nil,path..': Invalid argument',22 end
            return limit and text:sub(1,limit) or text
        end})
    return env
end

local function count(logs,needle)
    local n=0
    for _,m in ipairs(logs) do if m:find(needle,1,true) then n=n+1 end end
    return n
end

local A='~mods\\A\\a.dekcns.json'
local B='~mods\\B\\b.dekcns.json'

local tests={
    entries_parse_filter_and_sort=function()
        local e=Packs.entries('9 20 ~mods\\Z Pack\\z.dekcns.json\r\n'..
            '123 456 ~mods\\A\\a.dekcns.json\n'..
            'not a line\n'..
            '5 6 ~mods\\CustomNanosuitSystem\\Cosmetics\\DekCNS-Hairs.dekcns.json\n'..
            '7 8 ~mods/CustomNanosuitSystem/Repacked/X/X.dekcns.json\n'..
            '1 2 ~mods\\N\\NoDotDekcns.json\n'..
            '3 4 ~mods\\R\\readme.json\n')
        same(e,{{path='~mods/CustomNanosuitSystem/Repacked/X/X.dekcns.json',size=7,time=8},
            {path='~mods\\A\\a.dekcns.json',size=123,time=456},
            {path='~mods\\N\\NoDotDekcns.json',size=1,time=2},
            {path='~mods\\Z Pack\\z.dekcns.json',size=9,time=20}},'kept, sorted by path, space and case kept')
        same(Packs.entries(''),{},'empty list')
        -- A path the DLL copied (a byte outside ASCII): a tab, then the copy's name; any other name is no copy.
        local U='~mods\\Tenues d\'\195\169t\195\169\\robe.dekcns.json'
        same(Packs.entries('5 6 '..U..'\tcoop-cns-pack-12.json\n7 8 ~mods\\B\\b.dekcns.json\t..\\x.json\n'),
            {{path='~mods\\B\\b.dekcns.json',size=7,time=8},{path=U,size=5,time=6,copy='coop-cns-pack-12.json'}},
            'the copy named, the path without it')
        same(Packs.entries(nil),{},'no text')
    end,
    scan_builds_catalogue_by_unique_fit_id=function()
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',{[A]=pack('a.suit','Suit A'),[B]=pack('b.hair','Hair B',
            ',"FitMeshType":"Hair"')})
        local cat,report=env.loader.scan()
        eq(cat['a.suit'].DisplayName,'Suit A') eq(cat['a.suit'].File,A,'File') eq(cat['b.hair'].Slot,'Hair')
        eq(env.reads[PAKS..'\\'..A],1,'read at Content\\Paks plus the listed path')
        same({report.packs,report.reused,report.items},{2,0,2},'report') same(report.failed,{},'no failure')
        eq(env.loader.catalogue(),cat,'catalogue() is the last scan')
    end,
    a_copied_pack_is_read_from_its_copy=function()
        -- Lua's io.open cannot open the UTF-8 path (false: the fake refuses it), so the copy beside the list is read;
        -- the pack keeps its own path in the catalogue and the report.
        local U='~mods\\Tenues d\'\195\169t\195\169\\robe.dekcns.json'
        local env=fake('5 6 '..U..'\tcoop-cns-pack-1.json\n1 1 '..A..'\n',{[U]=false,[A]=pack('a.suit','Suit A')},
            {['coop-cns-pack-1.json']=pack('e.robe','Robe')})
        local cat,report=env.loader.scan()
        eq(cat['e.robe'].DisplayName,'Robe') eq(cat['e.robe'].File,U,'File is the pack, not the copy')
        eq(env.reads[DIR..'\\coop-cns-pack-1.json'],1,'the copy read') eq(env.reads[PAKS..'\\'..U],nil,'never the path')
        eq(env.reads[PAKS..'\\'..A],1,'an ASCII path still read in place')
        same({report.packs,report.items},{2,2}) same(report.failed,{},'no failure')
        -- A copy that is missing fails that pack alone, logged once with the copy's name.
        env=fake('5 7 '..U..'\tcoop-cns-pack-1.json\n',{[U]=false},{})
        cat,report=env.loader.scan()
        ok(report.failed[U]) eq(count(env.logs,'coop-cns-pack-1.json'),1,'logged with the copy')
    end,
    catalogue_is_empty_before_the_first_scan=function()
        same(fake('',{}).loader.catalogue(),{})
    end,
    equal_stamp_reuses_without_a_read=function()
        local env=fake('1 1 '..A..'\n',{[A]=pack('a','A')})
        env.loader.scan()
        local cat,report=env.loader.scan()
        eq(env.reads[PAKS..'\\'..A],1,'one read') eq(report.reused,1,'reused') eq(cat.a.DisplayName,'A')
        eq(env.reads[LIST],2,'the list is read at each scan')
    end,
    changed_stamp_rereads=function()
        local env=fake('1 1 '..A..'\n',{[A]=pack('a','Old')})
        env.loader.scan()
        env.list_text='1 2 '..A..'\n' env.files[A]=pack('a','New')
        local cat,report=env.loader.scan()
        eq(env.reads[PAKS..'\\'..A],2,'read again') eq(report.reused,0) eq(cat.a.DisplayName,'New')
        env.list_text='2 2 '..A..'\n' env.files[A]=pack('a','Size')
        eq(env.loader.scan().a.DisplayName,'Size','a size change re-reads too')
    end,
    gone_file_leaves_the_catalogue=function()
        local env=fake('1 1 '..A..'\n1 1 '..B..'\n',{[A]=pack('a','A'),[B]=pack('b','B')})
        env.loader.scan()
        env.list_text='1 1 '..A..'\n'
        local cat,report=env.loader.scan()
        eq(cat.b,nil,'b gone') eq(cat.a.DisplayName,'A') eq(report.packs,1)
    end,
    parse_error_logged_once_per_path_and_stamp=function()
        local env=fake('1 1 '..A..'\n1 1 '..B..'\n',{[A]='[{"UniqueFitID": ',[B]=pack('b','B')})
        local cat,report=env.loader.scan()
        eq(cat.b.DisplayName,'B','the other pack loads') ok(report.failed[A],'failed names the pack')
        env.loader.scan()
        eq(count(env.logs,A..': json'),1,'logged once over two scans')
        env.list_text='1 2 '..A..'\n1 1 '..B..'\n'
        env.loader.scan()
        eq(count(env.logs,A..': json'),2,'a new stamp logs again')
    end,
    entry_errors_are_logged_and_the_good_entries_load=function()
        local env=fake('1 1 '..A..'\n',{[A]='['..pack('a','A'):sub(2,-2)..',{"DisplayName":"no id"}]'})
        local cat,report=env.loader.scan()
        eq(cat.a.DisplayName,'A') eq(report.failed[A],nil,'a pack with one good outfit did not fail')
        eq(count(env.logs,'no UniqueFitID'),1,'the bad entry is logged')
    end,
    duplicate_id_keeps_the_first_and_warns_once=function()
        local env=fake('1 1 '..B..'\n1 1 '..A..'\n',{[A]=pack('same','From A'),[B]=pack('same','From B')})
        local cat,report=env.loader.scan()
        eq(cat.same.DisplayName,'From A','first by sorted path') eq(cat.same.File,A) eq(report.items,1)
        env.loader.scan()
        eq(count(env.logs,'same'),1,'one warning over two scans')
        ok(env.logs[1]:find(A,1,true) and env.logs[1]:find(B,1,true),'it names both files: '..env.logs[1])
    end,
    unopenable_path_logged_once=function()
        local env=fake('1 1 '..A..'\n1 1 '..B..'\n',{[A]=false,[B]=pack('b','B')})
        local cat,report=env.loader.scan()
        eq(cat.b.DisplayName,'B') ok(report.failed[A],'failed')
        env.loader.scan()
        eq(count(env.logs,'Invalid argument'),1,'logged once over two scans')
    end,
    too_large_pack_skipped=function()
        local big=pack('big','Big')..(' '):rep(Packs.MAX_BYTES)
        local env=fake('1 1 '..A..'\n',{[A]=big})
        local cat,report=env.loader.scan()
        eq(cat.big,nil,'not parsed') ok(report.failed[A],'failed') eq(count(env.logs,'larger than'),1)
    end,
    items_by_slot_sorted_by_name=function()
        local env=fake('1 1 '..A..'\n1 1 '..B..'\n',{
            [A]='['..pack('z','Zeta'):sub(2,-2)..','..pack('h','Hair',',"FitMeshType":"Hair"'):sub(2,-2)..']',
            [B]='['..pack('m','alpha'):sub(2,-2)..','..pack('a2','Beta'):sub(2,-2)..','..
                pack('a1','Beta'):sub(2,-2)..']'})
        env.loader.scan()
        local ids={}
        for _,item in ipairs(env.loader.items('FullOutfit')) do ids[#ids+1]=item.UniqueFitID end
        same(ids,{'m','a1','a2','z'},'alpha, Beta (a1 then a2), Zeta: by name in any case, then by id')
        eq(#env.loader.items('Hair'),1) same(env.loader.items('Face'),{})
    end,
    object_instead_of_list_reads_as_empty=function()
        local env=fake('1 1 '..A..'\n',{[A]=pack('a','A',',"UserConfigs":{"VectorControls":{},'..
            '"ScalarControls":{"Name":"x"},"MaterialToggles":[{"DisplayName":"Boots","MaterialIndex":1}]}')})
        local item=env.loader.scan().a
        same(item.UserConfigs.VectorControls,{}) same(item.UserConfigs.ScalarControls,{})
        eq(#item.UserConfigs.MaterialToggles,1)
    end,
    no_list_file_is_an_empty_catalogue_said_once=function()
        local env=fake(nil,{})
        local cat,report=env.loader.scan()
        same(cat,{}) eq(report.why,'no pack list') eq(report.packs,0)
        env.loader.scan()
        eq(count(env.logs,'no pack list'),1,'said once')
        local none=Packs.new({list=LIST,read=function() error('no read without a pack folder') end,log=function() end})
        eq(select(2,none.scan()).why,'no pack folder','no folder, no read')
    end,
    -- tests/lua/main/session_ui_test.lua: the boot read is quiet (the DLL may list the packs after the closet's first
    -- pass); with no list it says nothing. A later scan says why.
    a_quiet_read_says_no_why_a_later_scan_does=function()
        local env=fake(nil,{})
        env.loader.begin(nil,true)
        local done,cat,report=env.loader.step(1)
        eq(done,true) same(cat,{}) eq(report.why,'no pack list')
        eq(count(env.logs,'no pack list'),0,'quiet: no line')
        env.loader.scan()
        eq(count(env.logs,'no pack list'),1,'the scan says it')
    end,
    rescan_picks_up_a_new_list=function()
        local env=fake(nil,{[A]=pack('a','A')})
        env.loader.scan()
        env.list_text='1 1 '..A..'\n'
        local cat,report=env.loader.scan()
        eq(cat.a.DisplayName,'A') eq(report.why,nil)
    end,
    report_line=function()
        eq(Packs.line({packs=3,reused=1,items=5,failed={[A]='x'}}),
            'closet packs: 3 packs (1 reused, 0 from the index, 0 read), 0 new, 0 changed, 0 removed, 5 outfits, '..
            '1 failed, 0 ms in 0 steps')
        eq(Packs.line({packs=2,reused=0,indexed=1,read=1,new=1,changed=0,removed=3,items=2,failed={},ms=4.4,steps=2,
            check=true}),'closet packs: load check: 2 packs (0 reused, 1 from the index, 1 read), 1 new, 0 changed, '..
            '3 removed, 2 outfits, 0 failed, 4 ms in 2 steps')
        eq(Packs.line({packs=0,reused=0,items=0,failed={},why='no pack list'}),
            'closet packs: no pack list (coop-cns-packs.txt: an older DLL or no start yet)')
    end,
    -- Feature (1) of the perf round: a second game session takes each unchanged pack from the index, no read.
    index_keeps_packs_across_sessions=function()
        local disk={}
        local function index()
            return Index.new({file='I',version='v1',read=function(p) return disk[p] end,
                write=function(p,t) disk[p]=t; return true end,log=function() end})
        end
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()})
        local _,report=env.loader.scan()
        same({report.read,report.indexed,report.new},{2,0,2},'first session: read and parsed, all new')
        ok(disk.I,'the index written')
        env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()})
        local cat
        cat,report=env.loader.scan()
        same({report.read,report.indexed,report.new,report.changed,report.removed},{0,2,0,0,0},'second session')
        eq(env.reads[PAKS..'\\'..A],nil,'no pack read') eq(cat.a.DisplayName,'A') eq(cat.b.File,B,'File set')
        -- A changed, B gone, C new: only A and C are read; the index keeps A's new stamp and C, not B.
        local C='~mods\\C\\c.dekcns.json'
        files[A],files[C]=pack('a','A2'),pack('c','C')
        env=fake('1 9 '..A..'\n3 3 '..C..'\n',files,nil,{index=index()})
        cat,report=env.loader.scan()
        same({report.read,report.indexed,report.new,report.changed,report.removed},{2,0,1,1,1},'changes counted')
        eq(cat.a.DisplayName,'A2') eq(cat.b,nil,'B left the catalogue')
        ok(not disk.I:find(B,1,true),'B left the index') ok(disk.I:find('1:9',1,true),"A's new stamp kept")
    end,
    a_read_in_steps_keeps_to_its_budget=function()
        local now=0
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{clock=function() now=now+0.003; return now end})
        eq(env.loader.step(0.004),false,'one pack, then the budget is spent') ok(env.loader.busy())
        same(env.loader.catalogue(),{},'no catalogue before the read ends')
        eq(env.loader.step(0.004),false,'the second pack, then the end waits')
        local done,cat,report=env.loader.step(0.004)
        eq(done,true,'the end') eq(cat.b.DisplayName,'B') eq(report.steps,3)
        ok(not env.loader.busy()) eq(count(env.logs,'in 3 steps'),1,'one line for the read')
        -- A page that cannot wait ends a read in steps at once.
        env.loader.begin()
        eq(env.loader.scan().a.DisplayName,'A','scan ends it') ok(not env.loader.busy())
    end,
    -- Review of 32806452: a pack that raises (here a bad index) is left out; the read goes on and ends.
    a_pack_that_raises_is_left_out=function()
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local index={open=function() return 0 end,known=function() return {} end,save=function() end,put=function() end,
            get=function(path) if path==A then error('bad item') end end}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index})
        local done,cat,report
        for _=1,5 do done,cat,report=env.loader.step(math.huge) if done then break end end
        ok(done,'the read ended') eq(cat.a,nil,'the raising pack left out') eq(cat.b.DisplayName,'B')
        ok(report.failed[A]:find('bad item'),'its why') eq(count(env.logs,'left out: '),1,'said once')
    end,
    -- Review of 32806452: the index write is a step of its own. Perf round 18 (run35a 16:09:00-03: 'packs' passes of
    -- 16-67 ms after an install): any pack file to parse starts a step, however small, so no step parses two. Packs in
    -- the index go on in a step while it is under its budget.
    a_pack_file_to_parse_starts_a_step=function()
        local now=0
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{clock=function() now=now+0.0001; return now end})
        eq(env.loader.step(0.004),false,'A, then B waits') eq(env.reads[PAKS..'\\'..B],nil,'B not read yet')
        eq(env.loader.step(0.004),false,'B alone, the end waits') eq(env.reads[PAKS..'\\'..B],1)
        local done,cat,report=env.loader.step(0.004)
        ok(done,'the end on its own step') eq(cat.b.DisplayName,'B') eq(report.steps,3)
        -- A next session: both packs from the index, in one step under the budget.
        local disk={}
        local function index()
            return Index.new({file='I',version='v1',read=function(p) return disk[p] end,
                write=function(p,t) disk[p]=t; return true end,log=function() end})
        end
        env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index(),clock=function() now=now+0.0001; return now end})
        env.loader.scan()
        env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index(),clock=function() now=now+0.0001; return now end})
        eq(env.loader.step(0.004),false,'the index opened, both packs from it, the end waits')
        eq(env.reads[PAKS..'\\'..A],nil,'no pack read') same(env.loader.catalogue(),{},'not ended yet')
        done,cat,report=env.loader.step(0.004)
        ok(done) eq(report.indexed,2) eq(report.steps,2)
    end,
    -- Perf round 18 (run35d 16:28:36: 'restore 40.0' on the title, closet-index.txt read whole in one pass): the index
    -- file is opened in steps of closet/cache/index.lua's CHUNK bytes before the packs.
    the_index_opens_in_steps=function()
        local disk={}
        local reads=0
        local function index()
            return Index.new({file='I',version='v1',read=function(p,limit,at)
                    reads=reads+1
                    local t=disk[p]
                    if t and limit then return t:sub((at or 0)+1,(at or 0)+limit) end
                    return t
                end,write=function(p,t) disk[p]=t; return true end,log=function() end})
        end
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()}).loader.scan()
        local chunk=Index.CHUNK
        Index.CHUNK=64
        local good,why=pcall(function()
            local now=0
            local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index(),
                clock=function() now=now+0.003; return now end})
            reads=0
            local steps=0
            repeat steps=steps+1 until env.loader.step(0.004) or steps>100
            ok(reads>2,'read in chunks: '..reads) ok(steps>2,'over several steps: '..steps)
            eq(env.reads[PAKS..'\\'..A],nil,'both packs from the index')
            eq(env.loader.catalogue().b.DisplayName,'B')
            eq(count(env.logs,'steps, 2 pack(s) known (perf round 18)'),1,'its line')
        end)
        Index.CHUNK=chunk
        ok(good,why)
    end,
    -- Perf round 19 (run36a 18:16:04-09: 'packs' passes of 16 to 51 ms, each a pack file parsed whole): a large pack's
    -- decode and its index line go on over steps to the budget; the file is read once; its catalogue is the scan's.
    a_large_pack_is_parsed_over_steps=function()
        local parts={}
        for i=1,200 do parts[#parts+1]=pack('o'..i,'Outfit '..i):sub(2,-2) end
        local files={[A]='['..table.concat(parts,',')..']',[B]=pack('b','B')}
        local disk={}
        local function index()
            return Index.new({file='I',version='v1',read=function(p) return disk[p] end,
                write=function(p,t) disk[p]=t; return true end,log=function() end})
        end
        local now=0
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index(),
            clock=function() now=now+0.001; return now end})
        local steps,done,cat=0,false,nil
        repeat done,cat=env.loader.step(0.004); steps=steps+1 until done or steps>1000
        ok(done,'it ends') ok(steps>6,'over several steps: '..steps)
        eq(env.reads[PAKS..'\\'..A],1,'read once')
        same(cat,fake('1 1 '..A..'\n2 2 '..B..'\n',files).loader.scan(),"the scan's catalogue")
        -- Its index line kept: a next session reads no pack.
        env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()})
        local _,report=env.loader.scan()
        eq(report.indexed,2) eq(env.reads[PAKS..'\\'..A],nil,'no pack read')
    end,
    -- Round 19 review (a 679 KB pack with 2160 MaterialToggles: CnsImport.parse took 16 to 19 ms in the step that ended
    -- the decode, 21 ms at a 4 ms budget): the decode ends a step, the parse runs alone at the next one, the index
    -- line starts the one after.
    a_pack_with_many_toggles_parses_in_a_step_of_its_own=function()
        local Json=require('closet.json')
        local CnsImport=require('closet.cns_import')
        local words={'Jacket','Pants','Top','Cape','Gloves','Boots','Belt','Skirt','Hood','Vest','Strap','Glow'}
        local parts={}
        for i=1,40 do
            local toggles={}
            for j=1,12 do
                toggles[j]=('{"DisplayName":"%s %d","MaterialIndex":%d,"Value":true}'):format(words[j],i,j)
            end
            parts[i]=pack('t'..i,'Toggles '..i,',"FitMeshType":"Body","UserConfigs":{"MaterialToggles":['
                ..table.concat(toggles,',')..']}'):sub(2,-2)
        end
        local list,files='1 1 '..A..'\n',{[A]='['..table.concat(parts,',')..']'}
        local step,ends,parses,puts=0,{},{},{}
        local steps,parse=Json.steps,CnsImport.parse
        Json.steps=function(text)
            local decode=steps(text)
            return function(...)
                local done,v,why=decode(...)
                if done then ends[#ends+1]=step end
                return done,v,why
            end
        end
        CnsImport.parse=function(...) parses[#parses+1]=step; return parse(...) end
        local ix=Index.new({file='I',version='v1',read=function() return nil end,write=function() return true end,
            log=function() end})
        local put_steps=ix.put_steps
        ix.put_steps=function(...) puts[#puts+1]=step; return put_steps(...) end
        local now=0
        local env=fake(list,files,nil,{index=ix,clock=function() now=now+0.001; return now end})
        local good,done,cat=pcall(function()
            local d,c
            repeat step=step+1; d,c=env.loader.step(0.004) until d or step>1000
            return d,c
        end)
        Json.steps,CnsImport.parse=steps,parse
        ok(good,tostring(done)) ok(done,'it ends')
        ok(ends[1]>2,'the decode went on over steps: it ended at step '..tostring(ends[1]))
        same({#ends,#parses,#puts},{1,1,1},'one decode, one parse, one index line')
        eq(parses[1],ends[1]+1,'the parse starts the step after the decode ended')
        eq(puts[1],parses[1]+1,'the index line starts the step after the parse')
        eq(#cat.t1.PieceHints,12,'each toggle a hint') eq(cat.t1.PieceHints[1].Slot,'Outerwear','Jacket')
        eq(count(env.logs,'closet packs: 1 pack(s) parsed in a step of their own (round 19 review), the longest parse '
            ..'1.0 ms: '..A),1,'said at the end')
        local scan=fake(list,files)
        same(cat,scan.loader.scan(),"the scan's catalogue")
        eq(count(scan.logs,'in a step of their own'),0,'a scan parses in its one call: no line')
    end,
    -- A pack that cannot be opened (the DLL's copy missing or locked) is never kept: not in the index, not reused by
    -- the next read. Once it opens with the same stamp its outfits come in.
    an_unreadable_pack_is_never_kept=function()
        local disk={}
        local function index()
            return Index.new({file='I',version='v1',read=function(p) return disk[p] end,
                write=function(p,t) disk[p]=t; return true end,log=function() end})
        end
        local files={[A]=false,[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()})
        local cat=env.loader.scan()
        eq(cat.a,nil,'nothing from it') eq(env.loader.unread(),1,'one pack not read')
        ok(not (disk.I or ''):find(A,1,true),'not in the index')
        files[A]=pack('a','A')
        env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index()})
        local report
        cat,report=env.loader.scan()
        eq(cat.a and cat.a.DisplayName,'A','the next session reads it')
        same({report.read,report.indexed},{1,1},'A read, B from the index') eq(env.loader.unread(),0)
        -- In one Lua load: the next read opens it again.
        files[A]=false
        env=fake('1 1 '..A..'\n',files)
        env.loader.scan()
        files[A]=pack('a','A')
        eq(env.loader.scan().a.DisplayName,'A','the same Lua load reads it again')
    end,
    -- coop closet rescan: every pack read again, none taken from the last read or the index.
    a_fresh_scan_reads_every_pack=function()
        local disk={}
        local index=Index.new({file='I',version='v1',read=function(p) return disk[p] end,
            write=function(p,t) disk[p]=t; return true end,log=function() end})
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{index=index})
        env.loader.scan()
        files[A]=pack('a','Edited in place')
        local cat,report=env.loader.scan(true)
        same({report.read,report.reused,report.indexed},{2,0,0},'both read') eq(cat.a.DisplayName,'Edited in place')
        eq(env.reads[PAKS..'\\'..A],2,'read twice')
        _,report=env.loader.scan()
        eq(report.reused,2,'a plain scan reuses again')
    end,
    load_check_drops_a_gone_pack_and_reads_a_resized_one=function()
        local sizes={}
        local files={[A]=pack('a','A'),[B]=pack('b','B')}
        local env=fake('1 1 '..A..'\n2 2 '..B..'\n',files,nil,{size=function(p) return sizes[p:sub(#PAKS+2)] end})
        env.loader.scan()
        sizes[A],sizes[B]=1,2
        env.loader.begin(true)
        local done,cat,report=env.loader.step(math.huge)
        ok(done) same({report.reused,report.read,report.removed},{2,0,0},'nothing changed: no read')
        ok(env.logs[#env.logs]:find('^closet packs: load check: 2 packs'),'the load check said')
        sizes[A],sizes[B],files[A]=5,nil,pack('a','Bigger')
        env.loader.begin(true)
        done,cat,report=env.loader.step(math.huge)
        eq(cat.b,nil,'the gone pack left') eq(cat.a.DisplayName,'Bigger','the resized pack read again')
        same({report.changed,report.removed,report.read},{1,1,1})
    end,
}
run('packs_test',tests)
