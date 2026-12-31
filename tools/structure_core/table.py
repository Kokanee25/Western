#!/usr/bin/env python3
"""The study's table (#2321): each building's report.json (tools/structure_core/host) as markdown rows.
    python3 tools/structure_core/table.py build/structure_core saloon_b hotel barber
"""
import json
import sys


def main() -> None:
    root, names = sys.argv[1], sys.argv[2:]
    reports = [json.load(open(f"{root}/{n}/report.json")) for n in names]
    rows = [["", *names]]

    def row(label, fn):
        rows.append([label, *[str(fn(r)) for r in reports]])

    def refused(r):
        return r["import"].get("refused")

    row("Members, bearings", lambda r: refused(r) or f'{r["import"]["members"]:,}, {r["import"]["bearings"]:,}')
    row("Rows changed to be read", lambda r: "; ".join(f"{v} {k}" for k, v in r["prepared"]["changed"].items()) or "none")
    if any(refused(r) for r in reports):
        print_table(rows)
        return
    row("Loads: members off by 0.0001 N or more", lambda r: r["loads"]["load_off"])
    row("Loads: worst difference (N)", lambda r: f'{r["loads"]["worst_load_N"]:.2e}')
    row("Use: members off by 0.000001 or more", lambda r: r["loads"]["util_off"])
    row("Use: worst difference", lambda r: f'{r["loads"]["worst_util"]:.2e}')
    row("Ground load (N), core / Godot", lambda r: f'{r["loads"]["ground_core_N"]:.2f} / {r["loads"]["ground_godot_N"]:.2f}')
    row("Shots: balls the same throughout", lambda r: f'{r["shots"]["balls_the_same_throughout"]} of {r["shots"]["balls"]}')
    row("Shots: hits matched / differing", lambda r: f'{r["shots"]["hits_matched"]} / {r["shots"]["hits_differing"]}')
    row("Shots: balls that met what the core hasn't", lambda r: "; ".join(f"{v} {k}" for k, v in r["shots"]["balls_that_left_the_core"].items()) or "none")
    row("Shots: worst entry, exit (mm), energy (J)", lambda r: f'{r["shots"]["worst_entry_m"] * 1000:.4f}, {r["shots"]["worst_exit_m"] * 1000:.4f}, {r["shots"]["worst_J"]:.4f}')
    for key, name in (("corner", "Corner"), ("wide", "Far corner"), ("forced", "Forced break"), ("hung", "Only support broken")):
        if not all(key in r for r in reports):
            continue
        row(f"{name}: released", lambda r: f'{r[key]["released"]}')
        row(f"{name}: failures, Godot / core", lambda r: f'{r[key]["godot_failures"]} / {r[key]["core_failures"]}')
        row(f"{name}: in the same order", lambda r: f'{r[key]["same_order_from_the_start"]}')
        row(f"{name}: on the same tick (worst gap)", lambda r: f'{r[key]["on_the_same_tick"]} ({r[key]["worst_tick_gap"]})')
        row(f"{name}: bearings lost, Godot / core (differing)", lambda r: f'{r[key]["godot_bearings_lost"]:,} / {r[key]["core_bearings_lost"]:,} ({r[key]["bearings_differing"]})')
        row(f"{name}: bodies, Godot / core (matched)", lambda r: f'{r[key]["godot_bodies"]} / {r[key]["core_bodies"]} ({r[key]["bodies_matched_in_order"]})')
        row(f"{name}: Godot's bodies of several members", lambda r: f'{r[key]["godot_bodies_of_several_members"]}')
        row(f"{name}: worst size, place (mm)", lambda r: f'{r[key]["worst_size_m"] * 1000:.5f}, {r[key]["worst_place_m"] * 1000:.5f}')
        row(f"{name}: worst mass (kg), turn, speed (m/s), spin (rad/s)", lambda r: f'{r[key]["worst_mass_kg"]:.1e}, {r[key]["worst_turn"]:.1e}, {r[key]["worst_speed_m_s"]:.1e}, {r[key]["worst_spin_rad_s"]:.1e}')
        row(f"{name}: left by Godot's 64 rounds: over, hanging", lambda r: f'{r[key]["godot_left_overloaded"]}, {r[key]["godot_left_falling"]}')
    row("Core: bytes a member (building + state)", lambda r: f'{r["import"]["bytes_a_member"]:.0f}')
    row("First solve, core / Godot's analysis from the top (ms, this container)", lambda r: f'{r["import"]["first_solve_ms"]:.1f} / {r["godot_ms"]["analysis_from_the_top_ms"]:.0f}')
    row("Core: worst corner tick (ms, this container)", lambda r: f'{r["corner"]["worst_tick_ms"]:.2f}')
    print_table(rows)
    for n, r in zip(names, reports):
        for d in r["shots"]["differences"]:
            print(f"- {n}: {d}")
        for key in ("corner", "wide", "forced", "hung"):
            for f in ("first_difference", "body_first_difference"):
                if key in r and r[key][f]:
                    print(f"- {n}, {key}: {r[key][f]}")


def print_table(rows) -> None:
    print("| " + " | ".join(rows[0]) + " |")
    print("|" + " --- |" * len(rows[0]))
    for r in rows[1:]:
        print("| " + " | ".join(r) + " |")


if __name__ == "__main__":
    main()
