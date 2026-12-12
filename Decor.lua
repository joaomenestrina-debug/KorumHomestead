--[[
    Korum Homestead - the decorations of the village (plan of 11/12, N3)

    Ten pieces for the map, bought once each with coins, in any order. They change only how the village looks. Each costs
    a number of hours of what the Garden earns at the highest Village level (B.DECOR), so it is something for the coins of
    a village that has every building, and the price never moves.

    A piece uses its drawing (Media/Village/deco_<id>, art A9) when `art` is true. A new piece without one needs an `icon`
    of the game, and hides the whole screen from the players (not from the development copy) until its drawing is in.

        Decor.LIST                  B.DECOR.list
        Decor:Ready()               may the player see them?
        Decor:Has(id) / Decor:Cost(id) / Decor:Count()
        Decor:CanBuy(id) / Decor:Buy(id)
]]

local addonName, KH = ...
local B = KH.Balance

local D = {}
KH.Decor = D
D.LIST = B.DECOR.list

local BY = {}
for _, d in ipairs(D.LIST) do BY[d.id] = d end
function D.Get(id) return BY[id] end

function D:Ready()
    --@debug@
    if KH.decorForce ~= false then return true end
    --@end-debug@
    for _, d in ipairs(D.LIST) do if not d.art then return false end end
    return true
end

local function Owned()
    KH.db.decor = KH.db.decor or {}
    return KH.db.decor
end

function D:Has(id) return Owned()[id] ~= nil end

function D:Count()
    local n = 0
    for _, d in ipairs(D.LIST) do if self:Has(d.id) then n = n + 1 end end
    return n, #D.LIST
end

function D:Cost(id)
    return B.Round(BY[id].hours * B.GardenIncome(B.HERBALISM.maxLevel, B.HERBALISM.maxPlots))
end

function D:CanBuy(id)
    if not BY[id] or self:Has(id) then return false, "nothing" end
    local cost = self:Cost(id)
    if KH.db.coins < cost then return false, "coins", cost - KH.db.coins end
    return true
end

function D:Buy(id)
    local ok, why, n = self:CanBuy(id)
    if not ok then return false, why, n end
    KH.db.coins = KH.db.coins - self:Cost(id)
    Owned()[id] = KH.Now()
    return true
end
