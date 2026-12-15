"""Friendship, personal missions and training (Followers.lua; docs/masmorras.md §19)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402


class Base(unittest.TestCase):
    SAVED = None
    open = th.Homestead.open
    press = th.Homestead.press
    ev = th.Homestead.ev

    def setUp(self):
        th.Homestead.setUp(self)
        self.lua.execute("""for _, id in ipairs(NS.Village.BUILDINGS) do NS.db.buildings[id] = 7 end
            NS.db.level, NS.db.coins, NS.db.nplots = 60, 1e9, 8
            for id in pairs(NS.Balance.GOODS) do NS.db.goods[id] = 200 end
            for _, id in ipairs(NS.Inn:List()) do NS.Inn:Get(id).level = 12 end
            function LUCK(x) NS.Rand = function(n) return math.max(1, math.floor(x * n)) end end
            function BACK() for _, t in ipairs(NS.db.trips) do t.at = 0 end; NS.Dungeons:CollectAll(); NS.Dungeons.results = {} end
            function GO(id, party) assert(NS.Dungeons:Send(id, party)); BACK() end
            LUCK(0.0001)""")


class Friendship(Base):
    def test_runs_together_make_friends_at_5_15_and_30(self):
        for runs, level in ((0, 0), (4, 0), (5, 1), (14, 1), (15, 2), (29, 2), (30, 3), (99, 3)):
            self.lua.execute(f"NS.db.bonds = {{['mira|tobin'] = {runs}}}")
            self.assertEqual(self.ev("NS.Inn:Bond('tobin', 'mira')"), level, runs)

    def test_a_run_counts_for_every_pair_won_or_lost(self):
        self.lua.execute("GO('gnomeregan', {'mira', 'tobin'}); LUCK(1); GO('scarlet', {'mira', 'tobin', 'elda'})")
        self.assertEqual(self.ev("NS.Inn:Together('mira', 'tobin')"), 2)
        self.assertEqual(self.ev("NS.Inn:Together('elda', 'tobin')"), 1)

    def test_an_old_homestead_counts_what_the_journal_remembers(self):
        self.lua.execute("GO('gnomeregan', {'mira', 'tobin'}); NS.db.bonds = nil")
        self.assertEqual(self.ev("NS.Inn:Together('mira', 'tobin')"), 1)
        self.lua.execute("NS.db.bonds = nil; GO('gnomeregan', {'mira', 'tobin'})")
        self.assertEqual(self.ev("NS.Inn:Together('mira', 'tobin')"), 2)

    def test_each_follower_helps_with_one_friend(self):
        """Three best friends give +6, not +18; six in a raid give +18 at the most."""
        self.lua.execute("local l = {'mira', 'tobin', 'elda', 'garrick', 'sela', 'bram'}; NS.db.bonds = {}; "
                         "for i = 1, 6 do for j = i + 1, 6 do NS.db.bonds[l[i] .. '|' .. l[j]] = 30 end end")
        bond = ("(function(id, party) local s = 0; for _, p in ipairs(select(2, NS.Dungeons:Chance(id, party))) do "
                "if p[1] == 'bond' then s = s + p[2] end end; return s end)")
        self.assertEqual(self.ev(bond + "('scarlet', {'mira', 'tobin', 'elda'})"), 6)
        self.assertEqual(self.ev(bond + "('onyxia', {'mira', 'tobin', 'elda', 'garrick', 'sela', 'bram'})"), 18)

    def test_a_combo_of_friends_is_worth_more(self):
        self.lua.execute("NS.Inn:Get('sela').ability = 'fireball'; NS.db.bonds = {}")
        points = "NS.Dungeons:Combos({'mira', 'sela'})[1].points"
        self.assertEqual(self.ev(points), 15)
        self.lua.execute("NS.db.bonds['mira|sela'] = 30")
        self.assertEqual(self.ev(points), 38)
        self.assertEqual(self.ev("NS.Balance.COMBOS[2].points"), 15, "the rule itself does not change")

    def test_the_journal_tells_a_new_friendship(self):
        self.lua.execute("NS.db.bonds = {['mira|tobin'] = 4}; GO('gnomeregan', {'mira', 'tobin'})")
        self.assertIn("reached level 1", self.ev("NS.Journal:Lines(NS.Journal:Latest())[2]"))
        self.assertEqual(self.ev("NS.Achievements:Progress(NS.Achievements.Get('friends1'))"), 1)


class PersonalMission(Base):
    def test_everyone_has_a_mission_with_a_story_in_both_languages(self):
        for fid in self.ev("(function() local t = {}; for _, d in ipairs(NS.Balance.FOLLOWERS) do t[#t + 1] = d.id end; "
                           "return table.concat(t, ',') end)()").split(","):
            self.assertTrue(self.ev(f"NS.Balance.PLACES[NS.Balance.QUESTS['{fid}'].place] ~= nil"), fid)
            self.assertTrue(self.ev(f"NS.Balance.TRAITS[NS.Balance.QUESTS['{fid}'].trait[1]] ~= nil"), fid)
            for lang in ("enUS", "ptBR"):
                self.assertLess(len(self.ev(f"NS.L.{lang}['qs_{fid}']")), 190, fid)

    def test_it_opens_at_level_10_and_asks_for_the_follower(self):
        self.lua.execute("NS.Inn:Get('mira').level = 9")
        self.assertEqual(self.ev("NS.Inn:Quest('mira')"), "locked")
        self.assertFalse(self.ev("(NS.Dungeons:Send('quest:mira', {'mira'}))"))
        self.lua.execute("NS.Inn:Get('mira').level = 10")
        self.assertEqual(self.ev("NS.Inn:Quest('mira')"), "open")
        self.assertEqual(self.ev("select(2, NS.Dungeons:Send('quest:mira', {'tobin'}))"), "quester")
        self.assertTrue(self.ev("(function() for _, f in ipairs(NS.Dungeons:Suggest('quest:mira')) do if f == 'mira' then return true end end end)()"))

    def test_a_follower_at_work_leaves_it_to_go_and_the_sheet_says_where_it_works(self):
        self.lua.execute("NS.Inn:Move('mira', true); assert(NS.Inn:Work('mira', 'market'))")
        self.open("inn")
        self.lua.execute("NS.UI.innTab = 'followers'; NS.UI.innFollower = 'mira'; NS.UI:Refresh()")
        self.assertIn("Working: Market", self.ev("NS.UI.screens.inn.sheet.state:GetText()"))
        self.press("NS.UI.screens.inn.sheet.questGo")
        self.assertIsNone(self.ev("NS.Inn:Working('mira')"))
        self.assertEqual(self.ev("NS.UI.innDungeon"), "quest:mira")
        self.assertTrue(self.ev("(NS.Dungeons:Send('quest:mira', {'mira'}))"))

    def test_a_follower_who_cannot_go_is_told_why(self):
        self.lua.execute("for _, id in ipairs(NS.Inn:RoomList()) do if id == 'mira' then NS.Inn:Move('mira', false) end end")
        self.assertEqual(self.ev("select(2, NS.Dungeons:ReadyForQuest('mira'))"), "lodged")
        self.lua.execute("NS.Inn:Move('mira', true); NS.Inn:Get('mira').hurt = NS.Now() + 600")
        self.assertEqual(self.ev("select(2, NS.Dungeons:ReadyForQuest('mira'))"), "hurt")
        for lang in ("enUS", "ptBR"):
            for why in ("lodged", "away", "hurt", "training"):
                self.assertTrue(self.ev(f"NS.L.{lang}.questNot_{why} ~= nil"), (lang, why))

    def test_the_success_tells_the_story_and_gives_the_trait_once(self):
        self.lua.execute("assert(NS.Dungeons:Send('quest:mira', {'mira', 'bram'}))")
        self.assertEqual(self.ev("NS.Inn:Quest('mira')"), "away")
        self.assertFalse(self.ev("(NS.Dungeons:Send('quest:mira', {'mira'}))"))
        before = self.ev("#NS.Inn:Traits('mira')")
        runs = self.ev("NS.db.dungeons.runs or 0")
        self.lua.execute("BACK()")
        self.assertEqual(self.ev("NS.Inn:Quest('mira')"), "done")
        self.assertEqual(self.ev("#NS.Inn:Traits('mira')"), before + 1)
        self.assertEqual(self.ev("NS.db.dungeons.runs or 0"), runs, "it is not a dungeon")
        self.assertEqual(self.ev("NS.Journal:Lines(NS.Journal:Latest())[2]"), "It is settled: the story is on the sheet of Mira.")
        self.assertFalse(self.ev("(NS.Dungeons:Send('quest:mira', {'mira'}))"))

    def test_a_failure_can_be_tried_again(self):
        self.lua.execute("LUCK(1); NS.Balance.DUNGEON.missing = 60; assert(NS.Dungeons:Send('quest:garrick', {'garrick'})); BACK()")
        self.assertEqual(self.ev("NS.Inn:Quest('garrick')"), "open")


class Training(Base):
    def setUp(self):
        super().setUp()
        self.lua.execute("NS.Inn:Welcome('hoderik', 2); NS.Inn:Welcome('aldric', 3)")

    def test_one_of_the_lodging_trains_for_coins(self):
        self.assertFalse(self.ev("(NS.Inn:Train('mira'))"), "mira is in a room")
        cost = self.ev("NS.Inn:TrainCost()")
        self.lua.execute("local who = not NS.Inn:InRoom('aldric') and 'aldric'; assert(who); assert(NS.Inn:Train(who))")
        self.assertEqual(self.ev("NS.db.coins"), 1e9 - cost)
        self.assertEqual(self.ev("(NS.Inn:State('aldric'))"), "training")
        self.assertFalse(self.ev("(NS.Inn:Work('aldric', 'mine'))"))
        self.assertIsNone(self.ev("NS.Inn:FinishTraining()"))
        self.lua.execute("NOW = NOW + 4 * 3600")
        self.assertEqual(self.ev("(NS.Inn:FinishTraining())"), "aldric")
        self.assertEqual(self.ev("(NS.Inn:State('aldric'))"), "home")
        self.assertGreater(self.ev("NS.Inn:Get('aldric').level * 1000 + NS.Inn:Get('aldric').xp"), 3000)

    def test_it_never_passes_five_levels_under_the_best(self):
        self.lua.execute("local f = NS.Inn:Get('aldric'); f.level = 6; f.xp = 239; assert(NS.Inn:Train('aldric')); "
                         "NOW = NOW + 4 * 3600; NS.Inn:FinishTraining()")
        self.assertEqual(self.ev("NS.Inn:Get('aldric').level"), 7)
        self.assertEqual(self.ev("select(2, NS.Inn:Train('aldric'))"), "trainCap")

    def test_the_clock_of_the_window_ends_it(self):
        self.lua.execute("assert(NS.Inn:Train('aldric')); NOW = NOW + 5 * 3600; NS.UI:Tick()")
        self.assertIsNone(self.ev("NS.db.training"))


class Book(Base):
    def test_it_shows_what_is_left_and_opens_the_group(self):
        self.lua.execute("NS.db.dungeons.done = {ragefire = 1}; NS.db.dungeons.trophies = {ragefire = 2}; NS.UI.innTab = 'book'")
        self.assertEqual(self.ev("(select(3, NS.Dungeons:Progress('ragefire')))"), 2)
        self.assertEqual(self.ev("select(4, NS.Dungeons:Progress('thanes'))"), 1, "a dungeon with no trophy only asks for the run")
        self.open("inn")
        self.press("NS.UI.screens.inn.book.trophies[9]")
        self.assertEqual(self.ev("NS.UI.innDungeon"), "gnomeregan")
        self.assertGreater(self.ev("#NS.UI.innParty"), 0)

    def test_a_combo_opens_a_group_that_forms_it(self):
        self.lua.execute("local id, party = NS.Dungeons:ComboRun('wall'); D, OK = id, false; "
                         "for _, c in ipairs(NS.Dungeons:Combos(party)) do if c.id == 'wall' then OK = true end end")
        self.assertIsNotNone(self.ev("D"))
        self.assertTrue(self.ev("OK"))
        self.assertIsNone(self.ev("(NS.Dungeons:ComboRun('storm'))"), "nobody has Blizzard yet")


if __name__ == "__main__":
    unittest.main()
