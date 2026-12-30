"""Play or compare the Occidental block. No paid services or network calls."""
import argparse
import base64
import datetime
import html
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
PLAN = Path(__file__).with_name("plan.json").resolve()
STUDIES = {
    "verge": [],
    "porch": ["--porch"],
    "light": ["--lighting"],
    "grove": ["--lighting", "--grove"],
    "street": ["--lighting", "--grove", "--street"],
}
STUDIES["road"] = [*STUDIES["street"], "--road"]
STUDIES["landscape"] = [*STUDIES["road"], "--landscape"]
STUDIES["frontage"] = [*STUDIES["landscape"], "--frontage"]
STUDIES["threshold"] = [*STUDIES["frontage"], "--threshold"]
STUDIES["patina"] = [*STUDIES["threshold"], "--patina"]
STUDIES["block"] = [*STUDIES["patina"], "--block"]
STUDIES["canopy"] = [*STUDIES["block"], "--canopy"]
STUDIES["surface"] = [*STUDIES["canopy"], "--surface"]
STUDIES["relief"] = [*STUDIES["surface"], "--relief"]
STUDIES["horizon"] = [*STUDIES["relief"], "--horizon"]
STUDIES["detail"] = [*STUDIES["horizon"], "--detail"]
STUDIES["shopfront"] = [*STUDIES["detail"], "--shopfront"]
STUDIES["foothills"] = [*STUDIES["shopfront"], "--foothills"]
STUDIES["afternoon"] = [*STUDIES["foothills"], "--occidental-afternoon"]
MODES = {
    "control": ["--grade=remington_soft"],
    "verge": ["--grade=remington_soft", "--occidental-verge"],
    "porch": ["--grade=remington_soft", "--occidental-verge", "--occidental-wood"],
    "light": ["--grade=remington_soft", "--occidental-verge", "--occidental-wood", "--occidental-light"],
    "grove": ["--grade=remington_soft", "--occidental-verge", "--occidental-wood", "--occidental-light", "--occidental-grove"],
    "street": ["--grade=remington_soft", "--occidental-verge", "--occidental-wood", "--occidental-light", "--occidental-grove", "--occidental-street"],
    "daylight": ["--grade=daylight"],
    "both": ["--grade=daylight", "--occidental-verge"],
}
MODES["road"] = [*MODES["street"], "--occidental-road"]
MODES["landscape"] = [*MODES["road"], "--occidental-landscape"]
MODES["frontage"] = [*MODES["landscape"], "--occidental-frontage"]
MODES["threshold"] = [*MODES["frontage"], "--occidental-threshold"]
MODES["patina"] = [*MODES["threshold"], "--occidental-patina"]
MODES["block"] = [*MODES["patina"], "--occidental-block"]
MODES["canopy"] = [*MODES["block"], "--occidental-canopy"]
MODES["surface"] = [*MODES["canopy"], "--occidental-surface"]
MODES["relief"] = [*MODES["surface"], "--occidental-relief"]
MODES["horizon"] = [*MODES["relief"], "--occidental-horizon"]
MODES["detail"] = [*MODES["horizon"], "--occidental-detail", "--aa=smaa"]
MODES["shopfront"] = [*MODES["detail"], "--occidental-shopfront"]
MODES["foothills"] = [*MODES["shopfront"], "--occidental-foothills"]
MODES["canvas"] = [*MODES["foothills"], "--occidental-canvas"]
MODES["afternoon"] = [*MODES["canvas"], "--occidental-afternoon"]
MODES["bounce"] = [*MODES["threshold"], "--occidental-bounce"]


def shots():
    rooms = json.loads(PLAN.read_text())["lighting"]["plan"]["rooms"]
    for room, spec in rooms.items():
        for shot in spec["shots"]:
            for hour in shot["hours"]:
                yield shot["name"], hour, f"{room}_{shot['name']}_{hour}h"


