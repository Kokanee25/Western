# The face lab's first GPU sheet (#2140), 2026-12-21

The current look (#2108's, Sean's A on #2126), drawn twice with the same dials (`before`, `after`) to show the
lab gives the same frame run to run. `tools/characters/face_lab/face_lab.py gpu --name=face-lab-2140c
--runs="before:;after:"`: one RTX A4000 pod, 6.2 min, $0.018 (the try before it, face-lab-2140b, failed on its own:
the upload passed 20 minutes, $0.084).

- `sheet_hat_on.jpg`, `sheet_hat_off.jpg`: a row a light (overhead, bar_lamp, talk_fill, bounce, noon, afternoon),
  a column a framing (eye 0.5 m, face 0.85 m, talk 1.2 m, 3 m, 6 m), each tile before | after.
- `diff.txt`: each pair's difference (0-255, on the runner's 960-wide JPEGs): largest mean 0.49 (the eye close-up
  under the lamp, the first shot of a run), the rest under 0.05; largest single pixel 13.
- `index.json`: the run and each light as drawn (exposure, sun, each lamp's energy).

Not judged here (not this step's): the hung lamp lights only the bridge of his nose under the brim, his shaded skin
reads cold from the night sky's ambient (#2138's light); the hatless hair band (#2133); the brim's hard cut and the
chin holes (#2139). No glow blob on the GPU: that one is lavapipe's.
