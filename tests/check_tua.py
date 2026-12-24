"""Check the project-supplied library with Tua and run a disposable built game."""

import argparse
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
DEMO = ROOT / "examples/tua"


def run(args, cwd, *, invalid=False):
    result = subprocess.run(args, cwd=cwd, text=True, capture_output=True, timeout=90)
    log = result.stdout + result.stderr
    if invalid:
        if result.returncode == 0 or "TL1100" not in log:
            raise RuntimeError("Expected a type error\n" + log)
    elif result.returncode:
        raise RuntimeError(log)
    else:
        print(log, end="")


def check_2d(project, tua, love):
    src = project / "src"
    shutil.copytree(ROOT / "polytrees", src / "polytrees")
    config = (DEMO / "tua.toml").read_text().split("[scene3d]")[0]
    (project / "tua.toml").write_text(config)
    main = src / "main.tua"
    main.write_text((ROOT / "tests/typed_2d.tua").read_text())
    run([tua, "fmt", "--check"], project)
    run([tua, "build"], project)
    out = project / "build"
    assert (out / "polytrees/shaders/material.glsl").is_file()
    assert not list(out.glob("tuascene3d*"))
    assert not list(out.rglob("*.d.luau"))
    game = project.parent / "game-2d"
    shutil.copytree(out, game)
    (game / "main.lua").rename(game / "flat.lua")
    shutil.copyfile(ROOT / "tests/run_2d.lua", game / "main.lua")
    run([love, str(game)], project)
    for bad in [
        'new({species = "pear"})',
        'newGrass({blades = "lots"})',
        'scatter({width = 30})',
        'newRenderer():setSeason("fall")',
    ]:
        main.write_text('local Trees = require("polytrees")\nTrees.' + bad + '\n')
        run([tua, "check"], project, invalid=True)


def check_guides(project, tua):
    """Use the actual code blocks so the checked examples cannot drift."""
    src = project / "src"
    shutil.copytree(ROOT / "polytrees", src / "polytrees")
    shutil.copytree(ROOT / "polytrees3d", src / "polytrees3d")
    shutil.copyfile(DEMO / "tua.toml", project / "tua.toml")

    def blocks(name):
        page = (ROOT / "docs/tua" / (name + ".md")).read_text()
        return re.findall(r"```lua\n(.*?)```", page, flags=re.S)

    scene, grove, converted = blocks("meshes")
    (src / "main.tua").write_text(scene)
    (src / "grove.tua").write_text(grove)
    (src / "converted.tua").write_text(converted)
    (src / "terrain.tua").write_text(blocks("terrain")[0])
    cards = blocks("billboards")
    imports = 'local Trees = require("polytrees")\nlocal Nature = require("polytrees3d")\n'
    with_cards = scene.replace("local world =", cards[0] + cards[2] + "local world =")
    (src / "cards.tua").write_text(with_cards.replace('world:draw(camera, "solid")', cards[1]))
    run([tua, "check"], project)
    for bad in [
        'newTree({species = "pear"})',
        'newRock({height = "small"})',
        'batch({{kind = "pine", position = {x = 0, y = 0, z = 0}}})',
        'scatter({width = 1, height = 1})',
        'mesh(Trees.new(), {pixelsPerUnit = "large"})',
        'billboard(Trees.scatter({width = 100, height = 100}))',
    ]:
        (src / "bad.tua").write_text(imports + "Nature." + bad + "\n")
        run([tua, "check"], project, invalid=True)


def check_declarations():
    contract = (ROOT / "polytrees/init.d.luau").read_text()
    for module, owner, prefix in [
        ("init", "Library", "PolyTrees."),
        ("renderer", "Renderer", "Renderer:"),
        ("sheet", "Sheet", "Sheet:"),
        ("post", "Post", "Post:"),
    ]:
        runtime = (ROOT / "polytrees" / (module + ".lua")).read_text()
        functions = set(re.findall(r"^function " + re.escape(prefix) + r"(\w+)\(", runtime, re.M))
        record = contract.split("export type " + owner + " = {")[1].split("\n}")[0]
        declared = set(re.findall(r"^  (\w+): \(", record, re.M))
        assert functions == declared, (module, functions ^ declared)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--capture", action="store_true")
    parser.add_argument("--love", default="love")
    parser.add_argument("--tua", default="tua")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        game = root / "game"
        shutil.copytree(DEMO / "build", game)
        if args.capture:
            (game / "main.lua").rename(game / "demo.lua")
            shutil.copyfile(ROOT / "tests/capture.lua", game / "main.lua")
            run([args.love, str(game)], ROOT)
            for name in ("island.png", "orbit.png", "pines.png"):
                shutil.copyfile(game / name, ROOT / "docs" / name)
        else:
            check_declarations()
            check_guides(root / "guides", args.tua)
            check_2d(root / "flat", args.tua, args.love)
            shutil.copyfile(ROOT / "tests/native.lua", game / "native_checks.lua")
            shutil.copyfile(ROOT / "tests/scene3d.lua", game / "main.lua")
            run([args.love, str(game)], ROOT)


if __name__ == "__main__":
    main()
