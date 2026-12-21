# Exporting a MetaHuman for the game: Sean's checklist (#2130)

One person at a time, the same way T1 came in, plus #2109's face shapes and 4K maps. The faces are
in `docs/casting/sheet.md`. **None of these files ever go in this repo (Western is public, and the
MetaHuman licence, #692): they go only into the Character Studio's private releases.**

Below, `<id>` is the person's id from the sheet (Joe is `joe`, the barkeep is `barkeep`). The name of
his folder is `<id>_mh` (Joe's is `joe_mh`).

## In MetaHuman Creator (Unreal)

- [ ] **1. Make the face** from the sheet: the preset, Blend, Skin, Eyes, Hair, Body. Save the
      MetaHuman as **`<id>_mh`** (e.g. `joe_mh`).
- [ ] **2. Hair as cards.** For head hair, brows, moustache and beard, use the **cards** version of
      each groom (not strands). Note which groom presets you picked; they're named in the export.
- [ ] **3. Export settings:**
  - Rig: **Joints and Blend Shapes** (T1's Joints Only had no face shapes).
  - Face shapes: **at least the 52 ARKit shapes** (iPhone face capture), the full expression set if
    it's offered.
  - Textures: **4K (4096) for the head** (colour, normal, roughness/SRMF and cavity); the body can
    stay at 2K.
  - LODs: **LOD0** is the one used (the game makes its own lighter levels). Leave the others in if
    that's simpler.
  - Format: FBX, as T1's (`<name>_FullBody.FBX` with its textures, and the grooms' card FBXs with
    their atlases: `..._CardsAtlas_Attribute` and `..._CardsAtlas_Tangent`).
  - Keep `head.dna` and `body.dna` in it (unused for now, #2109 step 7).
- [ ] **4. Zip it:** the body export as **`<id>_mh.zip`** (FBX, textures, `ExportManifest.json`, the
      thumbnail) and the grooms as **`<id>_mh_hair.zip`** (the card FBXs and atlas PNGs).

## Into the Studio (in a browser, phone or PC)

- [ ] **5.** Go to `Kokanee25/saltcreek-characters` → **Releases** → **Draft a new release**.
- [ ] **6.** Tag: **`<id>-mh`** (e.g. `joe-mh`). Title: the person's name. Attach both zips.
- [ ] **7. Publish** (the Studio is private, so the release is private too).
- [ ] **8.** Tell the master chat: "**`<id>-mh` is up**" (several at once is fine: "joe-mh,
      barkeep-mh, kett-mh are up").

That's all of your part. The rest is a characters session's, with no paid calls:

## What the session does with it (not Sean)

1. The Studio: a card `cards/<id>_mh.yaml` and a spec `builds/<id>_mh/spec.yaml` copied from T1's,
   naming the release `<id>-mh`, its zips by their sha256 and his groom files (from the
   ExportManifest); then `tools/metahuman_to_game.sh <id>_mh` (build, fit, the skin path of #2108,
   his lighter levels). Nothing else in the route is per man.
2. A sheet for Sean (close, 3, 6, 10, 20 m in the game's render, beside T1), then **Sean's word**;
   then the build is frozen as **`frozen/<id>_mh/`** on the Studio's main (a GLB over 100 MB is split
   into `.part0/.part1`, as T1's is).
3. The game: `config/private_cast.json` `people` gets `"<id>": {"build": "<id>_mh"}` (Joe, the
   barkeep and Kett are named already); `tools/characters/fetch_private.sh --cast` lays him in. Until
   then he's T1 (a woman: her own model), so nothing breaks before his files are there.

## If something is wrong

- Creator won't give 4K, or the 52 shapes: export what it gives and say so in step 8; the session
  brings him in with what's there (2K maps, no face shapes) and #2109 adds the rest later.
- A zip over 2 GB: split it in two (GitHub's limit per file); name them `..._part1.zip`, `_part2.zip`.
