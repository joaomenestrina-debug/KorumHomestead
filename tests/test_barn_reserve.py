"""The large button of the Barn keeps what an order, the order of the day or the next work needs, and its sale can be
undone for a few seconds (UX review, 01/12)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402


class Reserve(unittest.TestCase):
    SAVED = None
    setUp_ = th.Homestead.setUp
    ev = th.Homestead.ev

    def setUp(self):
        self.setUp_()
        self.lua.execute("""
            NS.db.level = 20; NS.db.stats.earned = 100
            NS.Orders:Ensure()
            for i = 1, #NS.db.orders do NS.db.orders[i] = nil end
            NS.db.orders[1] = {plant = 765, qty = 4, coins = 10, xp = 1, npc = 1}
            NS.Daily:Ensure(); NS.db.daily.done = true
            NS.db.crops[765] = 10; NS.db.crops[2447] = 6
        """)

    def test_the_large_button_keeps_what_an_order_needs(self):
        self.assertEqual(self.ev("NS.Village:Reserved()[765]"), 4)
        coins = self.ev("NS.db.coins")
        got = self.ev("(NS.Village:SellTab('herbs'))")
        self.assertEqual(self.ev("NS.db.crops[765]"), 4)
        self.assertIsNone(self.ev("NS.db.crops[2447]"))
        self.assertEqual(self.ev("NS.db.coins"), coins + got)

    def test_a_sale_can_be_undone_for_a_few_seconds(self):
        coins, earned = self.ev("NS.db.coins"), self.ev("NS.db.stats.earned")
        self.lua.execute("R = select(2, NS.Village:SellTab('herbs')); NOW = NOW + 3")
        self.assertTrue(self.ev("(NS.Village:UndoSale(R))"))
        self.assertEqual((self.ev("NS.db.crops[765]"), self.ev("NS.db.crops[2447]")), (10, 6))
        self.assertEqual((self.ev("NS.db.coins"), self.ev("NS.db.stats.earned")), (coins, earned))
        self.assertFalse(self.ev("(NS.Village:UndoSale(R))"))                 # once

    def test_too_late_to_undo(self):
        self.lua.execute("R = select(2, NS.Village:SellTab('herbs')); NOW = NOW + 6")
        self.assertFalse(self.ev("(NS.Village:UndoSale(R))"))

    def test_all_reserved_turns_the_button_off(self):
        self.lua.execute("NS.db.crops[2447] = nil; NS.db.crops[765] = 3; NS.UI:Show('barn')")
        barn = "NS.UI.screens.barn"
        self.assertEqual(self.ev(barn + ".action.label:GetText()"), "All reserved for orders")
        self.assertFalse(self.ev(barn + ".action.enabledState"))

    def test_the_undo_button_shows_after_a_sale_and_goes_away(self):
        self.lua.execute("NS.UI:Show('barn')")
        barn = "NS.UI.screens.barn"
        self.lua.execute(f"{barn}:Action()")
        self.assertTrue(self.ev(barn + ".undo:IsShown()"))
        self.lua.execute(f"NOW = NOW + 6; NS.UI:Refresh()")
        self.assertFalse(self.ev(barn + ".undo:IsShown()"))
