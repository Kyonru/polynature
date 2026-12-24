---
icon: lucide/images
---

# Explore the gallery

![Gallery in vector and pixel modes](../gallery.gif)

Run the paged nature-kit example from the repository root. Its pages show an
overview, 24 variations each of trees, species, bushes, flowers, rocks, minerals and
undergrowth, trees at four ages, every biome as a scene, and one subject across 30 seeds:

```sh
love .
```

Controls:

Every setting below is also a button in the toolbar under the title: click it to step forward,
right-click to step back.

- `Left` / `Right`, `A` / `D`, or `Tab`: change showcase page
- `1`–`9` or the page tabs (Overview, Trees, Species, Bushes, Flowers, Rocks, Minerals,
  Undergrowth, Growth, Scenes, Seeds): jump directly to a page
- `Space` or `R`: generate another deterministic set
- Click an item: select it, and a panel on the right shows its seed, its triangle count and the
  settings its kind is built from — a mineral's crystals, moss, rubble and host rock, a bush's lobes
  and berries, a rock's stones and merge, and so on. Click a row to step it, right-click to step
  back; changed rows are marked, and what you change is kept per card while the gallery runs. Under
  the rows, `Reset this card` puts it back as the preset had it, and `Copy as Lua` writes the call
  that would build exactly what you are looking at, onto the clipboard and into a `.lua` file in the
  save directory. Click the item again to deselect. A tree is built from its species, so its
  settings are not offered here
- Hover over plants to push them aside; right-click the gallery to set off a burst
- `P`: step through vector rendering and the pixel sizes (2×, 3×, 4× and 6×), each drawn small and
  scaled back up with nearest-neighbour filtering; the wind's steps follow whichever size is chosen
- `W`: toggle animated canopy wind
- `[` / `]`: adjust wind strength
- `V`: cycle the subject of the Seeds page, which shows one species or preset across 30 seeds
- `C`: switch between rich (warm light, cool shade) and classic colour
- `T`: cycle the detail (0.25 to 2) and see the page's triangle count in the header
- `J`: cycle how much the page's assets are made of (`parts`, from half to double), on any page
  building something it reaches
- `L`: cycle the style of the kind a page shows — mound, spreading and upright for bushes; pointed,
  prism, diamond and mixed for minerals — where a page shows one kind that has styles. Both of these
  stay out of the toolbar on pages they have nothing to say about
- `O`: switch the surface between plain and facet outlines
- `B`: cycle post effects: none, outline, paint, paint and outline, dither, dither and outline,
  posterize
- `G`: cycle themes: none, spring, autumn, night, desert
- `H`: cycle shadows: none (the default), soft ground shadows, cast shadows
- `F`: switch between side view and top view
- `N`: cycle seasons (summer, autumn, late autumn, winter, spring, or a running year); `K`: snow
- `Y`: cycle the time of day (off, dawn, sunrise, noon, sunset, dusk, night, or a running day); `U`: occlusion
- `,` / `.`: turn the light around the scene; `-` / `=`: lower or raise it
- `S`: save a timestamped screenshot
- `E`: export the page's assets as a sprite sheet (PNG and JSON) to the save directory
- `Escape`: quit
