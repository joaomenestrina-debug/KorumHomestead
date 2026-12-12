"""A robot player: plays the homestead from a new save, in the runtime of the tests, with the clock sped up.
For comparing versions of the balance (docs/plano-balanceamento.md), not for predicting a real player.

    python ferramentas/robo.py <days> <ativo|casual> <seed> [name] [addon folder]

ativo = 2 sessions of 1 h a day; casual = 3 visits of 10 min. Writes robo_<name>_<profile>_<seed>.json in the temp
folder; ferramentas/robo_resumo.py compares them."""
import json, pathlib, sys, tempfile, types
REPO = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "tests"))
import test_homestead as th
DAYS, PROFILE, SEED = int(sys.argv[1]), sys.argv[2], int(sys.argv[3])
NAME = sys.argv[4] if len(sys.argv) > 4 else "agora"
HOME = pathlib.Path(sys.argv[5]) if len(sys.argv) > 5 else REPO
th.HOME = HOME
SESSIONS = {"ativo": [(9*3600, 3600), (20*3600, 3600)], "casual": [(8*3600, 600), (13*3600, 600), (21*3600, 600)]}[PROFILE]
bot = types.SimpleNamespace(SAVED=None); th.Homestead.setUp(bot); lua = bot.lua
lua.execute(f"math.randomseed({SEED}); for _=1,20 do math.random() end")
lua.execute(r"""
STARTED = NOW
STATS = {idle = 0, checks = 0, coins = {}, xp = {}, orders = {}, sold = {}}
local KH = NS
local B = KH.Balance
local V, F, O, Daily, W, I, Dg, E, Adv = KH.Village, KH.Farm, KH.Orders, KH.Daily, KH.Workshop, KH.Inn, KH.Dungeons, KH.Events, KH.Advice
local function band() local l = KH.db.level; return l < 20 and "01-19" or l < 30 and "20-29" or l < 45 and "30-44" or l < 60 and "45-59" or "60" end
local function add(t, k, n) local b = band(); t[b] = t[b] or {}; t[b][k] = (t[b][k] or 0) + n end
local addxp = F.AddXP
CURSRC = "craft"                       -- the only xp of the clock is the Workshop's
F.AddXP = function(self, n, ...) add(STATS.xp, CURSRC, n or 0); return addxp(self, n, ...) end
local function with(k, fn)
    local c0, old = KH.db.coins, CURSRC; CURSRC = k
    local r = {fn()}
    CURSRC = old; if KH.db.coins ~= c0 then add(STATS.coins, k, KH.db.coins - c0) end
    return unpack(r)
end
local function trophies() return (KH.db.dungeons or {}).trophies or {} end
function TURN(last)
    local db, acted = KH.db, false
    local function did(x) if x then acted = true end return x end
    STATS.checks = STATS.checks + 1
    local _, _, list = with("dungeon", function() return Dg:CollectAll() end)
    did(#list > 0)
    did(with("garden", function() return F:HarvestAll() end) > 0)
    for _, e in ipairs({unpack(E:Open())}) do
        if e.kind == "urgent" then did(with("visitor", function() return E:Deliver(e.id) end))
        elseif e.kind == "merchant" then did(with("visitor", function() return E:Sell(e.id) end))
        elseif e.kind == "caravan" then for k = 1, #e.trades do if E:CanTrade(e.id, k) then did(E:Trade(e.id, k)) end end
        elseif e.kind == "fish" or e.kind == "ore" then did(with("visitor", function() return E:Collect(e.id) end))
        elseif e.def then
            local party = Dg:Suggest(e.def.id)
            if #party > 0 and Dg:Chance(e.def.id, party) >= 60 and did(Dg:Send(e.def.id, party)) then E:Answer(e.def.id) end
        end
    end
    O:Ensure()
    for i = 1, KH.Data.ORDER_SLOTS do
        if O:CanDeliver(i) then
            local g = O.IsGoods(i)
            if did(with(g and "itemOrder" or "herbOrder", function() return O:Deliver(i) end)) then add(STATS.orders, g and "item" or "herb", 1) end
        end
    end
    if Daily:CanDeliver() then did(with("daily", function() return Daily:Deliver() end)) end
    for _, fid in ipairs(I:List()) do
        local q, ok = I:NextQuality(fid)
        if q and ok then did(I:Promote(fid, 1)) end
        if I:Get(fid).level >= B.FOLLOWER.maxLevel and not I:Get(fid).mastery then did(I:Master(fid, "veteran")) end
        for _, slot in ipairs({"weapon", "armor"}) do
            local g = I:BestGear(fid, slot)
            if g and I:State(fid) == "home" then did(I:Equip(fid, g)) end
        end
    end
    -- rooms: empty ones filled; then who is at the top level gives the room to who still has to learn (3 veterans stay)
    for _, fid in ipairs(I:List()) do if not I:InRoom(fid) and I:FreeRooms() > 0 then did((I:Move(fid, true))) end end
    for _, fid in ipairs(I:List()) do
        if not I:InRoom(fid) and I:Get(fid).level < B.FOLLOWER.maxLevel and I:State(fid) == "home" then
            local top = {}
            for _, r in ipairs(I:RoomList()) do if I:Get(r).level >= B.FOLLOWER.maxLevel then top[#top + 1] = r end end
            if #top > 3 then
                for _, r in ipairs(top) do if I:State(r) == "home" and did((I:Swap(r, fid))) then
                    for _, p in ipairs(B.JOBS.order) do if I:Worker(p) == fid then I:Rest(p) end end break end end
            end
        end
    end
    for _, place in ipairs(B.JOBS.order) do
        if V:Level(place) > 0 and not I:Worker(place) then
            for _, w in ipairs(I:Workers(place)) do if not w.room then did((I:Work(w.id, place))) break end end
        end
    end
    -- training and personal missions (12/12)
    if I.CanTrain then
        for _, p in ipairs(B.JOBS.order) do                     -- who works and could learn stops to train
            local w = I:Worker(p)
            if w and not I:Training() and not I:InRoom(w) and I:State(w) == "home" and I:Get(w).level < I:TrainCap() then I:Rest(p) end
        end
        for _, fid in ipairs(I:List()) do if (I:CanTrain(fid)) then if did((with("training", function() return I:Train(fid) end))) then STATS.trained = (STATS.trained or 0) + 1 end end end
        for _, fid in ipairs(I:RoomList()) do
            if I:Quest(fid) == "open" and Dg:Free(fid) then
                local party, total = Dg:Suggest("quest:" .. fid)
                if #party > 0 and total >= 60 and V:Good("fish") >= Dg:Cost("quest:" .. fid, party) then did((Dg:Send("quest:" .. fid, party))) end
            end
        end
    end
    for _, d in ipairs(Dg.LIST) do
        if d.raid and Dg:Open(d.id) and Dg:RaidLeft(d.id) <= 0 then
            local party, total = Dg:Suggest(d.id)
            if #party > 0 and total >= 75 and V:Good("fish") >= Dg:Cost(d.id, party) then
                if did(Dg:Send(d.id, party)) then STATS.raids = (STATS.raids or 0) + 1; STATS.raidSize = math.max(STATS.raidSize or 0, #party) end
            end
        end
    end
    -- dungeons: first one never done, then one whose trophy is missing, then the highest
    for _ = 1, 6 do
        local best, bestParty, bestScore
        for _, id in ipairs(Dg:OpenList()) do
            local party, total = Dg:Suggest(id)
            if #party > 0 and total >= 75 and V:Good("fish") >= Dg:Cost(id, party) then
                local done = ((db.dungeons.done or {})[id] or 0) > 0
                local score = Dg.Get(id).level + (done and 0 or 1000) + ((B.TROPHIES[id] and not trophies()[id]) and 100 or 0)
                if not bestScore or score > bestScore then best, bestParty, bestScore = id, party, score end
            end
        end
        if not best or not did(Dg:Send(best, bestParty)) then break end
    end
    if KH.Decor then                                            -- the decorations: the cheapest one, with every building done
        for _, d in ipairs(KH.Decor.LIST) do
            if not V:Affordable() and not db.work and db.level >= 60 and not KH.Decor:Has(d.id) then
                if did((with("decor", function() return KH.Decor:Buy(d.id) end))) then STATS.decor = KH.Decor:Count(); STATS.decorAt = NOW - STARTED end
                break
            end
        end
    end
    local rec = V:Recommend()
    if rec and (V:CanUpgrade(rec)) then did(V:Upgrade(rec))
    elseif not db.work then local any = V:Affordable() if any then did(V:Upgrade(any)) end end
    -- craft: what is asked first; its trade makes nothing else until the inputs are there (no fish or ore is spent on value)
    local missing = Adv:Missing()
    local blocked = {}
    for _, r in ipairs(W.RECIPES) do
        if r.trade ~= "gear" and missing[r.id] then
            local queued = 0
            for _, j in ipairs(W:Jobs(r.trade)) do if j.recipe == r.id then queued = queued + 1 end end
            for _ = queued + 1, missing[r.id] do
                if not did((W:Craft(r.id))) then blocked[r.trade] = true break end
            end
        end
    end
    -- equipment for who lacks it (the best the Workshop makes), and its bars
    local top = V:Level("workshop")
    if #I:List() > 0 and top > 0 then
        for _, r in ipairs(W.RECIPES) do if r.trade == "gear" and r.level == top and V:Good(r.id) == 0 then
            for _, fid in ipairs(I:RoomList()) do
                local now = (I:Get(fid).gear or {})[r.slot]
                if (not now or I.Gear(now).power < r.power) then did((W:Craft(r.id))) break end
            end
        end end
    end
    for _, trade in ipairs(W.TRADES) do if not blocked[trade] then
        for _ = 1, 12 do
            local best, value
            for _, r in ipairs(W.RECIPES) do if r.trade == trade and (W:CanCraft(r.id)) then
                local uses, fish = true, 0
                for _, inp in ipairs(r.inputs) do
                    if inp[1] == "fish" and V:Good("fish") - inp[2] < math.min(100, V:BarnCap() / 2) and #I:List() > 0 then uses = false end
                    if inp[1] == "ore" and V:Good("ore") - inp[2] < (V:Reserved().ore or 0) then uses = false end
                end
                if uses and (not value or W.Value(r.id) > value) then best, value = r.id, W.Value(r.id) end
            end end
            if not best or not did((W:Craft(best))) then break end
        end
    end end
    -- sell herbs and items beyond the reserve; fish and ore are never sold
    for _, tab in ipairs({"herbs", "alchemy", "cooking", "smithing"}) do
        local keepBars = tab == "smithing" and #I:List() > 0
        if not keepBars or V:Space("smithing") > V:BarnCap() * 0.5 then
            if (with(tab == "herbs" and "herbs" or "items", function() return (V:SellTab(tab)) end) or 0) > 0 then acted = true end
        end
    end
    -- plant: as many plots as each missing herb needs, then the best value
    missing = Adv:Missing()
    for i = 1, db.nplots do local p = db.plots[i] if p and missing[p.plant] then missing[p.plant] = missing[p.plant] - KH.Data.Yield(KH.Data.Plant(p.plant), db.level) end end
    for i = 1, db.nplots do if F:Status(i) == "empty" then
        local pick
        for _, p in ipairs(KH.Data.PLANTS) do if (missing[p[1]] or 0) > 0 and p[2] <= db.level and p[4] <= db.coins then pick = p[1] end end
        if pick then missing[pick] = missing[pick] - KH.Data.Yield(KH.Data.Plant(pick), db.level)
        else
            local bv
            for _, p in ipairs(KH.Data.PLANTS) do local pl = KH.Data.Plant(p[1])
                if pl.level <= db.level and pl.cost <= db.coins then
                    local gain = KH.Data.Yield(pl, db.level) * pl.sell - pl.cost
                    local time = last and math.max(pl.grow, 5 * 3600) or math.max(pl.grow, 60)
                    if not bv or gain / time > bv then pick, bv = pl.id, gain / time end
                end end
        end
        if pick then did(with("seed", function() return (F:Plant(i, pick)) end)) end
    end end
    if not acted then STATS.idle = STATS.idle + 1 end
end
function DUMP()
    local done = {} for _, a in ipairs(KH.Achievements.LIST) do if KH.Achievements:Done(a.id) then done[#done + 1] = a.id end end
    local b = {} for _, id in ipairs(V.BUILDINGS) do b[#b + 1] = id .. V:Level(id) end
    local f = {} for _, id in ipairs(I:List()) do f[#f + 1] = id end
    return KH.db.level, KH.db.coins, table.concat(done, ","), table.concat(b, ","), table.concat(f, ",")
end
""")
start = lua.eval("NOW"); DAY = 86400
L, Bd, Ach, Fo, coins, errors = {}, {}, {}, {}, {}, []
dump = lua.eval("DUMP")
for day in range(DAYS):
    for at, length in SESSIONS:
        t0 = start + day*DAY + at
        for t in range(int(t0), int(t0) + length, 60):
            lua.execute(f"NOW = {t}")
            try:
                lua.execute("NS.UI:Tick()"); lua.execute(f"TURN({'true' if t + 60 >= t0 + length else 'false'})")
            except Exception as ex:
                errors.append(f"{(t-start)/DAY:.2f}: {str(ex)[:300]}")
                if len(errors) > 5: print(errors); sys.exit(1)
            d = round((t-start)/DAY, 1); lv, c, a, b, f = dump()
            L.setdefault(lv, d)
            for x, s in ((Ach, a), (Bd, b), (Fo, f)):
                for k in s.split(","):
                    if k: x.setdefault(k, d)
    coins[day+1] = c
def tree(x): return {k: (tree(v) if hasattr(v, "items") else v) for k, v in x.items()}
S = tree(lua.eval("STATS"))
miss = {a: lua.eval(f"(function() local a = NS.Achievements.Get('{a}'); return NS.Achievements:Progress(a) .. '/' .. NS.Achievements.Goal(a) end)()") for a in lua.eval("(function() local o={} for _, a in ipairs(NS.Achievements.LIST) do o[#o+1]=a.id end return o end)()").values() if a not in Ach}
fol = lua.eval("(function() local o = {} for _, id in ipairs(NS.Inn:List()) do o[#o+1] = id .. ':' .. NS.Inn:Get(id).level end return table.concat(o, ' ') end)()")
out = dict(name=NAME, profile=PROFILE, seed=SEED, levels=L, buildings=Bd, ach=Ach, followers=Fo, coins=coins, stats=S, missing=miss, roster=fol, errors=errors, runs=lua.eval("NS.db.dungeons.runs or 0"))
OUT = pathlib.Path(tempfile.gettempdir()) / "korum_robo"
OUT.mkdir(exist_ok=True)
(OUT / f"robo_{NAME}_{PROFILE}_{SEED}.json").write_text(json.dumps(out), encoding="utf-8")
