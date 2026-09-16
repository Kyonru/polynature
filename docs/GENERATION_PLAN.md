# Improving how assets are generated

Seven changes, ordered by what they give back for the work they take. Each phase stands on its own:
the kit keeps working if the ones after it are never done.

The techniques are all established ones; the point of this plan is which part of *this* kit each one
replaces, and how we will know it worked. Sources are listed at the end.

## Rules every phase has to respect

These are the constraints the kit already holds itself to, and the checks that enforce them.

- **An asset's shape may not depend on its detail.** Values that decide what an asset *is* have to be
  drawn from the rng before any loop whose count comes from `scaled()` or `activeDetail`. Enforced by
  `tests/detail.lua`, which builds at detail 0.5, 1 and 2 and compares each asset's centroid and
  principal axis.
- **The CPU and GPU have to agree.** `lighting.lua`'s `blend` and the `//COLOR_STYLE` splice in
  `shaders/material.glsl` are two implementations of one thing, checked against each other by
  "lighting matches the CPU" (currently 0.000% of pixels differ). Any change to one is a change to
  both, in the same commit.
- **A batch has to look like what it batches.** "batched scenes look the same" allows 5% of drawn
  pixels; we sit at 1.62%. Geometry changes can move this.
- **Every seed is a promise.** Changing the order or count of rng draws changes every existing asset.
  That is expected here, but it means each phase ends with a look at the gallery pages, not only at a
  green suite.

Run the checks with `love trees --test` (14 checks, about 9 seconds). Capture a page with
`TREES_PAGE=<n> TREES_VIEW=top TREES_CAPTURE=1 love trees`.

## Phase 1 — Hue-shifted tone in `shade()`

**The problem.** `lighting.lua` already lights well: lit faces lean towards warm `{1, 0.9, 0.62}`,
shaded faces take a cool `{0.26, 0.34, 0.66}` tint that keeps its brightness, and mid-tones get
`saturation = 0.28` back. That is hue-shifted shading, the thing that separates stylised colour from
flat colour.

`shade(color, amount)` in `nature.lua`, which every asset uses for facet-to-facet variation, does
something else:

```lua
local target = amount >= 0 and 1 or 0   -- pure white, or pure black
mix(color[1], target, strength)
```

Highlights wash out towards white and shadows towards grey, and because that mixed colour becomes the
facet's `base`, the washing happens *before* the good lighting runs. Every asset is affected: crystal
heads, bark bands, bush lobes, petals, moss.

**The change.** Give `shade` the same warm/cool treatment the renderer uses — ideally by calling
`Lighting.blend`, so there is one implementation of "this colour, lit by this much" rather than two.
Keep the `base`/`tone` fields it returns; `Lighting.toneFacet` and `Lighting.shape` depend on them.

**Watch for.** `shade` is called at build time, when a colour style may not be the one used at draw
time, so it cannot simply bake in the current style. Either blend with the rich constants always (the
tone is authored intent, not lighting), or keep the amount and let the shader apply it. Decide this
first; it shapes the rest of the phase.

**Done when.** The suite stays green, the GPU/CPU check still reports 0.000%, and the Overview,
Bushes, Flowers, Rocks and Minerals pages read as more colourful without any asset losing its form.

**Effort.** An afternoon. The largest visual return in the plan.

## Phase 2 — Golden-angle arrangement for anything radial

**The problem.** Radial placement is a wheel with jitter: `(index - 1) / count * tau + range(...)`.
It appears in `makeTopMineral` (crystals), the flower builders (petals), and the crown clumps in
`tree.lua`. At low counts the spokes are visible, and two assets with the same count rhyme with each
other.

