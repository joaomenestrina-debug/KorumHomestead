"""2.4, step I5: the compact window, five tabs at the bottom (docs/plano-interface-2.4.md, model 3)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402

C = "NS.UI.compact"


class Compact(unittest.TestCase):
    SAVED = None
    setUp_ = th.Homestead.setUp
    ev = th.Homestead.ev
    press = th.Homestead.press

    def setUp(self):
        self.setUp_()
        self.lua.execute("""
            NS.db.newsSeen = 1000; NS.db.tutorial.done = true; NS.db.coins = 100000
            NS.db.buildings.hall = 5; NS.db.buildings.inn = 3; NS.db.buildings.market = 1; NS.db.goods.fish = 50
            NS.db.compact = true
        """)

    def test_the_icon_opens_the_compact_window_and_not_the_big_one(self):
        self.lua.execute("NS.UI:Toggle()")
        self.assertTrue(self.ev(C + ".frame:IsShown()"))
        self.assertFalse(self.ev("NS.UI.frame:IsShown()"))
        self.lua.execute("NS.UI:Toggle()")
        self.assertFalse(self.ev(C + ".frame:IsShown()"))

    def test_the_garden_tab_harvests_and_plants_line_by_line(self):
        self.lua.execute("NS.Farm:Plant(1, 2447); NOW = NOW + 99999; NS.UI:ShowCompact('garden')")
        self.assertEqual(self.ev(C + ".title:GetText()"), "Garden")
        self.assertEqual(self.ev(C + ".rows[2].button.label:GetText()"), "Harvest")
        self.press(C + ".rows[2].button")
        self.assertEqual(self.ev("(NS.Farm:Status(1))"), "empty")
        self.press(C + ".rows[2].button")                                 # the plot is empty now: plant
        self.assertEqual(self.ev("(NS.Farm:Status(1))"), "growing")

    def test_the_tabs_count_what_waits(self):
        self.lua.execute("NS.Farm:Plant(1, 2447); NS.Farm:Plant(2, 2447); NOW = NOW + 99999; NS.UI:ShowCompact('today')")
        self.assertTrue(self.ev(C + ".tabs.garden.badge:IsShown()"))
        self.assertEqual(self.ev(C + ".tabs.garden.badge.text:GetText()"), "2")
        self.press(C + ".tabs.inn")
        self.assertEqual(self.ev("NS.UI.compactTab"), "inn")
        self.assertTrue(self.ev(C + ".rows[2]:IsShown()"))

    def test_the_alert_of_the_icon_opens_its_tab(self):
        self.lua.execute("NS.UI:OpenPlace('orders')")
        self.assertTrue(self.ev(C + ".frame:IsShown()"))
        self.assertEqual(self.ev("NS.UI.compactTab"), "orders")
        self.lua.execute("NS.UI:OpenPlace('hall')")                       # no tab of its own: the full window
        self.assertTrue(self.ev("NS.UI.frame:IsShown()"))
        self.assertFalse(self.ev(C + ".frame:IsShown()"))

    def test_more_opens_the_big_window_on_a_screen(self):
        self.lua.execute("NS.UI:ShowCompact('more')")
        self.press(C + ".tiles[3]")                                       # the Hall
        self.assertFalse(self.ev(C + ".frame:IsShown()"))
        self.assertTrue(self.ev("NS.UI.frame:IsShown()"))
        self.assertEqual(self.ev("NS.UI.view"), "hall")

    def test_the_settings_turn_it_on(self):
        self.lua.execute("NS.db.compact = nil; NS.UI:Show('settings')")
        self.press("NS.UI.screens.settings.compact")
        self.assertTrue(self.ev("NS.db.compact"))
        self.assertTrue(self.ev(C + ".frame:IsShown()"))
        self.assertFalse(self.ev("NS.UI.frame:IsShown()"))


if __name__ == "__main__":
    unittest.main()
