## Feel ranges

**Feel ranges** (`config/feel_ranges.json`, `tests/feel.gd`): the numbers that make the game feel
right, each measured by a test and held to a range agreed with Sean. `Feel.within(test, key,
value)` fails the test when the number's out of its range, saying the range only moves with
Sean's OK (change min/max and add a line to `history` with the date and his words; a range marked
`proposed` was set from the game as it measured and still waits for his OK). Measured: body hits to
stop a man (`test_gunfight`), the shotgun at 20 m (`test_shotgun`), the store's roof falling in
(`test_fire`), the outlaw's hit rate at 5/15/30 m, the duel's stand-off and the gang's back-down
share (`test_feel`), the guns' kick: rise, top, settle, the climb that stays, shot-to-shot
spread (`test_gun_feel`). CI prints every number against its range in the test run's summary.