**The change.** Use the golden angle: `angle = index * 2.39996` (137.507°), with `radius = c *
math.sqrt(index)` where the arrangement should fill a disc rather than a ring (Vogel's model). It
never repeats, and it stays even at any count.

**Where.** `makeTopMineral` first, since crystal clusters show it most; then petals, then crown
clumps.

**Done when.** Clusters of 3–7 crystals no longer read as spokes, and `tests/detail.lua` still
passes — the angle is drawn per index, so it stays ahead of the detail-dependent loops.

**Effort.** Two lines per site.

## Phase 3 — Bridson sampling for scatter

**The problem.** `scatter.lua` throws darts: about `area / room² × weight/total × 4` random points,
each tested against a spatial hash by `fits`. Most darts late in a pass are rejected, so density is
uneven and scenes keep visible holes; raising the dart count costs time without filling them.

**The change.** Bridson's algorithm gives the same minimum spacing in O(n), with no wasted darts: keep
an active list, and for each active point try `k` candidates in the annulus between r and 2r, keeping
the first that fits. `spacing` is already Poisson's r, and the existing spatial hash is the
acceleration grid Bridson wants, so `fits` can stay as the test.

`understory` (which lets small things sit closer to big ones) and `avoid`/`mask` stay exactly as they
are — they are all inside `fits`.

**Clumps.** The clump loop already is a Matérn cluster process: pick a parent, scatter children within
`clumpSpread`. Under Bridson it becomes seeding the active list from parent points, which is the same
idea with fewer retries.

**Tried, and put back.** Twice, and neither was worth keeping.

Capping each entry at its share of the ground truncates the sowing part way: it spreads outwards
from where it starts, so a count that runs out leaves everything it had not reached bare. Meadow,
swamp and crystal scenes came out with holes in them and 24% fewer assets (2,562 against 3,388).

Spending the weight on how far apart an entry stands instead, and sowing until there is nowhere
left, fills the area and lands on the same total (3,327). But the mix inside each biome moves a
long way: a forest from above lost more than half of what it had (192 assets down to 86) and a
swamp nearly half, while a desert nearly doubled, and evenly spaced pines read as a grid rather
than a wood. It also costs about half as much time again (the checks go from 6.5s to 9.7s), since
sowing to saturation does more work than throwing a fixed number of darts.

What the scatter has is dart throwing against a spatial hash, which is Mitchell's method, and its
weights, `understory` rule and clumps are all expressed through *rejection* rather than through a
radius. Bridson's is one radius per pass, so every one of those has to be re-expressed to keep a
biome looking like itself, and that is the real work here — not the sampling, which is a page of
code. Worth returning to only with a way to hold each biome's mix fixed while the distribution
changes underneath it, and with the per-biome asset counts above as the thing to beat.

## Phase 4 — Voronoi facets for stone

**The problem.** `makeRockPiece` cuts a hull by repeatedly splitting the largest region along a random
line. The cuts are uneven: some faces end as slivers, and the fan triangulation puts most corners on
the hull. That is why a mineral's low host rock had no high central face for moss to catch, and why
`addMoss` now has to measure a face against the tallest face of its own stone.

**The change.** Scatter seeds inside the hull, build their Voronoi cells, clip against the hull, and
run two or three **Lloyd relaxation** iterations so the cells become centroidal — round, similarly
sized, the pattern faceted-rock generators use and the same idea as Voronoi fracture in production
shatter tools.

Cheap version, if a full Voronoi is more than we want in the kit: jittered-grid seeds, then relax by
moving each seed to the centroid of the points nearest it.

**Also gets fixed.** Face heights become predictable, so `heightAt` and the moss threshold stop
fighting the cut pattern. `sectors` and `mergeChance` keep their meaning: seed count, and how much
relaxation merges neighbours.

**Done.** A stone's faces are now Voronoi cells around seeds spread through its outline, settled by
two rounds of Lloyd's relaxation.

It needed less new code than expected, because the outline is convex and `splitPolygon` is already
a half-plane clip: a cell is the outline clipped by the line halfway to each of the other seeds, and
stays convex, which is what the fan triangulation wanted anyway. What had to be added was an
area-weighted centroid (`polygonCenter` averages corners, which pulls towards wherever they bunch
up, and most of a stone's corners are on its outline) and a way to drop points into a convex polygon
evenly (`pointsIn`, one per triangle of the fan, picked by area).

Two rounds of relaxation look the same as three and cost less, and the whole thing costs no
measurable time: the checks run in 6.7s against 6.9s before. The Rocks page went from 1,540
triangles to 1,954, all of it faces that used to be slivers.

## Phase 5 — Domain warping for outlines

**The problem.** Outlines are circles with per-corner jitter: `radius * range(rng, 0.8, 1.08)`. They
read as circles with noise on them, because that is what they are. Moss patches are worse — a straight
inset of the face they sit on, so a patch is a smaller copy of its host triangle.

**The change.** Warp the domain before sampling the radius: `fbm(p + fbm(p))`, Quilez's technique.
Outlines get lobes and inlets at more than one scale, which is what makes a shape look grown rather
than perturbed. A small value-noise function is all the kit needs; it has no noise of its own today.

**Done, for lobes.** `makeLobe`, which every bush is built from in both views, now reads its
outline at an angle that is itself turned by a slower wave, with a finer wave on top. No noise
function was needed after all: two sine octaves through a warped angle give the two sizes of detail
that were missing, and the phases are drawn before anything whose count follows the detail.

**Moss patches: done, on the second try.** Warping the patch boundary in its own face's frame looked
better but failed `tests/detail.lua`, turning a rock pile 13 degrees at detail 2 against a limit of
about 11.5: a stone has many small faces at a high detail where it has a few large ones at a low
one, so a pattern read off the face lands somewhere else entirely when the detail moves.

Read off the stone instead — its bounds worked out once, and each corner's pull taken from where it
sits on the stone rather than on its face — the pattern belongs to the stone and carries across its
faces. That not only passes but *improves* the measure it broke, from 11 degrees to 5: the old
per-corner random inset was itself a source of detail sensitivity, which nothing had shown up
before.

One thing to know about how it looks: with a patch's corners now pulling in together rather than
independently, patch sizes vary more. The average is the same, so a stone carries as much moss, but
some patches are smaller than they were and some larger, where before every patch averaged out to
much the same size.

**Canopies: not attempted.** `canopyRadius` already carries a per-shape wave, and the ten shapes
are approved work; warping them is a change to the kit's centrepiece that wants its own pass.

## Phase 6 — Superformula silhouettes

**The problem.** Crown shapes are ten hand-tuned branches in `makeCanopy`, each with its own warp.
Adding an eleventh means writing another one.

**The change.** Gielis's superformula gives a family instead of a list:

```
r(φ) = ( |cos(mφ/4) / a|^n2 + |sin(mφ/4) / b|^n3 ) ^ (-1/n1)
```

`m` sets how many lobes, the exponents set full versus pinched. Named shapes become parameter sets,
and a seed can sample the space between them.

**Watch for.** The existing ten shapes are approved work. This phase is only worth doing if the named
shapes survive as presets that look like themselves; if they cannot be expressed, keep them and use
the formula only for new ones.

**Effort.** A day for the function, longer to re-tune the presets.

## Phase 7 — Space colonization for branching

**The problem.** Limbs, fern fronds and prickly-pear pads are placed by rules written per asset. They
are symmetrical in a way real branching is not, and each new branching asset is new code.

**The change.** Runions' space colonization: scatter attraction points in the volume the plant should
fill, grow branches towards them, remove points as they are reached. It breaks the symmetry L-systems
carry and fills a given silhouette, which suits a kit where the silhouette is the thing being
authored.

**Effort.** A project, not an afternoon. Worth it for trees and ferns; not for anything smaller.

## Colour, as a thread through several phases

Quilez's cosine palettes — `color(t) = a + b·cos(2π(c·t + d))` — give a whole coherent family from
four vectors.

**Done, for clusters.** `walk` takes a colour and a place along the cluster and returns the colour
beside it: the author's colour is the middle of the family rather than being replaced by it, which
matters because `color` is an option somebody sets and expects to see. It is a function of the
part's index, not of the rng, so nothing about the draw order or the detail moves.

The one thing worth knowing: a fixed step is wrong. Walking a pale quartz as far as a saturated
amethyst turns it into pastels, because the step is a large share of what colour it has. The step
now follows the colour's own chroma, and quartz stays quartz.

**Not worth doing for stone.** Rocks are grey, so chroma is near zero and the walk is near nothing.
The right colour work for stone is the `palette` option it already has.

**Still open:** the biome `colors` lists, which are hand-written and would become a palette each.
That changes every scene's colour, so it wants its own pass and its own before-and-afters.

## Where this stands

Done: 1 (hue-shifted tone), 2 (golden angle, kept at two of the five sites it was tried at), 4
(Voronoi facets), 5 for lobes and, on a second try, for moss patches, and the colour walk for
clusters.

Dropped, with the numbers written down above: 3 (Bridson sampling), twice.

Left: 6 and 7, and the biome colour lists.

Those three are a different size from everything above, and all three touch work that is already
approved, so none of them should be started as a side effect of something else. 6 replaces
`canopyRadius`, which means re-tuning ten crown shapes until each still looks like itself. 7 is a
project. The colour lists are hand-picked, and a hand-picked list of four colours is a fair fight
against a generated one, so that pass is as likely to end like phase 3 as like phase 4 — worth
trying, worth measuring, and worth putting back if it does not earn its place.

## What each phase taught, since it applies to the ones left

A phase is worth keeping only where it is visibly better, and several were not: the golden angle did
nothing for bushes and flowers and hurt ferns, Bridson hurt every biome, and both were put back
where they did not pay. Judge each site on its own before-and-after rather than the idea as a whole.

The checks catch what looking does not. The detail check caught moss patches moving with the detail,
which no capture would have shown, and improved when the cause was fixed properly. The GPU/CPU
parity check held every phase honest about lighting.

Measure the cost as well as the look. Bridson's cost showed up as half as much time again; Voronoi's
looked like double until it turned out to be noise from queued captures, and two runs put it at
parity.

## Sources

- Hue shifting: [Blue Canary](https://www.blue-canary.net/miniature-painting/painting-tips-and-guides/hue-shifting/),
  [Kuroonehalf](https://kuroonehalf.com/2022/08/07/hue-shifting-tutorial/),
  [Pixelorama docs](https://orama-interactive.github.io/Pixelorama-Docs/user_manual/shading/)
- Poisson-disk sampling: [Bridson, SIGGRAPH 2007](https://www.cs.ubc.ca/~rbridson/docs/bridson-siggraph07-poissondisk.pdf),
  [an improved version](https://extremelearning.com.au/an-improved-version-of-bridsons-algorithm-n-for-poisson-disc-sampling/)
- Voronoi and relaxation: [Lloyd's relaxation](https://www.jasondavies.com/lloyd/),
  [centroidal Voronoi tessellation](https://en.wikipedia.org/wiki/Centroidal_Voronoi_tessellation),
  [Voronoi shattering](https://www.joesfer.com/?p=60)
- Phyllotaxis: [the golden angle in phyllotaxis](https://www.nature.com/articles/srep15358)
- Silhouettes: [the superformula](https://en.wikipedia.org/wiki/Superformula)
- Colour and warping: [Quilez on palettes](https://iquilezles.org/articles/palettes/)
- Branching: [Runions et al., Modeling Trees with a Space Colonization Algorithm](https://algorithmicbotany.org/papers/colonization.egwnp2007.large.pdf),
  [2D experiments](https://jasonwebb.github.io/2d-space-colonization-experiments/)
