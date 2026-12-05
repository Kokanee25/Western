"""The SAA's surfaces baked (#693 step 1). Sean's review after the first paint (2026-11-09): another
paint run isn't the fix; metal must behave like metal, no stretched UVs or stripes, then the surfaces:
case hardening as fine, subtle blue/straw/purple swirls on a dark base; barrel and cylinder a deep
blue-black worn on the edges.

So the metals are made here, free, from 3D noise in each part's own space (no UVs in their pattern, so
nothing stretches or repeats along the barrel); only the walnut keeps a painting (surfaces/raw,
walnut_1, laid by Cycles' box projection with its seams blended). On every material the gun's own wear
and grime, from its shape: edges (the Bevel node's rounded normal parting from the face) rubbed to
bare steel, the case colours silvered, the walnut lighter; the hollows (ambient occlusion within
4 mm) dark and duller. Baked by Cycles as emission into one atlas (UV "bake", smart-projected at 45
degrees: under 8% stretch across a strip), albedo (sRGB) and ORM (glTF's occlusion, roughness,
metal), exported in the glb.

    ~/bpyenv/bin/python experiments/gun_lab/saa/saa_paint.py [--size=2048] [--barrel=7.5] [--out=DIR]
        [--checker]       # the atlas proof instead: a checker on the bake UVs, as saa_<barrel>checker.glb
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "saa_blender.py")).read().replace("\nmain()\n", "\n")
exec(compile(_src, os.path.join(HERE, "saa_blender.py"), "exec"))  # build(), mats, arg, ... (no export)

import bpy  # noqa: E402  (already imported by saa_blender's code)

SURF = arg("surfaces", os.path.join(HERE, "surfaces"))
SIZE = int(arg("size", "2048"))
CHECKER = "--checker" in sys.argv
WALNUT = os.path.join(SURF, arg("walnut", "walnut_1") + ".png")
# Per material: how it is made, its wear and roughness, metal or not.
LOOK = {
    "saa_case":      {"kind": "case", "rough": 0.22, "metal": 1.0, "wear": 0.5},
    "saa_checker":   {"kind": "case", "rough": 0.26, "metal": 1.0, "wear": 0.7, "knurl": True},
    "saa_blued":     {"kind": "blued", "rough": 0.16, "metal": 1.0, "wear": 0.9},
    "saa_fire_blue": {"kind": "fire", "rough": 0.14, "metal": 1.0, "wear": 0.5},
    "saa_bright":    {"kind": "solid", "color": (0.56, 0.56, 0.57), "rough": 0.25, "metal": 1.0, "wear": 0.3},
    "saa_walnut":    {"kind": "walnut", "rough": 0.40, "metal": 0.0, "wear": 0.55},
    "saa_bore":      {"kind": "solid", "color": (0.04, 0.04, 0.045), "rough": 0.6, "metal": 1.0, "wear": 0.0},
}
BARE_STEEL = (0.50, 0.50, 0.51)


class G:
    """A small node-graph builder (the nodes of one material)."""
    def __init__(self, mat):
        self.nt = mat.node_tree
        self.nt.nodes.clear()
        self.N, self.L = self.nt.nodes, self.nt.links

    def node(self, kind, **inputs):
        n = self.N.new(kind)
        for k, v in inputs.items():
            if hasattr(v, "is_linked") or hasattr(v, "links"):
                self.L.new(v, n.inputs[k])
            else:
                n.inputs[k].default_value = v
        return n

    def math(self, op, a, b, clamp=False):
        n = self.N.new("ShaderNodeMath")
        n.operation = op
        n.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                self.L.new(v, n.inputs[i])
        return n.outputs[0]

    def mix(self, fac, a, b, blend="MIX"):
        n = self.N.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        for name, v in (("Factor", fac), ("A", a), ("B", b)):
            if isinstance(v, (int, float)):
                n.inputs[name].default_value = v
            elif isinstance(v, tuple):
                n.inputs[name].default_value = (*v, 1.0) if len(v) == 3 else v
            else:
                self.L.new(v, n.inputs[name])
        return n.outputs["Result"]

    def noise(self, vec, scale, detail=6.0, rough=0.55, distort=0.0):
        n = self.N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        self.L.new(vec, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(self, fac, stops):
        n = self.N.new("ShaderNodeValToRGB")
        cr = n.color_ramp
        cr.interpolation = "EASE"
        while len(cr.elements) < len(stops):
            cr.elements.new(0.5)
        for el, (pos, col) in zip(cr.elements, stops):
            el.position = pos
            el.color = (*col, 1.0)
        self.L.new(fac, n.inputs["Fac"])
        return n.outputs["Color"]

    def maprange(self, v, a, b, c=0.0, d=1.0):
        n = self.N.new("ShaderNodeMapRange")
        n.inputs["From Min"].default_value = a
        n.inputs["From Max"].default_value = b
        n.inputs["To Min"].default_value = c
        n.inputs["To Max"].default_value = d
        self.L.new(v, n.inputs["Value"])
        return n.outputs["Result"]


def node_tree(mat, look, img, mode):
    """mat's nodes rebuilt for one bake: the albedo, or (1, roughness, metal), into an Emission shader;
    the target image the active node (what Cycles bakes into)."""
    g = G(mat)
    out = g.node("ShaderNodeOutputMaterial")
    emit = g.node("ShaderNodeEmission")
    g.L.new(emit.outputs[0], out.inputs[0])
    obj = g.node("ShaderNodeTexCoord").outputs["Object"]           # metres, the part's own space
    if CHECKER:
        uvb = g.node("ShaderNodeUVMap")
        uvb.uv_map = "bake"
        chk = g.node("ShaderNodeTexChecker", Scale=96.0)
        chk.inputs["Color1"].default_value = (0.85, 0.85, 0.85, 1.0)
        chk.inputs["Color2"].default_value = (0.08, 0.08, 0.08, 1.0)
        g.L.new(uvb.outputs["UV"], chk.inputs["Vector"])
        col = chk.outputs["Color"] if mode == "albedo" else None
        if mode == "albedo":
            g.L.new(col, emit.inputs["Color"])
        else:
            comb = g.node("ShaderNodeCombineColor", Red=1.0, Green=0.6, Blue=0.0)
            g.L.new(comb.outputs[0], emit.inputs["Color"])
        _target(g, img)
        return
    # Wear: the edge (Bevel's rounded normal against the true one), broken up by noise.
    geo = g.node("ShaderNodeNewGeometry")
    bev = g.node("ShaderNodeBevel", Radius=0.0006)
    bev.samples = 8
    dot = g.N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    g.L.new(geo.outputs["Normal"], dot.inputs[0])
    g.L.new(bev.outputs[0], dot.inputs[1])
    edge = g.maprange(dot.outputs["Value"], 0.999, 0.94)
    brk = g.maprange(g.noise(obj, 700.0, 6.0), 0.35, 0.65)
    wear = g.math("MULTIPLY", g.math("MULTIPLY", edge, brk, True), look["wear"])
    # Grime: the hollows.
    ao = g.N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.004
    ao.samples = 16
    cav = g.maprange(ao.outputs["AO"], 1.0, 0.35)
    kind = look["kind"]
    rough = look["rough"]
    if kind == "case":
        # Fine, subtle swirls of blue, violet and straw on a dark steel base: two layers of distorted
        # noise (~3-8 mm), through a ramp of the oxide colours, mostly left at the base.
        swirl = g.math("ADD", g.noise(obj, 120.0, 8.0, 0.6, 3.2), g.math("MULTIPLY", g.noise(obj, 380.0, 4.0, 0.5, 1.6), 0.35))
        swirl = g.maprange(swirl, 0.55, 1.05)
        # Mostly blues and violets; straw only in thin, dim bands (round 4a read as rust spots).
        oxide = g.ramp(swirl, [(0.00, (0.12, 0.12, 0.13)), (0.22, (0.09, 0.12, 0.27)), (0.36, (0.17, 0.11, 0.25)),
                               (0.47, (0.11, 0.15, 0.32)), (0.56, (0.27, 0.22, 0.12)), (0.62, (0.13, 0.13, 0.15)),
                               (0.80, (0.10, 0.14, 0.29)), (1.00, (0.21, 0.23, 0.31))])
        amount = g.maprange(g.noise(obj, 45.0, 3.0), 0.35, 0.70, 0.35, 0.85)
        base = g.mix(amount, (0.14, 0.14, 0.15), oxide)
        worn = g.mix(wear, base, (0.62, 0.62, 0.63))
        r_var = g.math("MULTIPLY", g.noise(obj, 300.0, 3.0), 0.08)
        if look.get("knurl"):
            # A diamond knurl, 1.2 mm a line, cut at 45 degrees across the pad (its top faces up and back):
            # two sine rows on (x + y) and (x - y) in the hammer's own space, dark and rough in the grooves.
            sep = g.N.new("ShaderNodeSeparateXYZ")
            g.L.new(obj, sep.inputs[0])
            k = 2 * math.pi / 0.0012
            rows = []
            for op in ("ADD", "SUBTRACT"):
                d = g.math(op, sep.outputs["X"], sep.outputs["Y"])
                wave = g.math("ABSOLUTE", g.math("SINE", g.math("MULTIPLY", d, k), 0.0), 0.0)
                rows.append(g.maprange(wave, 0.35, 0.10))
            groove = g.math("MAXIMUM", rows[0], rows[1], True)
            worn = g.mix(g.math("MULTIPLY", groove, 0.75), worn, (0.03, 0.03, 0.035))
            r_var = g.math("ADD", r_var, g.math("MULTIPLY", groove, 0.25))
    elif kind in ("blued", "fire"):
        # Deep blue-black, its fine polish lines along the gun (the noise stretched along the bore: the
        # part's local Y is the gun's forward in Blender for every part).
        stretch = g.N.new("ShaderNodeVectorMath")
        stretch.operation = "MULTIPLY"
        g.L.new(obj, stretch.inputs[0])
        stretch.inputs[1].default_value = (1.0, 0.012, 1.0)
        lines = g.noise(stretch.outputs[0], 2600.0, 2.0, 0.5)
        tone = g.noise(obj, 30.0, 3.0)                    # slow, faint unevenness of the blue
        if kind == "blued":
            dark, light = (0.10, 0.115, 0.165), (0.17, 0.19, 0.26)
        else:
            dark, light = (0.05, 0.08, 0.20), (0.08, 0.13, 0.28)   # fire blue: deep, not royal
        base = g.mix(g.math("ADD", g.math("MULTIPLY", lines, 0.6), g.math("MULTIPLY", tone, 0.4)), dark, light)
        # Edge wear: bluing gone to bare steel, a little browned where thin.
        worn = g.mix(wear, base, BARE_STEEL)
        thin = g.math("MULTIPLY", g.maprange(g.noise(obj, 90.0, 4.0), 0.55, 0.75), 0.35)
        worn = g.mix(g.math("MULTIPLY", thin, edge), worn, (0.24, 0.20, 0.18))
        r_var = g.math("MULTIPLY", lines, 0.06)
    elif kind == "walnut":
        tex = g.N.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(WALNUT, check_existing=True)
        tex.projection = "BOX"
        tex.projection_blend = 0.35
        tex.interpolation = "Cubic"
        sc = g.N.new("ShaderNodeVectorMath")
        sc.operation = "SCALE"
        sc.inputs["Scale"].default_value = 1.0 / 0.06
        g.L.new(obj, sc.inputs[0])
        g.L.new(sc.outputs[0], tex.inputs["Vector"])
        base = g.mix(1.0, tex.outputs["Color"], (0.48, 0.40, 0.34), "MULTIPLY")
        worn = g.mix(wear, base, g.mix(0.45, base, (0.55, 0.50, 0.45), "SCREEN"))
        r_var = g.math("MULTIPLY", g.noise(obj, 200.0, 3.0), 0.06)
    else:
        worn = g.mix(0.0, look["color"], look["color"])
        r_var = g.math("MULTIPLY", g.noise(obj, 200.0, 3.0), 0.04)
    if mode == "albedo":
        col = g.mix(g.math("MULTIPLY", cav, 0.6), worn, (0.035, 0.030, 0.025))
        g.L.new(col, emit.inputs["Color"])
    else:
        r = g.math("ADD", g.math("ADD", rough, r_var), g.math("MULTIPLY", wear, 0.08))
        r = g.math("ADD", r, g.math("MULTIPLY", cav, 0.35), True)
        comb = g.node("ShaderNodeCombineColor", Red=1.0, Blue=look["metal"])
        g.L.new(r, comb.inputs["Green"])
        g.L.new(comb.outputs[0], emit.inputs["Color"])
    _target(g, img)


def _target(g, img):
    target = g.N.new("ShaderNodeTexImage")
    target.image = img
    uvb = g.N.new("ShaderNodeUVMap")
    uvb.uv_map = "bake"
    g.L.new(uvb.outputs["UV"], target.inputs["Vector"])
    g.N.active = target
    target.select = True


def unwrap(objs):
    """One atlas for every baked part: a second UV layer, smart-projected and packed together."""
    for ob in objs:
        lay = ob.data.uv_layers.new(name="bake")
        ob.data.uv_layers.active = lay
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.hide_set(False)
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(45), island_margin=0.004, area_weight=0.0, correct_aspect=True)
    bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(objs, img, mode):
    for ob in objs:
        for slot in ob.material_slots:
            m = slot.material
            if m and m.name.split(".")[0] in LOOK:
                node_tree(m, LOOK[m.name.split(".")[0]], img, mode)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.bake(type="EMIT", margin=6, use_clear=True)


def main_paint():
    parts, rounds, markers, hinge, ej = build()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(arg("samples", "24"))
    # The world space the rig, the markers and the export see is build()'s; bake in place.
    objs = [o for o in parts.values() if o.type == "MESH"]
    unwrap(objs)
    albedo = bpy.data.images.new("saa_albedo", SIZE, SIZE)
    orm = bpy.data.images.new("saa_orm", SIZE, SIZE)
    orm.colorspace_settings.name = "Non-Color"
    for m in bpy.data.materials:
        m.use_nodes = True
    bake(objs, albedo, "albedo")
    bake(objs, orm, "orm")
    # The game's material: the two baked maps on the bake UVs, the box UVs dropped (glTF's TEXCOORD_0).
    mat = bpy.data.materials.new("saa_painted")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    t_alb = nt.nodes.new("ShaderNodeTexImage")
    t_alb.image = albedo
    t_orm = nt.nodes.new("ShaderNodeTexImage")
    t_orm.image = orm
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(t_orm.outputs["Color"], sep.inputs[0])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    for ob in objs:
        for i, slot in enumerate(ob.material_slots):
            if slot.material and slot.material.name.split(".")[0] in LOOK:
                slot.material = mat
        if "UVMap" in ob.data.uv_layers:
            ob.data.uv_layers.remove(ob.data.uv_layers["UVMap"])
    # The atlases kept beside the glb (to look at; the glb carries its own copies).
    out_dir = arg("out", HERE)
    for img in (albedo, orm) if not CHECKER else ():
        os.makedirs(os.path.join(out_dir, "surfaces"), exist_ok=True)
        img.filepath_raw = os.path.join(out_dir, "surfaces", img.name + ".png")
        img.file_format = "PNG"
        img.save()
    return parts, rounds, markers, hinge, ej


def export(parts, rounds, markers, hinge, ej):
    keep = set()

    def walk(o):
        keep.add(o.name)
        for c in o.children:
            walk(c)
    walk(bpy.data.objects["ColtSAA"])
    for o in list(bpy.data.objects):
        if o.name not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    tag = ("%g" % BARREL).replace(".", "") + ("checker" if CHECKER else "")
    out = arg("out", HERE)
    glb = os.path.join(out, "saa_%s.glb" % tag)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_apply=True, export_yup=True,
                              export_image_format="JPEG", export_jpeg_quality=92,
                              export_cameras=False, export_lights=False)
    rig_json(parts, markers, hinge, ej, os.path.join(out, "saa_%s_rig.json" % tag))
    print("SAA painted -> %s (%.1f MB)" % (glb, os.path.getsize(glb) / 1e6))



# --- The worn gun (#1557) --------------------------------------------------------------------------
# Sean, 2026-12-04: the gun in hand "looks very shiny and indie". The showroom finish above is the
# cause: one even gloss (roughness 0.16-0.26), wear only on the edges. A working revolver of 1882
# carried in a holster for years reads by its wear instead (described from period and antique SAA
# photographs: the Library of Congress's cabinet cards of armed cowhands, auction houses' close-ups
# of first-generation guns; no image copied in): the bluing thinned to grey-brown and gone silver at
# the muzzle, on the cylinder's lands and front edge, along the barrel's and ejector housing's sides
# (holster wear) and on the straps where the hand sits; a bright turn line round the cylinder where
# the bolt drags; the frame's case colours faded to grey with brown mottling, a little blue left
# only where nothing rubs; powder fouling on the cylinder's face, round the barrel-cylinder gap and
# at the muzzle; rust freckles, fine scratches along the draw; the walnut dark with oil and sweat,
# polished pale where the palm rides, dirt in its pores and dents. So the maps carry the wear:
# albedo, ORM (occlusion baked too, roughness from 0.3 on rubbed steel to 0.9 in fouling, the metal
# gone where rust, soot and dirt lie) and a height baked beside them, made a normal map.
#     ~/.venvs/studio/bin/python experiments/gun_lab/saa/saa_paint.py --worn=assets/weapons [--size=2048]
WORN = arg("worn", "")
WORN_BASE = arg("base", os.path.join(HERE, "..", "..", "..", "assets", "weapons", "colt_saa_saa_albedo.jpg"))
WORN_STEM = arg("stem", "colt_saa_held")
WORN_GLB = arg("glb", os.path.join(HERE, "..", "..", "..", "assets", "weapons", "colt_saa.glb"))


def _in(v):
    return v * IN


def worn_tree(mat, kind, img, mode):
    """One material's nodes for a worn bake: mode albedo, orm (occlusion, roughness, metal) or height."""
    g = G(mat)
    out = g.node("ShaderNodeOutputMaterial")
    emit = g.node("ShaderNodeEmission")
    g.L.new(emit.outputs[0], out.inputs[0])
    geo = g.node("ShaderNodeNewGeometry")
    # The gun's own frame in inches (l lateral, f forward from the cylinder's rear face, u up from the bore).
    add = g.N.new("ShaderNodeVectorMath")
    add.operation = "ADD"
    g.L.new(geo.outputs["Position"], add.inputs[0])
    add.inputs[1].default_value = tuple(ORIGIN)
    pos = add.outputs[0]                                    # metres
    sp = g.N.new("ShaderNodeSeparateXYZ")
    g.L.new(pos, sp.inputs[0])
    l = g.math("DIVIDE", sp.outputs["X"], IN)
    f = g.math("DIVIDE", sp.outputs["Y"], IN)
    u = g.math("DIVIDE", sp.outputs["Z"], IN)
    sn = g.N.new("ShaderNodeSeparateXYZ")
    g.L.new(geo.outputs["Normal"], sn.inputs[0])
    nx = g.math("ABSOLUTE", sn.outputs["X"], 0.0)
    ny, nz = sn.outputs["Y"], sn.outputs["Z"]

    def S(v, a, b):
        return g.maprange(v, a, b)

    def mul(*v):
        o = v[0]
        for x in v[1:]:
            o = g.math("MULTIPLY", o, x, True)
        return o

    def mx(*v):
        o = v[0]
        for x in v[1:]:
            o = g.math("MAXIMUM", o, x)
        return o

    def hyp(a, b):
        return g.math("SQRT", g.math("ADD", g.math("MULTIPLY", a, a), g.math("MULTIPLY", b, b)), 0.0)

    def stretched(scale, along, turn=None):
        """Noise drawn out along one axis: streaks (scratches, polish lines, the wood's pores)."""
        m = g.N.new("ShaderNodeMapping")
        m.inputs["Scale"].default_value = along
        if turn:
            m.inputs["Rotation"].default_value = turn
        g.L.new(pos, m.inputs["Vector"])
        return g.noise(m.outputs[0], scale, 1.0, 0.5)

    # What the shape gives: the edge, the hollows, how exposed a face is.
    bev = g.node("ShaderNodeBevel", Radius=0.0010)
    bev.samples = 8
    dot = g.N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    g.L.new(geo.outputs["Normal"], dot.inputs[0])
    g.L.new(bev.outputs[0], dot.inputs[1])
    edge = mul(S(dot.outputs["Value"], 0.999, 0.90), S(g.noise(pos, 700.0, 6.0), 0.30, 0.62))
    ao = g.N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.004
    ao.samples = 16
    cav = S(ao.outputs["AO"], 1.0, 0.35)
    ao2 = g.N.new("ShaderNodeAmbientOcclusion")
    ao2.inputs["Distance"].default_value = 0.03
    ao2.samples = 16
    exposed = S(ao2.outputs["AO"], 0.72, 0.96)
    occl = g.maprange(ao2.outputs["AO"], 0.15, 0.95, 0.25, 1.0)
    # Where a holster and a hand rub: exposed faces turned sideways, in patches.
    patch = S(g.noise(pos, 28.0, 4.0, 0.55, 0.6), 0.40, 0.62)
    rub = mul(exposed, S(nx, 0.35, 0.85), patch)
    # Scratches: fine, mostly along the draw, in clusters; a few across.
    cluster = S(g.noise(pos, 22.0, 3.0), 0.38, 0.66)
    s1 = S(stretched(2600.0, (1.0, 0.012, 1.0)), 0.69, 0.76)
    s2 = S(stretched(1900.0, (1.0, 0.02, 1.0), (0.35, 0.0, 0.5)), 0.71, 0.77)
    s3 = S(stretched(1500.0, (1.0, 0.03, 1.0), (-0.6, 0.0, -0.9)), 0.73, 0.78)
    scr = mul(mx(s1, g.math("MULTIPLY", s2, 0.8), g.math("MULTIPLY", s3, 0.6)), g.math("ADD", g.math("MULTIPLY", cluster, 0.8), 0.2))
    # Rust freckles: pin points, thicker in some places than others.
    pit = mul(S(g.noise(pos, 1900.0, 2.0, 0.6), 0.69, 0.77), S(g.noise(pos, 38.0, 3.0), 0.42, 0.70))
    # Places on the gun.
    rcyl = hyp(l, g.math("SUBTRACT", u, CA))
    rbore = hyp(l, u)
    in_cyl = mul(S(f, -0.08, -0.04), S(f, F_CYL1 + 0.05, F_CYL1 + 0.02), S(rcyl, RC + 0.05, RC + 0.02))
    lands = mul(in_cyl, S(rcyl, RC - 0.035, RC - 0.012))
    turn_line = mul(lands, S(g.math("ABSOLUTE", g.math("SUBTRACT", f, 0.185), 0.0), 0.030, 0.012),
                    g.maprange(g.noise(pos, 260.0, 2.0), 0.3, 0.6, 0.35, 1.0))
    cyl_front = mul(lands, S(f, F_CYL1 - 0.22, F_CYL1 - 0.03))
    cyl_face = mul(in_cyl, S(ny, 0.5, 0.9), S(f, F_CYL1 - 0.12, F_CYL1 - 0.03))
    muzzle = mul(S(f, MUZZLE - 1.5, MUZZLE - 0.05), S(g.noise(pos, 55.0, 3.0), 0.25, 0.60))
    muzzle_ring = S(f, MUZZLE - 0.16, MUZZLE - 0.03)
    muzzle_face = mul(S(f, MUZZLE - 0.06, MUZZLE - 0.01), S(ny, 0.4, 0.8))
    dgap = g.math("SQRT", g.math("ADD", g.math("ADD", g.math("MULTIPLY", l, l), g.math("MULTIPLY", u, u)),
                                 g.math("POWER", g.math("SUBTRACT", f, F_CYL1), 2.0)), 0.0)
    gap_soot = mul(S(dgap, 0.95, 0.42), g.maprange(g.noise(pos, 90.0, 4.0), 0.3, 0.7, 0.35, 1.0))
    soot = mx(g.math("MULTIPLY", cyl_face, 0.85), muzzle_face, g.math("MULTIPLY", gap_soot, 0.7),
              mul(S(f, MUZZLE - 0.30, MUZZLE), S(g.noise(pos, 140.0, 3.0), 0.45, 0.7), 0.5))
    strap = mul(S(f, -0.55, -0.95), S(u, -0.9, -1.3), g.maprange(g.noise(pos, 40.0, 3.0), 0.3, 0.7, 0.35, 1.0))
    rough_var = g.math("MULTIPLY", g.math("SUBTRACT", g.noise(pos, 75.0, 4.0), 0.5), 0.16)
    height = g.math("ADD", g.math("MULTIPLY", scr, 0.35), g.math("MULTIPLY", pit, 0.6))
    metal = 1.0
    if kind in ("blued", "fire"):
        lines = stretched(2600.0, (1.0, 0.012, 1.0))
        tone = g.noise(pos, 30.0, 3.0)
        if kind == "blued":
            base = g.mix(g.math("ADD", g.math("MULTIPLY", lines, 0.5), g.math("MULTIPLY", tone, 0.5)),
                         (0.034, 0.038, 0.052), (0.066, 0.070, 0.088))
            # the bluing gone thin and brown (plum) in clouds
            base = g.mix(g.math("MULTIPLY", S(g.noise(pos, 48.0, 4.0, 0.6, 1.2), 0.42, 0.72), 0.75), base, (0.085, 0.070, 0.062))
            wear = mx(g.math("MULTIPLY", edge, 0.90), g.math("MULTIPLY", rub, 0.42), g.math("MULTIPLY", muzzle, 0.70),
                      g.math("MULTIPLY", muzzle_ring, 0.95), g.math("MULTIPLY", turn_line, 0.90),
                      g.math("MULTIPLY", cyl_front, 0.75), g.math("MULTIPLY", strap, 0.30), g.math("MULTIPLY", scr, 0.50))
        else:
            base = g.mix(tone, (0.050, 0.065, 0.130), (0.100, 0.100, 0.120))
            wear = mx(g.math("MULTIPLY", edge, 0.8), g.math("MULTIPLY", scr, 0.5))
        # thin bluing goes grey-brown before it goes bright: bare steel only where the rub is hardest
        col = g.ramp(wear, [(0.0, (0.0, 0.0, 0.0)), (0.40, (0.090, 0.080, 0.074)), (0.72, (0.20, 0.19, 0.18)), (1.0, (0.40, 0.39, 0.37))])
        col = g.mix(S(wear, 0.0, 0.40), base, col)
        rough = g.math("ADD", g.maprange(wear, 0.0, 1.0, 0.56, 0.38), rough_var)
        metal = g.maprange(wear, 0.2, 0.8, 0.68, 1.0)
        if kind == "blued":
            # The grip's straps (Sean, #1557: "always a shine on the handle"): years of a sweating palm have
            # turned them a dull brown-grey; no bright edges, no gloss.
            hz = mul(S(u, -0.70, -1.10), S(f, -0.20, -0.60))
            col = g.mix(g.math("MULTIPLY", hz, 0.80), col, (0.058, 0.048, 0.041))
            rough = g.math("ADD", rough, g.math("MULTIPLY", hz, 0.36))
            metal = g.math("SUBTRACT", metal, g.math("MULTIPLY", hz, 0.45))
    elif kind in ("case", "checker"):
        grey = g.mix(g.noise(pos, 45.0, 3.0), (0.080, 0.078, 0.075), (0.130, 0.124, 0.115))
        brown = S(g.noise(pos, 110.0, 5.0, 0.6, 2.2), 0.46, 0.72)
        col = g.mix(g.math("MULTIPLY", brown, 0.75), grey, (0.105, 0.072, 0.050))
        # what's left of the colours, where nothing rubs
        swirl = g.math("ADD", g.noise(pos, 120.0, 8.0, 0.6, 3.2), g.math("MULTIPLY", g.noise(pos, 380.0, 4.0, 0.5, 1.6), 0.35))
        oxide = g.ramp(S(swirl, 0.55, 1.05), [(0.0, (0.11, 0.11, 0.12)), (0.3, (0.08, 0.10, 0.19)), (0.5, (0.13, 0.095, 0.17)),
                                               (0.7, (0.17, 0.14, 0.09)), (1.0, (0.10, 0.125, 0.19))])
        left = mul(g.math("SUBTRACT", 1.0, exposed, True), S(g.noise(pos, 33.0, 3.0), 0.35, 0.65), 0.75)
        col = g.mix(left, col, oxide)
        wear = mx(g.math("MULTIPLY", edge, 0.9), g.math("MULTIPLY", rub, 0.40), g.math("MULTIPLY", scr, 0.5))
        col = g.mix(wear, col, (0.38, 0.37, 0.355))
        rough = g.math("ADD", g.maprange(wear, 0.0, 1.0, 0.58, 0.40), rough_var)
        metal = g.maprange(wear, 0.0, 0.7, 0.62, 1.0)
        if kind == "checker":
            # The thumb pad's knurl (as the showroom bake cuts it), packed with dirt.
            k = 2 * math.pi / 0.0012
            rows = []
            for op in ("ADD", "SUBTRACT"):
                d = g.math(op, sp.outputs["X"], sp.outputs["Y"])
                wave = g.math("ABSOLUTE", g.math("SINE", g.math("MULTIPLY", d, k), 0.0), 0.0)
                rows.append(g.maprange(wave, 0.35, 0.10))
            groove = g.math("MAXIMUM", rows[0], rows[1], True)
            col = g.mix(g.math("MULTIPLY", groove, 0.85), col, (0.050, 0.042, 0.034))
            rough = g.math("ADD", rough, g.math("MULTIPLY", groove, 0.40))
            metal = g.math("SUBTRACT", metal, g.math("MULTIPLY", groove, 0.8), True)
            height = g.math("ADD", height, groove)
    elif kind == "walnut":
        # The lab's walnut painting as it was baked (the bake UVs are the same), then a hand's years on it.
        uvb = g.node("ShaderNodeUVMap")
        uvb.uv_map = "bake"
        tex = g.N.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(os.path.abspath(WORN_BASE), check_existing=True)
        tex.interpolation = "Cubic"
        g.L.new(uvb.outputs["UV"], tex.inputs["Vector"])
        base = g.mix(1.0, tex.outputs["Color"], (0.82, 0.50, 0.31), "MULTIPLY")      # oil and sweat, darker and browner
        palm = mul(exposed, S(nx, 0.30, 0.80), g.maprange(g.noise(pos, 30.0, 3.0), 0.3, 0.7, 0.4, 1.0))
        col = g.mix(g.math("MULTIPLY", palm, 0.28), base, (0.30, 0.165, 0.085))       # polished pale where the palm rides
        col = g.mix(g.math("MULTIPLY", edge, 0.55), col, (0.36, 0.27, 0.19))          # the butt's corners rubbed raw
        pores = mul(S(stretched(1700.0, (1.0, 1.0, 0.04)), 0.60, 0.70), g.maprange(palm, 0.0, 1.0, 1.0, 0.55))
        dent = S(g.noise(pos, 150.0, 2.0), 0.79, 0.84)
        col = g.mix(g.math("MULTIPLY", pores, 0.55), col, (0.040, 0.028, 0.020))       # dirt in the pores
        col = g.mix(g.math("MULTIPLY", dent, 0.55), col, (0.055, 0.040, 0.030))
        rough = g.math("ADD", g.math("ADD", g.maprange(palm, 0.0, 1.0, 0.86, 0.72), g.math("MULTIPLY", pores, 0.30)), rough_var)
        metal = 0.0
        height = g.math("ADD", g.math("MULTIPLY", pores, 0.22), g.math("ADD", g.math("MULTIPLY", dent, 0.6), g.math("MULTIPLY", scr, 0.2)))
        pit = g.math("MULTIPLY", pit, 0.0)
        soot = g.math("MULTIPLY", soot, 0.3)
    elif kind == "bright":
        stain = S(g.noise(pos, 80.0, 4.0), 0.40, 0.70)
        col = g.mix(g.math("MULTIPLY", stain, 0.7), (0.30, 0.30, 0.295), (0.16, 0.14, 0.12))
        rough = g.math("ADD", 0.40, rough_var)
    else:   # the bore: leaded and fouled
        col = g.mix(0.0, (0.028, 0.027, 0.026), (0.028, 0.027, 0.026))
        rough = 0.75
        metal = 0.5
        pit = g.math("MULTIPLY", pit, 0.0)
    # Rust, fouling and the dirt in the hollows: none of them is metal.
    col = g.mix(g.math("MULTIPLY", pit, 0.85), col, (0.150, 0.085, 0.050))
    col = g.mix(soot, col, (0.030, 0.029, 0.027))
    grime = g.math("MULTIPLY", cav, 0.80, True)
    col = g.mix(grime, col, (0.075, 0.064, 0.052))
    dust = mul(S(nz, 0.35, 0.95), S(g.noise(pos, 65.0, 4.0), 0.45, 0.72), 0.16 if kind != "walnut" else 0.06)
    col = g.mix(dust, col, (0.36, 0.31, 0.25))
    dirt = mx(g.math("MULTIPLY", pit, 0.85), soot, grime, dust)
    if mode.startswith("dbg"):
        comb = g.node("ShaderNodeCombineColor")
        for ch, v in zip(("Red", "Green", "Blue"), {"dbg1": (edge, rub, scr), "dbg2": (muzzle, strap, mx(turn_line, cyl_front)),
                                                     "dbg3": (soot, grime, pit), "dbg4": (exposed, patch, S(nx, 0.35, 0.85))}[mode]):
            g.L.new(v, comb.inputs[ch])
        g.L.new(comb.outputs[0], emit.inputs["Color"])
    elif mode == "albedo":
        g.L.new(col, emit.inputs["Color"])
    elif mode == "orm":
        r = g.math("ADD", rough, g.math("MULTIPLY", scr, 0.10))
        r = g.math("ADD", r, g.math("MULTIPLY", pit, 0.35))
        r = g.math("ADD", r, g.math("MULTIPLY", dirt, 0.45), True)
        r = g.math("MAXIMUM", r, g.math("MULTIPLY", soot, 0.92), True)
        m = g.math("MULTIPLY", metal, g.math("SUBTRACT", 1.0, g.math("MULTIPLY", dirt, 0.9), True), True)
        comb = g.node("ShaderNodeCombineColor")
        g.L.new(occl, comb.inputs["Red"])
        g.L.new(r, comb.inputs["Green"])
        g.L.new(m, comb.inputs["Blue"])
        g.L.new(comb.outputs[0], emit.inputs["Color"])
    else:
        h = g.math("SUBTRACT", 1.0, g.math("ADD", height, g.math("MULTIPLY", soot, g.math("MULTIPLY", g.noise(pos, 3000.0, 1.0), -0.15))), True)
        g.L.new(h, emit.inputs["Color"])
    _target(g, img)


