## Training the image model on our style (tools/style)

- **Training the image model on our style** (`tools/style/train_style.py`, People workflow input
  `style: train`, repo secret `FAL_KEY`, optional variable `FAL_TRAINER`): crops of every concept
  painting (squares of half its height, three rows across) and every picture in
  `docs/concept/style/` (Sean's; `captions.json` there for words), each captioned with the
  trigger `SLTCRK`, zipped, uploaded to fal's storage and trained as a style LoRA on fal
  (`fal-ai/flux-lora-fast-training`, `is_style`); the result's URLs go in
  `tools/style/style_lora.json` (the weights stay on fal). Trained on the live API 2026-10-02
  (People run 18); `--dry-run` cuts and zips only (`build/style_train/sheet.png` shows the crops).
  `tools/style/sample_style.py` (People workflow `style: sample`, `FAL_SAMPLER` default
  `fal-ai/flux-lora`) paints six set prompts with FLUX + the LoRA (`loras: [{path, scale}]`) into
  `docs/style_test/lora/` and a contact sheet beside the paintings. The old `style_test` input
  is now `style: photo`. Fitting the result to our skeleton and hitboxes in Blender is still to
  come; MakeHuman stays the fallback.
