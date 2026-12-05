-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's two spots in SBO Xion: the cabinet opens SP's menu on PROTOCOL, the vending kiosk on REWARDS. EVE within a spot's radius (3D, cm) on SBO Xion's map with SP's SBO mode installed: the menu's hint shows
-- the spot's word (main/pass.lua) and menu_key or View held opens the menu (main/keys.lua, main/input.lua).
local Spots={}
-- SBO Xion's map. Copy of world.maps.sboxion's D.MAP (world/maps/sboxion/data.lua).
Spots.MAP='/game/sbo_world/xion_p'
-- at={x,y,z} in cm, read in game with coop xion status (the same actor read as core/where.lua's me()) on 3 December
-- 2026 in the underground district: vending in front of the vending kiosk's two machines (plate_stall_keeper_2 beside
-- it), the cabinet 3.8 m away between the pillars next to it. rows: the page's row ids the cursor lands on
-- (ui/page.lua).
Spots.LIST={
    {name='cabinet',map=Spots.MAP,at={-84,6875,-962},radius=150,rows='^tier%d'},
    {name='vending',map=Spots.MAP,at={-385,6648,-962},radius=150,rows='^buy '},
}
-- o: me (core/where.lua's), installed (economy.installed), open(pick, name) (pick is true for the spot's page rows;
-- the wiring reads name, 'cabinet' or 'vending', to choose SP's menu tab), list (tests only; default Spots.LIST).
function Spots.new(o)
    local self={}
    local function near()
        local m=o.me()
        if not m then return nil end
        local here=nil -- The spots on EVE's map; the catalogue is read only there.
        for _,s in ipairs(o.list or Spots.LIST) do
            if s.at and m.map==s.map then here=true end
        end
        if not (here and o.installed()) then return nil end
        for _,s in ipairs(o.list or Spots.LIST) do
            local a=s.at
            if a and m.map==s.map then
                local dx,dy,dz=m.at.X-a[1],m.at.Y-a[2],m.at.Z-a[3]
                if dx*dx+dy*dy+dz*dz<=s.radius*s.radius then return s end
            end
        end
    end
    -- The menu's hint at a spot ({say=function(words)}), else nil.
    function self.hint()
        local s=near()
        if s then return {say=function(w) return w.spmenu[s.name] end} end
    end
    -- menu_key or View held: true when EVE stands at a spot (SP's menu opens on its tab), else false.
    function self.press()
        local s=near()
        if not s then return false end
        o.open(function(row) return row.id~=nil and row.id:match(s.rows)~=nil end,s.name)
        return true
    end
    return self
end
return Spots