def game_meshes(parts):
    """The game's own gun (assets/weapons/colt_saa.glb: its meshes, its atlas UVs) with each face given
    the finish of the built part's nearest face; the built parts then removed. Baking on these keeps
    the atlas the glb already has (a fresh unwrap packs its islands differently)."""
    from mathutils import kdtree
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(WORN_GLB))
    got = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    out = []
    for ob in got:
        src = parts.get(ob.name.split(".")[0])
        if src is None or src.type != "MESH":
            continue
        tree = kdtree.KDTree(len(src.data.polygons))
        for p in src.data.polygons:
            tree.insert(src.matrix_world @ p.center, p.index)
        tree.balance()
        names = [sl.material.name if sl.material else "" for sl in src.material_slots]
        ob.data.materials.clear()
        index = {}
        for p in ob.data.polygons:
            _co, i, _d = tree.find(ob.matrix_world @ p.center)
            nm = names[src.data.polygons[i].material_index] if names else ""
            if nm not in index:
                index[nm] = len(ob.data.materials)
                ob.data.materials.append(bpy.data.materials.get(nm))
            p.material_index = index[nm]
        ob.data.uv_layers[0].name = "bake"
        out.append(ob)
    for o in list(bpy.data.objects):
        if o not in got:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    return out


def main_worn():
    import numpy as np
    from PIL import Image
    parts, rounds, markers, hinge, ej = build()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(arg("samples", "24"))
    objs = game_meshes(parts)
    for m in bpy.data.materials:
        m.use_nodes = True
    os.makedirs(WORN, exist_ok=True)
    kept = {}
    modes = arg("modes", "albedo,orm,height").split(",")
    for mode in modes:
        img = bpy.data.images.new("worn_" + mode, SIZE, SIZE, float_buffer=mode == "height")
        if mode != "albedo":
            img.colorspace_settings.name = "Non-Color"
        for ob in objs:
            for slot in ob.material_slots:
                m = slot.material
                if m and m.name.split(".")[0] in LOOK:
                    worn_tree(m, LOOK[m.name.split(".")[0]]["kind"] if not LOOK[m.name.split(".")[0]].get("knurl") else "checker", img, mode)
        bpy.ops.object.select_all(action="DESELECT")
        for ob in objs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.bake(type="EMIT", margin=6, use_clear=True)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE, SIZE, 4)[::-1, :, :3]
        kept[mode] = px
        if mode.startswith("dbg"):
            Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(WORN, mode + ".png"))
    if "height" not in kept:
        return
    for mode in ("albedo", "orm"):
        Image.fromarray((np.clip(kept[mode], 0, 1) * 255 + 0.5).astype(np.uint8)).save(
            os.path.join(WORN, "%s_%s.jpg" % (WORN_STEM, mode)), quality=92)
    # The height as a tangent-space normal map: the slope in the atlas is the slope in each island's own tangent frame.
    h = kept["height"][..., 0]
    k = float(arg("relief", "1.5")) * SIZE / 2048.0
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    gy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k      # image rows run down, V runs up
    # Flat wherever a neighbour is off its island (the bake's margin ends there: no slope is real).
    on = kept["albedo"].max(-1) > 0.012
    inside = on & np.roll(on, 2, 0) & np.roll(on, -2, 0) & np.roll(on, 2, 1) & np.roll(on, -2, 1)
    gx, gy = gx * inside, gy * inside
    n = np.stack([-gx, -gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(os.path.join(WORN, WORN_STEM + "_normal.jpg"), quality=93)
    print("SAA worn -> %s/%s_{albedo,orm,normal}.jpg" % (WORN, WORN_STEM))


if WORN:
    main_worn()
else:
    r = main_paint()
    export(*r)
    if PREVIEW:
        # The look check: the painted parts in a plain light (the real test is the game's real look).
        preview(PREVIEW)
