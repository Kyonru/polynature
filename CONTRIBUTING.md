# Contributing to Polynature

Start with a small reproducible example. For visual reports, include your LÖVE version,
the asset constructor, options, seed, camera or view, and a screenshot. For Tua issues
include `tua --version` and the relevant section of `tua.toml`.

## Local checks

Use LÖVE 11.5. The native tests create a graphics window and exit automatically.
On macOS you can pass `LOVE=/Applications/love.app/Contents/MacOS/love` to Make.

| Command | Purpose |
| --- | --- |
| `make test` | Run the 2D generator and renderer suite |
| `make prepare` | Copy both local packages into the example for editor use |
| `make run` | Format-check, type-check, build and open the Tua demo |
| `make test-tua` | Check 2D packaging, invalid inputs, mesh geometry and billboard rendering with Python 3, Tua and LÖVE |
| `make capture` | Regenerate the two 3D screenshots with the compiled game |
| `make docs` | Build the Zensical site locally |

Edit the root `polytrees/` and `polytrees3d/` directories. The copies under
`examples/tua/src/` are disposable. After `make prepare`, run `tua fmt` and
`tua fmt --check` from `examples/tua`. Copy formatted declarations back to their
source directories if you edited them. Keep Lua compatible with LuaJIT.

## Documentation

Install Zensical in a virtual environment with `python3 -m pip install zensical`.
Run `zensical serve` from the repository root to preview the guides.
Update the matching declaration, tests, examples and reference when changing the API.
Keep existing seeds reproducible unless the change explicitly targets generation.

## Pull requests

Explain the behavior change, list the checks you ran and include before and after
images for rendering changes. Keep unrelated formatting separate. Submit only work
you can contribute under the [MIT license](LICENSE).
