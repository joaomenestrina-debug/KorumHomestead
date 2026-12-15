"""2.4, step I3: the map with notices and the drawer (docs/plano-interface-2.4.md)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402

V = "NS.UI.screens.village"


class Drawer(unittest.TestCase):
    SAVED = None
    setUp_ = th.Homestead.setUp
    ev = th.Homestead.ev
    press = th.Homestead.press

    def setUp(self):
        self.setUp_()
        self.lua.execute("""
            NS.db.newsSeen = 1000; NS.db.tutorial.done = true; NS.db.stats.harvested = 1; NS.db.stats.earned = 1
            local b = NS.db.buildings
            b.hall = 5; b.garden = 3; b.mine = 2; b.barn = 2; b.market = 1
            NS.db.nplots = NS.Village:Plots(); NS.db.coins = 5000
            NS.UI:Show('village')
        """)

    def test_the_garden_opens_in_the_drawer_and_its_plots_work_there(self):
        self.press(V + ".spots.garden")
        self.assertEqual(self.ev("NS.UI.view"), "village")
        self.assertTrue(self.ev(V + ".drawer:IsShown()"))
        self.assertFalse(self.ev(V + ".head:IsShown()"))                 # the map goes up, over the sentences
        self.press(V + ".drawer.plots[1]")                                 # an empty plot: the chosen seed goes in
        self.assertEqual(self.ev("(NS.Farm:Status(1))"), "growing")
        self.assertEqual(self.ev(V + ".drawer.act.label:GetText()"), "Plant all")
        self.press(V + ".drawer.act")
        self.assertEqual(self.ev("(NS.Farm:Status(4))"), "growing")
        self.lua.execute("NOW = NOW + 999999; NS.UI:Refresh()")
        self.assertEqual(self.ev(V + ".drawer.act.label:GetText()"), "Harvest all")
        self.press(V + ".drawer.act")
        self.assertEqual(self.ev("NS.Farm:ReadyCount()"), 0)

    def test_clicking_again_or_the_cross_closes_it(self):
        self.press(V + ".spots.barn")
        self.assertEqual(self.ev(V + ".drawer.spaces[1].name:GetText()"), "Herbs")
        self.press(V + ".spots.barn")
        self.assertFalse(self.ev(V + ".drawer:IsShown()"))
        self.press(V + ".spots.pond")                                     # a lot: the Hall, as before
        self.assertEqual(self.ev("NS.UI.view"), "hall")
        self.press("NS.UI.navItems.village")
        self.press(V + ".spots.mine")
        self.press(V + ".drawer.close")
        self.assertFalse(self.ev(V + ".drawer:IsShown()"))
        self.assertTrue(self.ev(V + ".head:IsShown()"))

    def test_the_other_buildings_open_their_screen(self):
        self.press(V + ".spots.market")
        self.assertEqual(self.ev("NS.UI.view"), "orders")

    def test_the_notice_over_a_building_lights_when_it_calls(self):
        self.lua.execute("NS.Farm:Plant(1, 2447); NOW = NOW + 999999; NS.UI:Refresh()")
        self.assertTrue(self.ev(V + ".spots.garden.tag:IsShown()"))
        self.assertEqual(self.ev(V + ".spots.garden.note:GetText()"), "1 ready")
        self.assertTrue(self.ev(V + ".spots.garden.calls"))


if __name__ == "__main__":
    unittest.main()
