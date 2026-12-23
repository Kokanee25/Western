"""Checks for the building planner (#2019): python3 tools/props/test_building_plan.py"""
import copy
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import building_plan as bp  # noqa: E402


class BuildingPlanTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.kits = bp._kit_index()
        bp._KITS[:] = [cls.kits]
        cls.plan, _ = bp.load("hotel")  # (#2081: the barber's new props are in the kit now; the hotel's aren't)

    def test_every_plan_is_clean_and_up_to_date(self):
        for name in sorted(f[:-5] for f in os.listdir(bp.PLANS) if f.endswith(".json")):
            self.assertEqual(bp.run(name, only_check=True, kits=self.kits), [], name)

    def test_a_new_prop_needs_a_source(self):
        plan = copy.deepcopy(self.plan)
        p = next(p for r in plan["rooms"] for p in r["props"] if p["kit"] == "hotel_range")
        p.pop("source")
        self.assertTrue(any("period source" in f for f in bp.check(plan, self.kits)))

    def test_a_prop_outside_its_room_is_a_fault(self):
        plan = copy.deepcopy(self.plan)
        shop = next(r for r in plan["rooms"] if r["id"] == "lobby")
        shop["props"][0]["at"] = [40.0, 1.0]
        self.assertTrue(any("outside its room" in f for f in bp.check(plan, self.kits)))

    def test_existing_kits_are_not_new(self):
        news = bp._new_props(self.plan, self.kits)
        self.assertNotIn("chair", news)
        self.assertNotIn("spittoon", news)
        self.assertIn("hotel_desk", news)
        for kid in news:
            self.assertNotIn(kid, self.kits, "a second %s" % kid)

    def test_a_prop_on_its_way_in_is_in_no_day(self):
        plan = copy.deepcopy(self.plan)
        for r in plan["rooms"]:
            for p in r["props"]:
                if p["kit"] == "hotel_range":
                    p["coming"] = "#2178"
                    p.pop("source", None)
        self.assertEqual(bp.check(plan, self.kits), [])
        self.assertNotIn("hotel_range", bp._new_props(plan, self.kits))
        self.assertIn("hotel_range", bp._new_props(self.plan, self.kits))

    def test_second_copies_inherit_from_the_first(self):
        twos = [p for r in self.plan["rooms"] if r["id"] == "suite_bed" for p in r["props"] if p["id"] == "wardrobe"]
        self.assertEqual(twos[0]["members"][0]["id"], "carcass")

    def test_days_fit(self):
        days = bp.split_days(bp._new_props(self.plan, self.kits))
        self.assertTrue(days)
        for d in days:
            self.assertLessEqual(d["units"], bp.DAY_UNITS)

    def test_quirks_are_checked(self):
        plan = copy.deepcopy(self.plan)
        self.assertEqual(bp.check(plan, self.kits), [])
        plan["quirks"][0]["room"] = "nowhere"
        plan["quirks"][1].pop("who")
        faults = bp.check(plan, self.kits)
        self.assertTrue(any("isn't in the plan" in f for f in faults))
        self.assertTrue(any("no who" in f for f in faults))
        plan["quirks"] = plan["quirks"][:2]
        self.assertTrue(any("three to six" in f for f in bp.check(plan, self.kits)))


if __name__ == "__main__":
    unittest.main()
