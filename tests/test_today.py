"""2.4, step I2: the "Today" screen and the "Now" bar (docs/plano-interface-2.4.md)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402


class Today(unittest.TestCase):
    SAVED = None
    setUp_ = th.Homestead.setUp
    ev = th.Homestead.ev
    press = th.Homestead.press

    def setUp(self):
        self.setUp_()
        self.lua.execute("""
            NS.db.newsSeen = 1000; NS.db.tutorial.done = true
            local b = NS.db.buildings
            b.hall = 5; b.mine = 2; b.inn = 1; b.market = 1; b.workshop = 1
            NS.db.coins = 5000; NS.db.goods.fish = 10
        """)

    def show(self):
        self.lua.execute("NS.UI:Show()")

    def test_the_window_opens_on_today_with_its_line_in_the_menu(self):
        self.show()
        self.assertEqual(self.ev("NS.UI.view"), "today")
        self.assertTrue(self.ev("NS.UI.navItems.today.active"))

    def test_collect_all_harvests_and_brings_the_groups_in(self):
        self.lua.execute("""
            NS.Farm:Plant(1, 2447)
            NS.Rand = function() return 1 end; assert(NS.Dungeons:Send('ragefire', {'mira'})); NS.Rand = nil
            NOW = NOW + 8 * 3600
        """)
        self.show()
        self.assertEqual(self.ev("NS.UI.navItems.today.badge.text:GetText()"), "2")
        self.assertEqual(self.ev("NS.UI.screens.today.places.garden.button.label:GetText()"), "Harvest all")
        self.press("NS.UI.screens.today.collect")
        self.assertEqual(self.ev("NS.Farm:ReadyCount()"), 0)
        self.assertEqual(self.ev("NS.Inn:BackCount()"), 0)

    def test_an_order_that_can_be_delivered_is_delivered_from_today(self):
        self.lua.execute("local o = NS.db.orders[1]; if o.good then NS.db.goods[o.good] = o.qty else NS.db.crops[o.plant] = o.qty end")
        self.show()
        row = "NS.UI.screens.today.orders.rows[1]"
        self.assertEqual(self.ev(row + ".button.label:GetText()"), "Deliver")
        coins = self.ev("NS.db.coins")
        self.press(row + ".button")
        self.assertGreater(self.ev("NS.db.coins"), coins)

    def test_a_building_not_built_sends_to_the_hall(self):
        self.lua.execute("NS.db.buildings.pond = 0")
        self.show()
        self.assertEqual(self.ev("NS.UI.screens.today.places.pond.status:GetText()"), "Not built yet")
        self.press("NS.UI.screens.today.places.pond.button")
        self.assertEqual(self.ev("NS.UI.view"), "hall")

    def test_the_now_bar_shows_what_runs_and_opens_it(self):
        self.lua.execute("""
            NS.Farm:Plant(1, 2447)
            NS.Rand = function() return 1 end; assert(NS.Dungeons:Send('ragefire', {'mira'})); NS.Rand = nil
        """)
        self.show()
        chips = "NS.UI.now.chips"
        self.assertEqual(self.ev(chips + "[1].go"), "garden")
        self.assertEqual(self.ev(chips + "[2].go"), "inn")
        self.press(chips + "[1]")
        self.assertEqual(self.ev("NS.UI.view"), "garden")
        self.assertTrue(self.ev(chips + "[1]:IsShown()"))           # the bar stays on every screen

    def test_nothing_running_says_so(self):
        self.lua.execute("NS.db.buildings.garden = 0")
        self.show()
        self.assertEqual(self.ev("NS.UI.now.idle:GetText()"), "Nothing running. Plant in the Garden or send a group.")


if __name__ == "__main__":
    unittest.main()
