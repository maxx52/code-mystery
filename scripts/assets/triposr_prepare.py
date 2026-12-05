"""Repair the OBJ written under a .glb suffix by TripoSR's xatlas exporter."""
from pathlib import Path


def repair_obj_outputs(output: Path) -> list[Path]:
    repaired = []
    for mislabeled in output.rglob("mesh.glb"):
        with mislabeled.open("rb") as stream:
            signature = stream.read(4)
        if signature == b"glTF":
            continue
        obj_path = mislabeled.with_suffix(".obj")
        content = mislabeled.read_text(encoding="utf-8")
        obj_path.write_text("mtllib mesh.mtl\nusemtl triposr_baked\n" + content,
                            encoding="utf-8")
        mislabeled.unlink()
        obj_path.with_suffix(".mtl").write_text(
            "newmtl triposr_baked\nKd 1.0 1.0 1.0\n"
            "Ka 1.0 1.0 1.0\nKs 0.0 0.0 0.0\n"
            "d 1.0\nillum 1\nmap_Kd texture.png\n",
            encoding="utf-8")
        repaired.append(obj_path)
    return repaired


if __name__ == "__main__":
    import sys

    paths = repair_obj_outputs(Path(sys.argv[1]))
    for path in paths:
        print(path)