def compare(out, trial, names):
    reports = [json.loads((out / mode / "report.json").read_text())
               for mode in ("control", trial)]
    if any(r["lot"] != "saloon" or set(r["shots"]) != set(names) for r in reports):
        raise ValueError("Capture plan and reports disagree")
    page = ['''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Occidental · Salt Creek</title><style>
body{max-width:1200px;margin:auto;padding:4vw;background:#171915;color:#f7edda;font:16px system-ui}
article{position:relative}img{display:block;width:100%}img+img{position:absolute;inset:0;clip-path:inset(0 0 0 var(--split,50%))}
input{width:100%;accent-color:#ecac5f}p{color:#dbcbb1}h2{margin-top:2.2em}
</style><h1>Salt Creek · Occidental</h1>''',
            f'<p>Control on the left · {trial} on the right · {html.escape(reports[0]["gpu"])}</p>']
    for name in names:
        page.append(f'<h2>{name.replace("_", " ")}</h2><article>')
        for mode in ("control", trial):
            image = Path(mode) / (name + ".png")
            with (out / image).open("rb") as f:
                if f.read(8) != b"\x89PNG\r\n\x1a\n":
                    raise ValueError(f"Invalid capture {image}")
            page.append(f'<img src="{image.as_posix()}" alt="{mode}">')
        page.append('''</article><input type="range" aria-label="Control share" value="50"
oninput="this.previousElementSibling.style.setProperty('--split',this.value+'%')">''')
        for mode, report in zip(("control", trial), reports):
            s = report["shots"][name]
            cost = f" · render CPU {s['cpu_ms']} ms · {s['draws']} draws" if "cpu_ms" in s else ""
            page.append(f"<p>{mode} · dark {s['dark']:.1%} · clipped {s['clipped']:.1%}{cost}</p>")
    (out / "index.html").write_text("\n".join(page), encoding="utf-8")


