---
name: match-cut
description: >-
  Makes a match cut video: a fast run of different photos in which one shape (a circle by default)
  stays locked at the same position and size, so the eye reads one object changing skin. Collects
  the images from ten public domain libraries (Wikimedia Commons, Europeana, Internet Archive,
  Library of Congress, Smithsonian Open Access, Rijksmuseum, The Met, NYPL, NASA, National Gallery
  of Art), keeps only items the library marks public domain or CC0, finds the shape in each image,
  aligns them, and renders an MP4 with a credits file. Ships a Python script for search, detection,
  contact sheets and rendering. Use when the user asks for a match cut, a shape match cut, a
  "circles video", a rapid image montage where the subject stays in place, or a short video built
  from public domain or museum open access images.
---

# Match Cut

A match cut is a flipbook whose pages are different objects with the same outline: a sword guard,
a coin, a clock face, the moon, each on screen for a few frames, the circle never moving. The
effect is all alignment. The rim has to land on the same pixels every frame, so most of the work
is choosing images whose shape is clean and checking that the fit is right.

`$SKILL` is the directory containing this SKILL.md. `WORK` is any scratch directory.

| Command (`uv run $SKILL/scripts/matchcut.py …`) | What it does |
|--------|--------------|
| `search WORK --source S --q "words" [--limit 24] [--param k=v] [--hires]` | Queries one library, drops everything not marked public domain or CC0, downloads the rest, numbers them |
| `add WORK file… [--license "text"]` | Adds local images (the user's own, or ones whose license you checked yourself) |
| `detect WORK [--shape circle\|any] [--redo]` | Finds the shape in every image and writes overlay contact sheets to `WORK/sheets/` |
| `sheet WORK [--pick 3,7,12-15]` | Redraws the sheets, or one sheet of the picks in cut order |
| `fit WORK N --cx 0.5 --cy 0.48 --r 0.36` | Sets image N's circle by hand (fractions of width, height, width). `--clear` removes it |
| `render WORK --pick 3,7,12-15 [--duration 5] [--hold N] [--fps 30] [--size 1080x1080] [--fill 0.8] [--bg edge]` | Aligns the picks and writes `WORK/out/matchcut.mp4`, `average.jpg`, `frames.jpg`, `credits.md` |

`S` is one of `met` `commons` `nasa` `loc` `europeana` `ia` `rijks` `nga` `si` `nypl`. No `uv`?
`pip install opencv-python-headless numpy` and run it with `python3`. `ffmpeg` on PATH gives H.264.

## 1. Brief

Defaults when the user did not say: circle, 5 seconds, 1080×1080, 30 fps, no audio. Do not ask
about these. Ask only if there is no shape or theme at all.

## 2. Plan the subjects

List 6 to 10 object families that have the shape when photographed straight on. Museum
collections photograph small objects frontally on plain backdrops, which is exactly what aligns
well, so think in museum object names rather than scenes.

| Shape | Families that work |
|-------|--------------------|
| Circle | tsuba (sword guards), coins, medals, bronze mirrors, plates and dishes, roundels, clock and watch faces, compasses, astrolabes, shields, full moon, planets |
| Star | star tiles, orders and decorations, starfish, quilt blocks |
| Triangle | arrowheads, spearheads, pediments, pyramids |
| Oval | cameos, portrait miniatures, lockets, scarabs |
| Square / rectangle | tiles, textile fragments, book covers, playing cards |

## 3. Collect

Run one `search` per family per library and gather two to three times as many images as the cut
needs (see the frame math in step 5). Start with `met`, `si`, `rijks` and `nga`: object
photography, reliable licensing, no key. [references/libraries.md](references/libraries.md) has
what each library is good for, its query syntax, `--param` examples and which need a key.

```bash
uv run $SKILL/scripts/matchcut.py search work --source met --q "tsuba" --limit 20
uv run $SKILL/scripts/matchcut.py search work --source rijks --q x --param type=coin --limit 12
uv run $SKILL/scripts/matchcut.py search work --source nga --q "circular plate" --limit 12
```

**Public domain is a hard rule.** Use only what `search` kept: each source filters on the
library's own rights field. Do not add images from a web search or any other site to fill a gap.
If one library is rate limited or down, use the others. `nasa` and `loc` carry rights as prose, so
their filter is a heuristic: read the item page of any NASA or LoC image you use if the result is
going to be published.

## 4. Detect, then look

```bash
uv run $SKILL/scripts/matchcut.py detect work
```

Read every sheet in `work/sheets/` (they are images). Each tile shows the candidate number, the
fitted circle and a score: the share of the circle's rim that sits on an edge in the photo.
Green is 0.8 or more. The score ranks, it does not decide:

- An orange fit can be right (lobed or pierced objects score lower). If the drawn circle hugs the
  rim, use it.
- A green fit can be wrong: an inner ring instead of the outer rim, or one disc out of two.

Reject an image when the object is shot at an angle (an ellipse never matches a circle), is cut
off by the frame, is tiny in the frame, shares the frame with other objects, or sits on a busy
background. For a good image with a bad fit, set it by hand and check the redrawn tile:

```bash
uv run $SKILL/scripts/matchcut.py fit work 14 --cx 0.62 --cy 0.5 --r 0.27
```

**Other shapes.** `detect --shape any --redo` fits the circle that encloses the subject, which
lines up stars, triangles or anything else by center and size. It needs the subject isolated on a
plain backdrop and fully in frame, and it does not rotate, so pick images with the same
orientation (arrowheads all pointing up). When the subject fills the frame, use `fit`.

## 5. Sequence

The cut order is the order of `--pick`.

- **Pace.** 5 to 6 frames per image at 30 fps is the readable default: 25 to 30 images for
  5 seconds. 3 to 4 frames is the frantic version (40 to 50 images). More than 9 frames per image
  reads as a slideshow, and `render` says so.
- **Runs.** Group 3 to 6 images of one family (five tsuba, then five coins), and order the runs so
  neighbors differ in color or material. Random order looks like noise; runs look like intent.
- **Ends.** Open and close on the cleanest, highest contrast images.

Preview the order with `sheet work --pick …` before rendering.

## 6. Render and verify

```bash
uv run $SKILL/scripts/matchcut.py render work --pick 2,5,7,8,11-13,25-28,41-45 --duration 5
```

`--duration` is split evenly across the picks; `--hold N` fixes frames per image instead and lets
the length follow. `--size 1080x1920` for vertical. `--fill` is the shape's diameter as a share of
the short side. `--bg edge` extends each photo's own backdrop where the photo runs out; `black`,
`white` or `#rrggbb` gives a flat color.

Then read both proof images before calling it done:

- `work/out/average.jpg` is the mean of all frames. One sharp rim means the shapes coincide. A
  soft or doubled rim means some fits are off.
- `work/out/frames.jpg` is every aligned frame, numbered. Find the outlier (shape too big, too
  small, off center, or a wrong object), fix it with `fit` or drop it from `--pick`, render again.

## 7. Deliver

Give the user `matchcut.mp4` and `credits.md` (title, library, license and link for every image
used). Say how many images, from which libraries, and name any NASA or LoC items whose rights you
did not read on the item page.

## When it goes wrong

| Symptom | Fix |
|---------|-----|
| HTTP 429 from a library | It is rate limiting your IP. Use another source now. For Wikimedia, set `MATCHCUT_UA` to a User-Agent with contact details |
| `si` returns 429 at once | The shared `DEMO_KEY` is spent. Set `SI_API_KEY` (free, api.data.gov) |
| Many `no fit` tiles | Objects are too small in frame or not round. Search more specific object names |
| Fewer good images than needed | Add families or libraries, or shorten the cut. Do not pad with weak fits |
| Rim jitters in the video | Check `average.jpg`, then tighten the worst fits by hand |
