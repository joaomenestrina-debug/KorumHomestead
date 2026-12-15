"""2.4, step I4: the followers in cards, the filters and the summary beside them (docs/plano-interface-2.4.md)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402

S = "NS.UI.screens.inn"


class InnCards(unittest.TestCase):
    SAVED = None
    setUp_ = th.Homestead.setUp
    ev = th.Homestead.ev
    press = th.Homestead.press

    def setUp(self):
        self.setUp_()
        self.lua.execute("""
            NS.db.newsSeen = 1000; NS.db.tutorial.done = true
            NS.db.buildings.hall = 5; NS.db.buildings.inn = 3; NS.db.goods.fish = 50
            NS.UI.innTab = 'followers'; NS.UI.innFilter = 'all'; NS.UI.innPick = nil
            NS.Rand = function() return 1 end; assert(NS.Dungeons:Send('ragefire', {'mira'})); NS.Rand = nil
            NS.UI:Show('inn')
        """)

    def test_the_collection_shows_who_is_here_and_who_is_still_to_meet(self):
        total, have = self.ev("NS.Inn:Total()"), self.ev("NS.Inn:Count()")
        self.assertEqual(self.ev(S + ".filter.buttons[1].label:GetText()"), f"All · {have}")
        self.assertEqual(self.ev(S + ".cards[1].fid"), self.ev("NS.Inn:RoomList()[1]"))
        self.assertIsNone(self.ev(S + f".cards[{have + 1}].fid"))
        self.assertEqual(self.ev(S + f".cards[{have + 1}].name:GetText()"), "???")

    def test_the_filters_keep_only_their_followers(self):
        self.press(S + ".filter.buttons[3]")                              # out
        self.assertEqual(self.ev("NS.UI.innFilter"), "away")
        self.assertEqual(self.ev(S + ".cards[1].fid"), "mira")
        self.assertFalse(self.ev(S + ".cards[2]:IsShown()"))
        self.assertEqual(self.ev(S + ".filter.buttons[3].label:GetText()"), "Out · 1")

    def test_a_card_shows_its_summary_and_the_button_opens_the_sheet(self):
        self.press(S + ".cards[1]")
        fid = self.ev(S + ".cards[1].fid")
        self.assertEqual(self.ev(S + ".side.fid"), fid)
        self.press(S + ".side.open")
        self.assertTrue(self.ev(S + ".sheet:IsShown()"))

    def test_the_dungeons_show_the_chance_as_a_bar(self):
        self.lua.execute("NS.UI.innTab = 'dungeons'; NS.UI:Refresh()")
        self.assertTrue(self.ev(S + ".drows[1].chanceBar:IsShown()"))


if __name__ == "__main__":
    unittest.main()
