import os
from pathlib import Path
import resource
import subprocess
import sys
import time
from triposr_prepare import repair_obj_outputs

runtime, image, output = map(Path, sys.argv[1:4])
resolution, threads = map(int, sys.argv[4:])
import psutil
available_memory = psutil.virtual_memory().available
texture_workspace = resolution * resolution * 4 * 32
minimum_memory = 1024 ** 3 + texture_workspace
if available_memory < minimum_memory:
    raise MemoryError(f"Texture bake at {resolution}px needs an estimated "
                      f"{minimum_memory / 1024**3:.2f} GiB free; "
                      f"WSL currently has {available_memory / 1024**3:.2f} GiB available")
env = os.environ | {
    "HF_HOME": str(runtime / "hf"),
    "HF_HUB_DISABLE_TELEMETRY": "1",
    "TORCH_HOME": str(runtime / "cache" / "torch"),
    "U2NET_HOME": str(runtime / "cache" / "u2net"),
    "TMPDIR": str(runtime / "tmp"),
    "CUDA_VISIBLE_DEVICES": "",
    "OMP_NUM_THREADS": str(threads),
    "MKL_NUM_THREADS": str(threads),
    "OPENBLAS_NUM_THREADS": str(threads),
}
command = [
    sys.executable, str(runtime / "source" / "run.py"), str(image),
    "--device", "cpu", "--output-dir", str(output), "--bake-texture",
    "--texture-resolution", str(resolution), "--chunk-size", "2048",
    "--model-save-format", "glb",
]
os.nice(10)
started = time.monotonic()
result = subprocess.run(command, env=env, check=False)
repaired = repair_obj_outputs(output) if result.returncode == 0 else []
stats = {
    "generator": "TripoSR",
    "device": "cpu",
    "texture_resolution_requested": resolution,
    "threads": threads,
    "elapsed_seconds": round(time.monotonic() - started, 3),
    "peak_rss_kib": resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss,
    "exit_code": result.returncode,
    "glb": [str(path.relative_to(output)) for path in output.rglob("*.glb")],
    "obj_repaired_for_blender": [str(path.relative_to(output)) for path in repaired],
}
(output / "performance.json").write_text(__import__("json").dumps(stats, indent=2) + "\n")
sys.exit(result.returncode)
