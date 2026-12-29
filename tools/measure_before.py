"""MEASURING ONLY (#2301), removed before the PR: main's versions of the files this branch changes, laid over the pod's copy
(before), or this branch's put back (mine), so both are measured on one pod."""
import os, shutil, sys, urllib.request
SHA = "fd84c1d266d2d32f1abdd204a29bdf07990e0ddb"
FILES = """assets/props/trees/cottonwood_0_far_crown.res
assets/props/trees/cottonwood_0_far_trunk.res
assets/props/trees/cottonwood_0_near_crown.res
assets/props/trees/cottonwood_0_near_trunk.res
assets/props/trees/cottonwood_1_far_crown.res
assets/props/trees/cottonwood_1_far_trunk.res
assets/props/trees/cottonwood_1_near_crown.res
assets/props/trees/cottonwood_1_near_trunk.res
assets/props/trees/cottonwood_2_far_crown.res
assets/props/trees/cottonwood_2_far_trunk.res
assets/props/trees/cottonwood_2_near_crown.res
assets/props/trees/cottonwood_2_near_trunk.res
assets/props/trees/cottonwood_3_far_crown.res
assets/props/trees/cottonwood_3_far_trunk.res
assets/props/trees/cottonwood_3_near_crown.res
assets/props/trees/cottonwood_3_near_trunk.res
assets/props/trees/cottonwood_4_far_crown.res
assets/props/trees/cottonwood_4_far_trunk.res
assets/props/trees/cottonwood_4_near_crown.res
assets/props/trees/cottonwood_4_near_trunk.res
assets/props/trees/pine_0_far_crown.res
assets/props/trees/pine_0_far_trunk.res
assets/props/trees/pine_0_near_crown.res
assets/props/trees/pine_0_near_trunk.res
assets/props/trees/pine_1_far_crown.res
assets/props/trees/pine_1_far_trunk.res
assets/props/trees/pine_1_near_crown.res
assets/props/trees/pine_1_near_trunk.res
assets/props/trees/pine_2_far_crown.res
assets/props/trees/pine_2_far_trunk.res
assets/props/trees/pine_2_near_crown.res
assets/props/trees/pine_2_near_trunk.res
assets/props/trees/pine_3_far_crown.res
assets/props/trees/pine_3_far_trunk.res
assets/props/trees/pine_3_near_crown.res
assets/props/trees/pine_3_near_trunk.res
assets/props/trees/pine_4_far_crown.res
assets/props/trees/pine_4_far_trunk.res
assets/props/trees/pine_4_near_crown.res
assets/props/trees/pine_4_near_trunk.res
assets/props/trees/snag_0_far_trunk.res
assets/props/trees/snag_0_near_trunk.res
assets/props/trees/snag_1_far_trunk.res
assets/props/trees/snag_1_near_trunk.res
assets/props/trees/snag_2_far_trunk.res
assets/props/trees/snag_2_near_trunk.res
assets/props/trees/snag_3_far_trunk.res
assets/props/trees/snag_3_near_trunk.res
assets/props/trees/snag_4_far_trunk.res
assets/props/trees/snag_4_near_trunk.res
config/looks/real_sky.json
config/valley_street.json
src/art/valley_ground.gdshader
src/art/valley_ground_art.gd
src/art/valley_ground_art_tuning.gd
src/art/valley_scatter.gd
src/art/valley_scatter_tuning.gd
src/art/valley_street_dressing.gd
src/art/valley_trees.gd
src/autoload/settings.gd
src/render/light_looks.gd
src/render/real_sky.gd
src/structures/boardwalk.gd
src/world/valley_town.gd""".split()
for f in FILES:
    keep = "/tmp/mine/" + f
    if sys.argv[1] == "before":
        os.makedirs(os.path.dirname(keep), exist_ok=True)
        if not os.path.exists(keep):
            shutil.copy(f, keep)
        if not os.path.exists("/tmp/before/" + f):
            os.makedirs(os.path.dirname("/tmp/before/" + f), exist_ok=True)
            urllib.request.urlretrieve("https://raw.githubusercontent.com/Kokanee25/Western/%s/%s" % (SHA, f), "/tmp/before/" + f)
        shutil.copy("/tmp/before/" + f, f)
    else:
        shutil.copy(keep, f)
print("RESULT", sys.argv[1], len(FILES), "files")
