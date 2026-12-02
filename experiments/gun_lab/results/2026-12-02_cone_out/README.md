# The random cone off your shot (combat C3, #1443; #1347 decision 3)

`run.py --job=handling`, this workspace, 2026-12-02. Before: main at 59a1576c. After: the cone gone from
the Colt, coach gun and Winchester (`WeaponViewmodel._cone` and every gun's `spread_*_degrees`), and the
hurt hold's `extra_spread` and a flinch moved into the barrel's visible shake (`PlayerTuning.wobble_shake`,
0.12 to 0.6, so a ball through the arm costs about what it did). A miss is now the sway, the kick or you.

R50 cm at 10 m / share in a 45x75 cm torso (16 shots a row, 12 for the wounded; the sway is random,
so a few cm either way is noise):

| | Revolver before | after | Coach gun before | after |
|---|---|---|---|---|
| steady aimed | 5.0 / 1.0 | 4.0 / 1.0 | 4.2 / 1.0 | 2.7 / 1.0 |
| rushed aimed | 7.4 / 1.0 | 4.8 / 1.0 | 3.8 / 1.0 | 4.3 / 1.0 |
| hip | 26.7 / 0.69 | 30.8 / 0.63 | 22.8 / 0.75 | 16.9 / 0.75 |
| walking hip | 40.6 / 0.44 | 33.1 / 0.44 | 40.4 / 0.31 | 27.9 / 0.63 |
| wounded left arm, 3 s | 24.6 / 0.83 | 17.8 / 1.0 | - | - |
| wounded left arm, 45 s | 16.8 / 0.75 | 25.7 / 0.92 | - | - |

With `wobble_shake` left at 0.12 (the first after-run) the wounded rows were 5.1 and 7.3 cm: a hurt arm
did almost nothing once the cone was gone, hence 0.6. Draw, cocking, cadence, reloads and the kick's
recovery didn't move. The Winchester isn't in this job (its rows are `test_gun_feel`'s).
