"""The decorations of the map (Decor.lua)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402


class Decorations(unittest.TestCase):
    SAVED = None
    setUp = th.Homestead.setUp
    ev = th.Homestead.ev
    open = th.Homestead.open
    press = th.Homestead.press

    def test_the_ten_cost_weeks_of_coins_and_the_price_never_moves(self):
        total = "(function() local s = 0; for _, d in ipairs(NS.Decor.LIST) do s = s + NS.Decor:Cost(d.id) end; return s end)()"
        early = self.ev(total)
        self.lua.execute("NS.db.level = 60; NS.db.nplots = 8")
        self.assertEqual(self.ev(total), early)
        self.assertAlmostEqual(early / self.ev("NS.Balance.GardenIncome(60, 8)"), 960, delta=25)

    def test_a_piece_is_bought_once(self):
        self.assertEqual(self.ev("(select(2, NS.Decor:Buy('lamp')))"), "coins")
        self.lua.execute("NS.db.coins = 1e9; assert(NS.Decor:Buy('lamp'))")
        self.assertEqual(self.ev("NS.db.coins"), 1e9 - self.ev("NS.Decor:Cost('lamp')"))
        self.assertFalse(self.ev("(NS.Decor:Buy('lamp'))"))

    def test_the_hall_sells_it_and_the_map_shows_it(self):
        self.lua.execute("NS.db.coins = 1e9")
        self.open("hall")
        self.press("NS.UI.screens.hall.decorB")
        self.press("NS.UI.screens.hall.decor[1].button")
        self.open("village")
        self.assertTrue(self.ev("NS.UI.screens.village.decorations.flowers:IsShown()"))
        self.assertFalse(self.ev("NS.UI.screens.village.decorations.lamp:IsShown()"))

    def test_players_see_them_only_when_every_drawing_is_in(self):
        self.lua.execute("NS.decorForce = false")
        self.assertTrue(self.ev("NS.Decor:Ready()"))
        self.lua.execute("NS.Decor.LIST[3].art = nil")
        self.assertFalse(self.ev("NS.Decor:Ready()"))

    def test_every_drawing_is_in_the_addon(self):
        media = pathlib.Path(__file__).resolve().parent.parent / "Media" / "Village"
        for i in range(1, 11):
            name = self.ev(f"NS.Decor.LIST[{i}].id")
            self.assertTrue((media / f"deco_{name}.tga").is_file())
            if self.ev(f"NS.Decor.LIST[{i}].ground"):            # its patch of earth, for the grass and for the snow
                self.assertTrue((media / f"deco_{name}_ground.tga").is_file())
                self.assertTrue((media / f"deco_{name}_ground_winter.tga").is_file())


if __name__ == "__main__":
    unittest.main()
