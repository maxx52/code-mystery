"""Run a single local Stable Fast 3D inference and record resource use."""

import json
from io import BytesIO
import fcntl
import os
from pathlib import Path
import resource
import struct
import subprocess
import sys
import time


def glb_summary(path, output):
    from PIL import Image

    with path.open("rb") as stream:
        magic, version, length, size, kind = struct.unpack("<4sIII4s", stream.read(20))
        if (magic, version, length, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
            raise ValueError(f"Invalid GLB: {path}")
        model = json.loads(stream.read(size))
        _, kind = struct.unpack("<I4s", stream.read(8))
        if kind != b"BIN\0":
            raise ValueError(f"Missing GLB binary chunk: {path}")
        binary_start = stream.tell()
        textures = []
        for item in model.get("images", []):
            view = model["bufferViews"][item["bufferView"]]
            stream.seek(binary_start + view.get("byteOffset", 0))
            with Image.open(BytesIO(stream.read(view["byteLength"]))) as image:
                textures.append({"width": image.width, "height": image.height})
    accessors = model["accessors"]
    triangles = 0
    for mesh in model["meshes"]:
        for primitive in mesh["primitives"]:
            if primitive.get("mode", 4) == 4:
                index = primitive.get("indices", primitive["attributes"]["POSITION"])
                triangles += accessors[index]["count"] // 3
    return {"path": str(path.relative_to(output)), "bytes": length,
            "triangles": triangles, "embedded_images": textures}


def generate(runtime, image, output, resolution, threads):
    config = runtime / "weights" / "config.yaml"
    weights = runtime / "weights" / "model.safetensors"
    if not config.is_file() or not weights.is_file():
        sys.exit(f"Stable Fast 3D weights are required at {weights.parent}")
    env = os.environ | {
        "HF_HOME": str(runtime / "hf"),
        "HF_HUB_DISABLE_TELEMETRY": "1",
        "XDG_CACHE_HOME": str(runtime / "cache"),
        "TORCH_HOME": str(runtime / "cache" / "torch"),
        "TMPDIR": str(runtime / "tmp"),
        "U2NET_HOME": str(runtime / "cache" / "u2net"),
        "SF3D_USE_CPU": "1",
        "CUDA_VISIBLE_DEVICES": "",
        "OMP_NUM_THREADS": str(threads),
        "MKL_NUM_THREADS": str(threads),
        "OPENBLAS_NUM_THREADS": str(threads),
    }
    cmd = [
        sys.executable, "run.py", str(image), "--output-dir", str(output),
        "--texture-resolution", str(resolution), "--pretrained-model", str(weights.parent),
        "--device", "cpu",
    ]
    os.nice(10)
    started = time.monotonic()
    result = subprocess.run(cmd, cwd=runtime / "source", env=env, check=False)
    stats = {
        "device": "cpu",
        "texture_resolution_requested": resolution,
        "threads": threads,
        "elapsed_seconds": round(time.monotonic() - started, 3),
        "peak_rss_kib": resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss,
        "exit_code": result.returncode,
        "glb": [glb_summary(path, output) for path in output.rglob("*.glb")]
        if result.returncode == 0 else [],
    }
    (output / "performance.json").write_text(json.dumps(stats, indent=2) + "\n", encoding="utf-8")
    return 0 if result.returncode == 0 else 1


if __name__ == "__main__":
    runtime, image, output = map(Path, sys.argv[1:4])
    resolution, threads = map(int, sys.argv[4:])
    with (runtime / "generation.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            sys.exit("Another Stable Fast 3D generation is already running.")
        sys.exit(generate(runtime, image, output, resolution, threads))
