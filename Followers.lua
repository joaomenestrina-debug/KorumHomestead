--[[
    Korum Homestead - the life of the followers: friendship, personal missions and training (docs/masmorras.md §19)

    Friendship: two followers that go out together become friends. The bond has three levels (B.BONDS.runs: 5, 15 and 30
    runs together, won or lost). In a group, each follower helps with one friend (the pairs with the strongest bonds, nobody
    in two pairs): +2% of chance for each level. A combo of two friends is worth half as much again for each level.

    Personal mission: from level 10, each follower has something to settle in the place it comes from (B.QUESTS). A group
    with it goes there; a success tells its story and gives it a trait of its own. A failure can be tried again.

    Training: one follower of the Lodging at a time, for coins, up to a few levels under the best of the village.

        Inn:Together(a, b)          runs together
        Inn:Bond(a, b)              level of the friendship, 0 to 3
        Inn:Friends(id)             {{id, level, runs, next}, ...} the closest first
        Inn:FriendPairs(party)      {{a, b, level}, ...} the pairs that count in a group
        Inn:AddBonds(party)         one more run together for each pair; returns the pairs that went up {{a, b, level}}
        Inn:Quest(id)               "locked" (level), "open", "away" or "done"; Inn.QuestDef(id) = its run (Dungeons.Get)
        Inn:CanTrain(id) / Inn:Train(id) / Inn:Training() / Inn:FinishTraining()
        Inn:TrainCost() / Inn:TrainXP(id) / Inn:TrainCap()
]]

local addonName, KH = ...
local B, V = KH.Balance, KH.Village
local I, Dg = KH.Inn, KH.Dungeons

-- ----------------------------------------------------------------------------
-- Friendship
-- ----------------------------------------------------------------------------
local function Key(a, b)
    if I.Def(a).index > I.Def(b).index then a, b = b, a end
    return a .. "|" .. b
end

local function Count(bonds, party)
    for i = 1, #party do
        for j = i + 1, #party do
            if I.Def(party[i]) and I.Def(party[j]) and party[i] ~= party[j] then
                local k = Key(party[i], party[j])
                bonds[k] = (bonds[k] or 0) + 1
            end
        end
    end
end

-- an old homestead starts with the runs its Journal still remembers
local function Bonds()
    local db = KH.db
    if not db.bonds then
        db.bonds = {}
        for _, e in ipairs(db.journal or {}) do Count(db.bonds, e.party or {}) end
    end
    return db.bonds
end

function I:Together(a, b)
    if a == b or not (I.Def(a) and I.Def(b)) then return 0 end
    return Bonds()[Key(a, b)] or 0
end

local function LevelOf(runs)
    local level = 0
    for k, need in ipairs(B.BONDS.runs) do if runs >= need then level = k end end
    return level
end

function I:Bond(a, b) return LevelOf(self:Together(a, b)) end

