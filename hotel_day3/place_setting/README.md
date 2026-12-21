# Salt Creek Hotel · Supper cover

36 in the dining room. **0.6000 × 0.1440 × 0.3929 m** in X × Y × Z order. +Y up, +Z toward the guest. Centre of footprint at the support plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | PNGs |
| --- | ---: | ---: | --- |
| 0 | 2,952 | 6 | 3 × 1024² |

LOD0 only. One material. Albedo is sRGB. ORM is linear with red occlusion, green roughness and blue metallic. A linear OpenGL +Y normal supplies small relief. Wear uses colour and roughness.

## Parts and suggested kit

Use `place_setting` with `pbr:place_setting`. Grain axes are in parentheses.

`plate`, `tumbler`, `napkin`, `fork`, `knife`, `spoon`

Apply GlassProp separately to the ironstone plate and tumbler. The fork, knife and spoon stay solid. The napkin falls as cloth. Reuse this exact material for every cover. Only the tumbler uses fractional alpha. Check sorting with overlapping transparent tableware in the dining room.

## References and interpretation

The [Teller House nomination](https://npgallery.nps.gov/GetAsset/a22bf0f5-3ce7-4017-b438-c13404bd7926) and [Hotel de Paris nomination](https://npgallery.nps.gov/GetAsset/4d1b8c4c-bdc5-4d72-a6d6-ad70fe42f44c) give regional context. The [Florida Museum ironstone typology](https://www.floridamuseum.ufl.edu/typeceramics/type/ironstone-undecorated/) and [white ironstone plate guide through 1880](https://www.si.edu/object/white-ironstone-china-plate-identification-guide-1840-1880-ernie-and-bev-dieringer%3Asiris_sil_616401) inform the shallow white dish. [Wilcox trade catalogue, c. 1880, Smithsonian Libraries](https://www.si.edu/object/wilcox-silver-plate-cos-illustrated-catalogue-and-price-list-staple-goods-electro-gold-and-silver%3Asiris_sil_427329) lists plated spoons and forks.

The envelope follows the hotel brief. The 252 mm plate, faint glaze crazing, folded damask, restrained handle pattern, fork tines and pressed tumbler are original choices. Plating has thinned on the grips.

Period trade works and historic records are for visual and factual reference only. No source images, third-party art, fonts or logos are included. All mesh and texture work is original to Salt Creek.

Neutral Godot 4.7.2 previews frame the subject at 1, 3 and 10 m with adjusted focal length. Collision and game behaviour remain for integration.