def ground_sheet(out, study, note=""):
    """Pack the captured pixels so the comparison can travel as a single file."""
    frames = {}
    porch = study == "porch"
    lighting = "--lighting" in STUDIES[study]
    cameras = {"corner": "Street corner", "entry": "Entrance"} if lighting else {"verge": "Road edge", "steps": "Stairs"}
    if study == "street":
        cameras.update(main="Main Street", yard="Trough and yard")
    if study == "road":
        cameras = {"main": "Main Street", "track": "Wheel tracks", **cameras, "yard": "Trough and yard"}
    if study == "landscape":
        cameras = {"east": "East Road", "main": "Main Street", "corner": "Street corner", "yard": "Trough and yard"}
    if study in ("frontage", "threshold", "patina"):
        cameras = {"front": "Across the street", "entry": "Entrance", "side": "Side walk"}
    if study in ("threshold", "patina"):
        cameras["rail"] = "Hitching rail"
    if study == "threshold":
        cameras["bounce"] = "Bounce light"
    if study in ("block", "canopy", "surface", "relief", "horizon", "detail"):
        cameras = {"main": "Main Street", "yard": "Delivery yard", "saloon": "From the jail", "front": "At the corner"}
    if study in ("surface", "relief", "horizon", "detail"):
        cameras.update(steps="By the steps", gallery="On the porch")
    if study in ("relief", "horizon", "detail"):
        cameras["rut"] = "At ground level"
    if study == "foothills":
        cameras = {"main": "Main Street", "saloon": "Across the street", "front": "Corner",
                   "yard": "Trough", "gallery": "Boardwalk", "bills": "Menu", "bench": "Bench"}
    for view in cameras:
        pair = []
        for mode in ("control", "trial"):
            source = out / f"{view}_{mode}.png"
            if study == "foothills" and mode == "control":
                source = ROOT / "docs/screenshots/occidental" / f"shopfront-{view}.png"
            data = source.read_bytes()
            if not data.startswith(b"\x89PNG\r\n\x1a\n"):
                raise ValueError(f"Invalid {view} capture")
            pair.append("data:image/png;base64," + base64.b64encode(data).decode())
        if pair[0] == pair[1]:
            raise ValueError(f"No visible change at {view}")
        frames[view] = pair
    page = Path(__file__).with_name("study.html").read_text(encoding="utf-8")
    labels = {
        "title": "The New Occidental" if lighting else "The Occidental boardwalk",
        "first": next(iter(cameras)),
        "subject": "saloon, terrain and boardwalk" if lighting else "terrain and boardwalk",
        "before": "Original wood" if porch else "Original",
        "after": "Weathered pine" if porch else "Ground trial",
        "focus": ("Look at the tread edges, nail heads and darkening at the foot of the posts. "
                  "Both views include the same roadside grass, stones and soil." if porch else
                  "Look where the grass meets the soil and where boots would wear a path to the stairs."),
        "note": note,
    }
    if study == "light":
        labels.update(before="Control", after="Light trial",
                      focus="Compare the shade under the balcony, the stair treads and the sunlit trim. "
                            "Both versions use the same sun direction, wood and ground.")
    if study == "grove":
        labels.update(before="Round 3", after="Cottonwoods",
                      focus="Follow the shadows across the side walk and look for grass near the steps. "
                            "Both views keep the same daylight, ground and wood.")
    if study == "street":
        labels.update(before="Round 4", after="Main Street", subject="saloon block",
                      focus="Watch the hitching rail and the boardwalk. Look east for the jail and hotel, "
                            "or toward the trough for the casks in the yard.")
    if study == "road":
        labels.update(before="Round 5", after="Worn road", subject="saloon block",
                      focus="Follow the wagon ruts east. Switch to Wheel tracks for hoofprints and loose gravel.")
    if study == "landscape":
        labels.update(before="Round 6", after="Open country", subject="saloon block and East Road",
                      focus="Look across the sage on the road out of town, then follow the skyline from Main Street.")
    if study == "frontage":
        labels.update(before="Round 7", after="Storefront", subject="saloon frontage",
                      focus="Compare the glass, the shade beneath the balcony and the cottonwood bark. "
                            "The new capture also shows the furnishings that the earlier study hid.")
    if study == "threshold":
        labels.update(before="Storefront", after="Threshold", subject="saloon entrance",
                      focus="Both sides show the furnished saloon. Compare the sign, treads and the horses at the rail. "
                            "Bounce light holds the new entrance fixed and toggles SDFGI.")
    if study == "patina":
        labels.update(before="Threshold", after="Patina", subject="saloon and hitching rail",
                      focus="Look at the flank and saddle, the timber beneath the treads, "
                            "and the darker soil along the walk. Both sides use standard lighting.")
    if study == "block":
        labels.update(before="Patina", after="East block", subject="saloon, hotel and jail",
                      focus="Follow the wires down the street. Check the shade along the windows, "
                            "the freight near the wagon and the open route past the rail.")
    if study == "canopy":
        labels.update(before="East block", after="Canopy", subject="saloon, hotel and jail",
                      focus="Follow the shade across the wheel tracks and compare the roots by the trough. "
                            "Both views use the same buildings and sun direction.")
    if study == "surface":
        labels.update(before="Canopy", after="Surface", subject="saloon, hotel and jail",
                      focus="Compare the gravel beside the ruts, the joints in the siding and the shaded treads. "
                            "The trees and direct sunlight stay fixed.")
    if study == "relief":
        labels.update(before="Surface", after="Relief", subject="saloon, hotel and jail",
                      focus="Follow the bevels along the steps and the seed heads beside the rail. "
                            "Use the low camera to inspect the wheel ruts.")
    if study == "horizon":
        labels.update(before="Relief", after="Horizon", subject="saloon, hotel and jail",
                      focus="Look through the branches to the ridges. Compare the shadows under the rail "
                            "and the visibility of distant wagons.")
    if study == "detail":
        labels.update(before="Horizon", after="Detail", subject="saloon, hotel and jail",
                      focus="Check the white siding behind the trough, the thin wires against the sky "
                            "and the shade under the cottonwoods.")
    if study == "foothills":
        labels.update(before="Shopfront · 1080p", after="Foothills · 1080p",
                      focus="Compare the view past the last wagon, the shadows along the steps "
                            "and the leaf clusters by the trough.",
                      note="The left side uses the previous seven shopfront PNGs from this branch.")
    buttons = [f'<button aria-pressed="{str(i == 0).lower()}" data-view="{key}">{name}</button>'
               for i, (key, name) in enumerate(cameras.items())]
    page = page.replace("{{buttons}}", "".join(buttons))
    for key, value in labels.items():
        page = page.replace("{{" + key + "}}", html.escape(value))
    page = page.replace("{{frames}}", json.dumps(frames))
    (out / "index.html").write_text(page, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["play", "compare", "ground", "check", "stills"])
    parser.add_argument("mode", choices=MODES, default="verge", nargs="?")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--quick", action="store_true", help="Only the verge at noon, no timings")
    parser.add_argument("--motion", action="store_true", help="With ground grove or ground street, save a four-second PNG sequence at 10 fps")
    parser.add_argument("--main-street", action="store_true", help="With ground foothills or afternoon, capture only the street and the saloon from across the road at 1080p")
    parser.add_argument("--damage", action="store_true", help="With ground canvas, capture wrapping, bullet holes and fire")
    parser.add_argument("--corner", action="store_true", help="In the canvas studies, drop onto the right bracket")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.action == "ground" and args.mode == "afternoon":
        args.main_street = True
    if args.main_street and (args.action != "ground" or args.mode not in ("foothills", "afternoon")):
        parser.error("--main-street requires ground foothills or afternoon")
    if args.corner and (args.mode != "canvas" or args.action not in ("stills", "ground")):
        parser.error("--corner requires stills canvas or ground canvas")
    aim = ["--corner"] if args.corner else []
    if args.damage:
        if args.action != "ground" or args.mode != "canvas" or args.corner:
            parser.error("--damage requires ground canvas without --corner")
        aim = ["--damage"] + (["--motion"] if args.motion else [])
    if args.motion and not args.damage and (args.action != "ground" or args.mode not in ("grove", "street")):
        parser.error("--motion requires ground grove or ground street")
    base = [args.godot, "--path", str(ROOT), "--rendering-driver", "vulkan"]

    def run(cmd):
        print(subprocess.list2cmdline(cmd), flush=True)
        if not args.dry_run:
            subprocess.run(cmd, cwd=ROOT, check=True)

    if args.action == "check":
        if args.mode != "canvas":
            parser.error("Use check canvas to run the saloon drop and reload test")
        run([args.godot, "--path", str(ROOT), "--headless", "--fixed-fps", "60",
             "-s", "res://tests/run_tests.gd", "--", "--files=test_tear_canvas.gd",
             "--real", "--world=valley", "--no-folk", "--no-posts", *MODES["canvas"]])
        return
    if args.action == "play":
        run(base + ["--", "--world=valley", "--real", *MODES[args.mode]])
        return
    if args.mode == "control":
        parser.error("Choose a trial to compare with control")
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    out = ROOT / "build" / "occidental" / stamp
    if args.action == "stills":
        if args.mode != "canvas":
            parser.error("Use stills canvas for the saloon save comparison")
        run(base + ["--audio-driver", "Dummy", "--fixed-fps", "60", "-s",
                    "res://tools/occidental/ground_study.gd", "--", "--real", "--lighting",
                    "--canvas-stills", *MODES["canvas"], *aim, f"--out={out.as_posix()}"])
        print(out)
        return
    if args.action == "ground":
        if args.mode == "canvas":
            run(base + ["--audio-driver", "Dummy", "--fixed-fps", "60",
                        "res://tools/occidental/canvas_study.tscn", "--", "--real", *aim,
                        f"--out={out.as_posix()}"])
            print(out)
            return
        if args.mode not in STUDIES:
            parser.error("Choose verge, porch, light, grove, street, road, landscape, frontage, threshold, patina, block, canopy, surface, relief, horizon, detail, shopfront or foothills for a fixed-camera study")
        flags = STUDIES[args.mode].copy()
        if args.main_street:
            flags.extend(["--occidental-canvas", "--main-street"])
        if args.motion:
            flags.append("--wind-loop")
        run(base + ["--audio-driver", "Dummy", "--fixed-fps", "60", "-s",
                    "res://tools/occidental/ground_study.gd", "--", "--real", *flags,
                    f"--out={out.as_posix()}"])
        if args.motion or args.mode == "shopfront" or args.main_street:
            print(out)
        elif not args.dry_run:
            ground_sheet(out, args.mode)
            print(out / "index.html")
        return
    names = [name for shot, hour, name in shots() if not args.quick or shot == "verge"]
    flags = (["--shots=verge", "--size=800x450", "--warm=3"] if args.quick
             else ["--size=1280x720", "--cost"])
    baseline = {"light": "porch", "grove": "light", "street": "grove", "road": "street", "landscape": "road", "frontage": "landscape",
                "threshold": "frontage", "bounce": "threshold", "patina": "threshold", "block": "patina",
                "canopy": "block", "surface": "canopy", "relief": "surface", "horizon": "relief", "detail": "horizon", "shopfront": "detail", "foothills": "shopfront", "canvas": "foothills", "afternoon": "canvas"}.get(args.mode, "control")
    for mode, preset in (("control", baseline), (args.mode, args.mode)):
        run(base + ["--audio-driver", "Dummy", "--fixed-fps", "60", "-s",
                    "res://tools/lighting_bakeoff/bakeoff.gd", "--", "--real",
                    "--day=1", f"--plan={PLAN.as_posix()}", f"--out={(out / mode).as_posix()}",
                    *flags, *MODES[preset]])
    if not args.dry_run:
        compare(out, args.mode, names)
        print(out / "index.html")


if __name__ == "__main__":
    main()
