# #1502: the cellar lit (lavapipe 960x540; then the GPU, `requests/render/out/undertaker-cellar-light-2/`, sheet_gpu.jpg, $0.05: the same picture)

renders/ the nine views and `ice_bin_night`, sheet.jpg, critic.md (the one blind round).

The four faults:
1. **Streaks on the ice room's flags:** the noon sun through the 4 mm joints of the floor's boards over the cellar (in the
   noon render, gone at 1 am). Fixed: `CellarSeal`, a shadow-only sheet in the boards, the hatch cut out.
2. **Hard seams:** a 1 m grid of flags, and `cellar/flag/NN` missed the stone finish's flag match, so each took a rubble
   arris up to 4.5 cm (V grooves). Fixed: courses (`cellar.courses`), 6 mm joints, the flags' 8 mm arris. The critic still
   sees the courses' long joints as straight lines and the wall's rubble on the floor: the floor's own material is #928's.
3. **Lamps lighting nothing / flat rooms:** the house's day fill (0.14, its windows' share) filled the cellar too. Fixed:
   `CellarAmbient`, the cellar's own probe at `light.cellar_fill` 0.035 day and night. The parlour's lamp moved to the yard
   wall by the coffin. Left: the coffin store reads dark (critic: "crushed to black") with the walls still a stand-in.
4. **Contact shadows:** the AO darkened only the fill, and the cellar's fill is low. RealLook `ssao_light_indoor` 0.4
   indoors; the ice room's lamp and the lantern shadowed.

Render CPU at Sean's (x0.65, lavapipe): parlour 3.20, coffins 2.15, embalming 2.59, ice 1.48, rack 1.75, lid 2.58,
ice_bin 1.35. Over 4.0 before this too: showroom_coffins 5.87 (main 6.52), embalming_shelves 8.00 (main 8.52).
