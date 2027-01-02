"""Bundle a Superhuman source tree and the existing WAV assets for VISE."""
import argparse
import json
from pathlib import Path
import re

MOTION = ("touch", "drive", "dodge", "perch", "flight", "sprint", "runview", "gears")


def validate(files):
    if len(files) > 256 or sum(map(len, files.values())) > 32 * 1024**2:
        raise ValueError("VISE package exceeds 256 files or 32 MiB")
    scripts = {k for k in files if k.endswith(".luau")}
    pending = [json.loads(files["vise.mod.json"])["entry"]]
    seen = set()
    while pending:
        path = pending.pop()
        if path in seen:
            continue
        seen.add(path)
        if path not in scripts or len(files[path]) > 262144:
            raise ValueError(f"Missing or oversized script: {path}")
        for module in re.findall(rb'require\("@/(\w+)"\)', files[path]):
            pending.append(f"scripts/lib/{module.decode()}.luau")
    if scripts != seen:
        raise ValueError(f"Unreferenced scripts: {scripts - seen}")
    audio = [k for k in files if k.endswith(".wav")]
    if len(audio) != 220 or len([k for k in audio if k.startswith("assets/soft/hl_")]) != 13:
        raise ValueError("Expected all 220 WAVs including the 13 voice clips")
    print(f"{len(files)} files, {len(scripts)} scripts, {len(audio)} sounds, "
          f"{sum(map(len, files.values()))} bytes")


def bundle(src, audio):
    files = {f.relative_to(src).as_posix(): f.read_bytes()
             for f in src.rglob("*.luau")}
    files["vise.mod.json"] = (src / "vise.mod.json").read_bytes()
    files["assets/controls.png"] = (src / "assets/controls.png").read_bytes()
    files.update({"assets/soft/" + f.name: f.read_bytes() for f in audio.glob("*.wav")})
    main = files["scripts/main.luau"]
    parts = [b"-- Movement modules bundled for the VISE package file limit.\nreturn {\n"]
    for name in MOTION:
        original = f'require("@/{name}")'.encode()
        if main.count(original) != 1:
            raise ValueError(f"Check import for {name}")
        body = files.pop(f"scripts/lib/{name}.luau")
        parts.extend([f"{name} = (function()\n".encode(), body, b"\nend)(),\n"])
        main = main.replace(original, f'require("@/motion").{name}'.encode())
    files["scripts/main.luau"] = main
    files["scripts/lib/motion.luau"] = b"".join(parts) + b"}\n"
    validate(files)
    return files


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("audio", type=Path, help="assets/soft from the complete release")
    parser.add_argument("output", type=Path, help="new control_powers folder outside the game")
    args = parser.parse_args()
    package = bundle(Path(__file__).resolve().parents[1] / "src", args.audio)
    args.output.mkdir(parents=True, exist_ok=False)
    for path, data in package.items():
        target = args.output / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
