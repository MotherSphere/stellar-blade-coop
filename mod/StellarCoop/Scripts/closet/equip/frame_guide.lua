-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: Make preview's guide (closet/equip/page.lua's framing mode). A square of
-- thin lines (its four edges and a 3 by 3 grid) in a CanvasPanel of ours added to the master's root canvas
-- (WidgetTree's RootWidget, as ui/kit/online_page.lua's build), HitTestInvisible: the mouse passes it to the camera.
-- The square is what closet/thumbs.lua's make captures (BOX, in the root canvas's 3840 by 2160 units). A freed canvas
-- is never read (U.valid then the full name).
--
-- o: {log}
-- FrameGuide.new(o) -> {show(master, box=BOX) -> bool, hide(), shown() -> bool, box() -> the box shown|nil}.
-- FrameGuide.lines(box) -> the lines as {x, y, w, h, edge}. FrameGuide.place(x, y, half) -> a box centred there.
local U=require('core.unreal')
local FrameGuide={}

-- Over EVE's part of the Equipment page's studio (x 2112 to 3840 of 3840, the whole height [R closet/thumbs.lua
-- SNAP_W]): centred there, 1400 high. Only when her place does not project (closet/equip/page.lua's frame_start):
-- game check of 694dd072 (B19), it showed empty background there.
FrameGuide.BOX={x=2276,y=380,s=1400}
FrameGuide.SCREEN={w=3840,h=2160} -- The root canvas's units [R closet/thumbs.lua SCREEN].
FrameGuide.MIN=300 -- Units: the least side, so a far-away spot still gives a square to aim.
FrameGuide.EDGE,FrameGuide.LINE=6,2 -- Units: an edge's and a grid line's thickness.
FrameGuide.EDGE_COLOUR={R=1,G=1,B=1,A=0.9}
FrameGuide.LINE_COLOUR={R=1,G=1,B=1,A=0.35}
local CANVAS='/Script/UMG.CanvasPanel'
local BORDER='/Script/UMG.Border'
local HIT_TEST_INVISIBLE=3 -- ESlateVisibility [R ui/kit/online_page.lua].

-- The guide's lines: its four edges, then the grid's two vertical and two horizontal lines.
function FrameGuide.lines(box)
    box=box or FrameGuide.BOX
    local x,y,s,e,l=box.x,box.y,box.s,FrameGuide.EDGE,FrameGuide.LINE
    local t=s/3
    return {{x,y,s,e,true},{x,y+s-e,s,e,true},{x,y,e,s,true},{x+s-e,y,e,s,true},
        {x+t,y,l,s},{x+2*t,y,l,s},{x,y+t,s,l},{x,y+2*t,s,l}}
end

-- B19: the square centred at x, y (SCREEN units) with half side half, its side within MIN and the screen's height,
-- then moved inside the screen; whole units.
function FrameGuide.place(x,y,half,screen)
    screen=screen or FrameGuide.SCREEN
    local s=math.floor(math.max(FrameGuide.MIN,math.min(screen.h,2*half))+0.5)
    local function fit(v,hi) return math.floor(math.max(0,math.min(hi-s,v-s/2))+0.5) end
    return {x=fit(x,screen.w),y=fit(y,screen.h),s=s}
end

local function full(x) return U.text(x:GetFullName()) end

function FrameGuide.new(o)
    local log=o and o.log or function() end
    local cur=nil -- {w, full, box}: our canvas and the box it draws.
    local self={}
    -- The guide in master's root canvas; false (one line) when the master has none or a widget is refused.
    function self.show(m,box)
        self.hide()
        box=box or FrameGuide.BOX
        local ok,why=pcall(function()
            local tree=assert(U.valid(m and m.WidgetTree),'no WidgetTree')
            local root=assert(U.valid(tree.RootWidget),'no root widget')
            local c=assert(U.valid(StaticConstructObject(U.find(CANVAS),tree)),'no CanvasPanel made')
            c:SetVisibility(HIT_TEST_INVISIBLE)
            local slot=assert(U.valid(root:AddChildToCanvas(c)),'the root took no canvas')
            slot:SetAnchors({Minimum={X=0,Y=0},Maximum={X=1,Y=1}})
            slot:SetOffsets({Left=0,Top=0,Right=0,Bottom=0})
            cur={w=c,full=full(c),box=box}
            for _,l in ipairs(FrameGuide.lines(box)) do
                local b=assert(U.valid(StaticConstructObject(U.find(BORDER),tree)),'no Border made')
                b:SetVisibility(HIT_TEST_INVISIBLE)
                b:SetBrushColor(l[5] and FrameGuide.EDGE_COLOUR or FrameGuide.LINE_COLOUR)
                local s=assert(U.valid(c:AddChildToCanvas(b)),'the guide took no line')
                s:SetPosition({X=l[1],Y=l[2]})
                s:SetSize({X=l[3],Y=l[4]})
            end
        end)
        if not ok then
            log('frame guide: not shown: '..tostring(why))
            self.hide()
            return false
        end
        return true
    end
    function self.hide()
        local c=cur
        cur=nil
        if c and U.valid(c.w) and full(c.w)==c.full then pcall(function() c.w:RemoveFromParent() end) end
    end
    function self.shown() return cur~=nil end
    function self.box() return cur and cur.box end
    return self
end

return FrameGuide
