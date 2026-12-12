"""The balance of 11/12 (docs/plano-balanceamento.md): where the Workshop and the Inn open, what dungeons, orders and
crafts give, the fish of Onyxia, the Legendary that does come, and the item orders that arrive with the Workshop."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import test_homestead as th  # noqa: E402


class Balance(unittest.TestCase):
    SAVED = None
    setUp = th.Homestead.setUp
    ev = th.Homestead.ev

    def full(self):
        self.lua.execute("""for _, id in ipairs(NS.Village.BUILDINGS) do NS.db.buildings[id] = 7 end
            NS.db.level = 60
            for _, id in ipairs(NS.Inn:List()) do NS.Inn:Get(id).level = 30 end""")

    def test_the_workshop_opens_at_hall_3_and_the_inn_at_hall_4(self):
        self.lua.execute("NS.db.level = 60; NS.db.coins = 1e9; NS.db.buildings.hall = 3")
        self.assertTrue(self.ev("(NS.Village:CanUpgrade('workshop'))"))
        self.assertFalse(self.ev("(NS.Village:CanUpgrade('inn'))"))
        self.lua.execute("NS.db.buildings.hall = 4")
        self.assertTrue(self.ev("(NS.Village:CanUpgrade('inn'))"))

    def test_herb_orders_give_more_xp_until_village_20(self):
        p = "NS.Data.Plant(2447)"
        self.lua.execute("NS.db.level = 19")
        early = self.ev(f"NS.Orders.HerbXP({p}, 300)")
        self.lua.execute("NS.db.level = 20")
        self.assertAlmostEqual(early / self.ev(f"NS.Orders.HerbXP({p}, 300)"), 1.5, places=2)

    def test_an_hour_of_crafting_is_worth_most_of_an_hour_of_the_garden(self):
        for rid in ("major", "arcanite", "mightfish"):
            hours = self.ev(f"NS.Workshop.Value('{rid}') / NS.Balance.GardenIncome(55, 8)")
            self.assertGreaterEqual(hours, 0.69, rid)

    def test_six_followers_can_go_to_onyxia_with_what_the_barn_holds(self):
        self.full()
        self.assertLessEqual(self.ev("NS.Dungeons:Cost('onyxia', {1, 2, 3, 4, 5, 6})"), self.ev("NS.Village:BarnCap()"))

    def test_each_onyxia_without_a_legendary_makes_the_next_more_likely(self):
        self.full()
        self.lua.execute("""ROLLS = 0
            function RAID(roll)
                NS.Rand = function(n) return math.max(1, math.floor(roll * n)) end
                NS.db.trips, NS.db.dungeons.raids, NS.db.goods.fish = {}, {}, 280
                local party = {'mira', 'tobin', 'elda', 'garrick', 'sela', 'bram'}
                assert(NS.Dungeons:Send('onyxia', party, nil))
                return NS.db.trips[1].newcomer
            end""")
        self.assertIsNone(self.ev("RAID(0.30)"))
        self.assertEqual(self.ev("NS.db.dungeons.raidDry"), 1)
        for _ in range(12):
            who = self.ev("RAID(0.30)")
            if who:
                break
        self.assertEqual(who, "ilyanna")
        self.assertEqual(self.ev("NS.db.dungeons.raidDry"), 0)

    def test_the_item_orders_come_when_the_workshop_is_built(self):
        self.lua.execute("""NS.db.level = 12; NS.db.coins = 1e6; NS.db.buildings.hall = 3""")
        self.assertIsNone(self.ev("NS.db.orders[5]"))
        self.lua.execute("assert(NS.Village:Upgrade('workshop')); NOW = NOW + 100000; NS.Village:Update()")
        for slot in range(5, 9):
            self.assertIsNotNone(self.ev(f"NS.db.orders[{slot}]"), slot)


if __name__ == "__main__":
    unittest.main()
