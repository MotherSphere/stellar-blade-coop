-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's cache index (closet/cache/index.lua): literals that come back equal, the stamp and version checks, a
-- bad line read as missing, a save that keeps only the listed packs, and the temporary file renamed over the old one.
local run=dofile('tests/lua/closet/run.lua')
local Index=require('closet.cache.index')
local Json=require('closet.json')

local function store(text)
    local env={disk={I=text},logs={}}
    env.index=function(version)
        return Index.new({file='I',version=version or 'v1',read=function(p) return env.disk[p] end,
            write=function(p,t) env.disk[p]=t; env.writes=(env.writes or 0)+1; return true end,
            log=function(m) env.logs[#env.logs+1]=m end})
    end
    return env
end

local REC={items={{UniqueFitID='a',DisplayName='Line 1\nLine 2\r"q"\t\\',Parameters={Json.null,1.5,-3,true},
    UserConfigs={ScalarControls={{Name='x',Default=0.1}}}}},why=nil}

local tests={
    a_literal_comes_back_equal=function()
        local lit=assert(Index.encode(REC))
        ok(not lit:find('\n',1,true),'one line')
        local back=assert(Index.decode(lit))
        same(back,REC,'every field, Json.null and a float among them')
        eq(back.items[1].Parameters[1],Json.null,'Json.null is the decoder sentinel again')
        local _,why=Index.encode({f=function() end})
        ok(why:find('function'),'a function is refused')
        local t={} t.t=t
        ok(not Index.encode(t),'a cycle is refused')
        ok(not Index.decode('os.exit()'),'no globals: a call is no table')
    end,
    -- An edited or broken closet-index.txt line is data only: a call or a function in it is refused before it runs
    -- (('x'):rep(2^40) would take the game thread's memory, a loop would hang the title screen).
    a_line_with_code_is_refused_unrun=function()
        local v,why=Index.decode("{items={},why=('x'):rep(2^40)}")
        eq(v,nil,'refused') ok(tostring(why):find('not a literal',1,true),tostring(why))
        ok(not Index.decode('{f=function() while true do end end}'),'a function refused')
        ok(not Index.decode('{s="a(b"}..("x"):rep(9)'),'a call after a string refused')
        v,why=Index.decode([[{a='"',b=("x"):rep(3),c='"'}]])
        eq(v,nil,'a call between single-quoted strings refused')
        ok(tostring(why):find('not a literal',1,true),tostring(why))
        ok(not Index.decode('{a=[["]],b=("x"):rep(3),c=[["]]}'),'a call between long strings refused')
        ok(not Index.decode('{a=[=["]=],b=("x"):rep(3),c=[=["]=]}'),'a call between level long strings refused')
        ok(not Index.decode('{a=1 --"\n,b=("x"):rep(3) --"\n}'),'a call between comments refused')
        same(Index.decode('{ ["k"] = {1, -2, 1e+20, false}, [2] = "x" }'),{k={1,-2,1e+20,false},[2]='x'},
            'spaces, keys and numbers pass')
        same(Index.decode('{s="a(b\\"(",k={1,-2.5e+3,true,N}}'),{s='a(b"(',k={1,-2.5e+3,true,Json.null}},
            'brackets inside strings are text')
    end,
    -- Measured in game (a large pack's index line made in one pass): encode_steps writes to its budget a call and
    -- gives encode's literal; put_steps keeps the rec as put does once its literal is made.
    a_literal_is_made_in_steps=function()
        local items={}
        for i=1,200 do items[i]={UniqueFitID='a'..i,DisplayName='N'..i,Parameters={Json.null,i+0.5,-i,true}} end
        local v={items=items}
        local now=0
        local function clock() now=now+0.001; return now end
        local step=Index.encode_steps(v)
        local steps,done,lit=0,false,nil
        repeat done,lit=step(0.004,clock); steps=steps+1 until done or steps>1000
        ok(done,'it ends') ok(steps>3,'over several calls: '..steps)
        eq(lit,Index.encode(v),"encode's literal") same(Index.decode(lit),v)
        eq(select(2,step(0.004,clock)),lit,'done stays done')
        local t={} t.t=t
        local d,none,why=Index.encode_steps(t)(math.huge)
        eq(d,true) eq(none,nil) ok(why:find('deeper'),why)
        local env=store(nil)
        local a=env.index()
        local put=a.put_steps('P1','1:1',{items=items})
        steps=0
        repeat steps=steps+1 until put(0.004,clock) or steps>1000
        ok(steps>3,'kept over several calls: '..steps)
        ok(a.save({P1=true}),'written')
        local b=env.index()
        eq(b.open(),1)
        same(b.get('P1','1:1'),{items=items},'kept as put keeps it')
    end,
    put_save_open_get=function()
        local env=store(nil)
        local a=env.index()
        eq(a.open(),0,'no file: empty')
        a.put('~mods\\A\\a.dekcns.json','10:20',REC)
        a.put('~mods\\B\\b.dekcns.json','1:2',{items={},why='no outfit'})
        ok(a.save({['~mods\\A\\a.dekcns.json']=true}),'written')
        ok(not env.disk.I:find('b.dekcns',1,true),'a pack not listed is left out')
        ok(not a.save({['~mods\\A\\a.dekcns.json']=true}),'nothing new: no write')
        local b=env.index()
        eq(b.open(),1)
        same(b.known(),{['~mods\\A\\a.dekcns.json']='10:20'},'what the last session saw')
        same(b.get('~mods\\A\\a.dekcns.json','10:20'),REC,'the same stamp: its outfits')
        eq(b.get('~mods\\A\\a.dekcns.json','10:21'),nil,'another stamp: nothing')
        eq(b.get('~mods\\Z\\z.dekcns.json','1:1'),nil,'no line: nothing')
    end,
    another_version_or_a_bad_line_reads_as_missing=function()
        local env=store(nil)
        local a=env.index('v1')
        a.put('P1','1:1',REC) a.put('P2','2:2',REC)
        a.save({P1=true,P2=true})
        eq(env.index('v2').open(),0,'another version: empty')
        ok(env.logs[1]:find('another version'),'said')
        env.disk.I=env.disk.I:gsub('(P\tP2\t2:2\t)[^\n]+','%1{items=')
        local b=env.index('v1')
        eq(b.open(),2)
        same(b.get('P1','1:1'),REC,'the good line') eq(b.get('P2','2:2'),nil,'the bad line: read again')
        ok(env.logs[#env.logs]:find('P2: a bad line'),'said')
        -- A line that loads but holds a bad item (no UniqueFitID, or an item that is no table) is a bad line too.
        for _,lit in ipairs({'{items={{DisplayName="x"}}}','{items={1}}','{items={{UniqueFitID="a"}}}',
            '{items={},why=1}','{items={[2]={UniqueFitID="a",DisplayName="x"}}}'}) do
            env.disk.I=Index.HEADER..'\tv1\nP\tP3\t3:3\t'..lit..'\n'
            local c=env.index('v1')
            eq(c.open(),1) eq(c.get('P3','3:3'),nil,lit..': read again')
        end
        env.disk.I='garbage'
        eq(env.index('v1').open(),0,'no header: empty')
    end,
    -- Measured in game ('restore 40.0' on the title, the 1.3 MB file read and scanned in one pass):
    -- open_step reads CHUNK bytes a call (read's limit and offset); a line over two chunks reads whole. has answers
    -- with no decode.
    open_in_steps_reads_chunks=function()
        local env=store(nil)
        local a=env.index()
        a.put('~mods\\A\\a.dekcns.json','10:20',REC) a.put('P2','2:2',{items={},why='no outfit'})
        a.save({['~mods\\A\\a.dekcns.json']=true,P2=true})
        local chunk,reads=Index.CHUNK,{}
        Index.CHUNK=7
        local good,why=pcall(function()
            local b=Index.new({file='I',version='v1',log=function() end,write=function() return true end,
                read=function(p,limit,at)
                    reads[#reads+1]=at
                    return env.disk[p]:sub(at+1,at+limit)
                end})
            local steps=1
            while not b.open_step() do steps=steps+1 end
            eq(steps,#reads) ok(steps>3,'several steps: '..steps)
            eq(reads[2],7,'the next chunk from its offset')
            ok(b.open_step(),'open') eq(#reads,steps,'no read once open') eq(b.open(),2)
            ok(b.has('~mods\\A\\a.dekcns.json','10:20')) ok(not b.has('~mods\\A\\a.dekcns.json','10:21'))
            ok(not b.has('P9','1:1'))
            same(b.get('~mods\\A\\a.dekcns.json','10:20'),REC,'a line over chunks reads whole')
            same(b.get('P2','2:2'),{items={},why='no outfit'})
        end)
        Index.CHUNK=chunk
        ok(good,why)
    end,
    write_file_renames_a_temporary_file=function()
        local path=os.tmpname()
        ok(Index.write_file(path,'one'))
        ok(Index.write_file(path,'two'),'over an old file')
        local f=assert(io.open(path,'rb'))
        eq(f:read('a'),'two') f:close()
        eq(io.open(path..'.tmp','rb'),nil,'no temporary file left')
        os.remove(path)
    end,
}
run('index_test',tests)