function I:Friends(id)
    local out = {}
    for _, other in ipairs(self:List()) do
        local runs = self:Together(id, other)
        if runs > 0 then
            local level = LevelOf(runs)
            out[#out + 1] = {id = other, runs = runs, level = level, next = B.BONDS.runs[level + 1]}
        end
    end
    table.sort(out, function(a, b)
        if a.runs ~= b.runs then return a.runs > b.runs end
        return I.Def(a.id).index < I.Def(b.id).index
    end)
    return out
end

function I:FriendPairs(party)
    local all = {}
    for i = 1, #party do
        for j = i + 1, #party do
            local level = self:Bond(party[i], party[j])
            if level > 0 then all[#all + 1] = {party[i], party[j], level, n = #all} end
        end
    end
    table.sort(all, function(a, b)
        if a[3] ~= b[3] then return a[3] > b[3] end
        return a.n < b.n
    end)
    local out, taken = {}, {}
    for _, p in ipairs(all) do
        if not taken[p[1]] and not taken[p[2]] then
            taken[p[1]], taken[p[2]] = true, true
            out[#out + 1] = p
        end
    end
    return out
end

function I:AddBonds(party)
    local before = {}
    local up = {}
    for i = 1, #party do
        for j = i + 1, #party do before[Key(party[i], party[j])] = self:Bond(party[i], party[j]) end
    end
    Count(Bonds(), party)
    for i = 1, #party do
        for j = i + 1, #party do
            local level = self:Bond(party[i], party[j])
            if level > before[Key(party[i], party[j])] then up[#up + 1] = {party[i], party[j], level} end
        end
    end
    return up
end

-- how many pairs of the village reached a level of friendship (the achievements)
function I:BondCount(level)
    local n = 0
    for _, runs in pairs(Bonds()) do if LevelOf(runs) >= level then n = n + 1 end end
    return n
end

-- ----------------------------------------------------------------------------
-- The personal mission
-- ----------------------------------------------------------------------------
function I:Quest(id)
    local f = self:Get(id)
    if f.quest then return "done" end
    for _, trip in ipairs(KH.db.trips or {}) do if trip.quest == id then return "away" end end
    if f.level < B.QUEST.level then return "locked" end
    return "open"
end

-- the run of the mission, with the fields of a dungeon: the first threats of its place, at level 10
function I.QuestDef(id)
    local q = B.QUESTS[id]
    if not (q and I:Has(id)) then return nil end
    local place = B.PLACES[q.place]
    local threats = {}
    for k = 1, B.QUEST.threats do threats[k] = place.threats[k] end
    return {id = "quest:" .. id, quest = id, place = q.place, level = B.QUEST.level, size = B.QUEST.size,
        hours = B.QUEST.hours, threats = threats, env = place.env}
end

function I:QuestCount()
    local n = 0
    for _, id in ipairs(self:List()) do if self:Get(id).quest then n = n + 1 end end
    return n
end

-- ----------------------------------------------------------------------------
-- Training
-- ----------------------------------------------------------------------------
-- who is training now and how long is left: {id, at, time, xp}, seconds
function I:Training()
    local t = KH.db.training
    if not t then return nil end
    return t, math.max(0, t.at + t.time - KH.Now())
end

function I:TrainCap()
    local best = 1
    for _, id in ipairs(self:List()) do best = math.max(best, self:Get(id).level) end
    return math.max(1, best - B.TRAINING.below)
end

function I:TrainCost()
    return B.Round(B.GardenIncome(KH.db.level, V:Plots()) * B.TRAINING.cost)
end

-- what one training gives: as much as some runs to a dungeon of its own level
function I:TrainXP(id)
    local R = B.DUNGEON
    return math.floor((R.fxpBase + R.fxpPerLevel * self:Get(id).level) * B.TRAINING.runs + 0.5)
end

function I:CanTrain(id)
    if not self:Has(id) then return false, "nothing" end
    if KH.db.training then return false, "training" end
    if self:InRoom(id) then return false, "trainRoom" end
    if self:State(id) ~= "home" or self:Working(id) then return false, "busyFol" end
    if self:Get(id).level >= self:TrainCap() then return false, "trainCap" end
    if KH.db.coins < self:TrainCost() then return false, "coins" end
    return true
end

function I:Train(id)
    local ok, why = self:CanTrain(id)
    if not ok then return false, why end
    KH.db.coins = KH.db.coins - self:TrainCost()
    KH.db.training = {id = id, at = KH.Now(), time = B.TRAINING.hours * 3600, xp = self:TrainXP(id), cap = self:TrainCap()}
    return true
end

-- the training that ended gives its xp, never past its cap: returns the follower, the level it had and the one it has
function I:FinishTraining()
    local t, left = self:Training()
    if not t or left > 0 then return nil end
    KH.db.training = nil
    local f = self:Get(t.id)
    local before = f.level
    self:AddXP(t.id, t.xp)
    if f.level > t.cap and before <= t.cap then f.level, f.xp = t.cap, 0 end
    return t.id, before, f.level
end
