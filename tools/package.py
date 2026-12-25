"""Build a reproducible Plasma package from the current working tree."""
import hashlib
import json
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]


def build(output):
    metadata = ROOT / "metadata.json"
    version = json.loads(metadata.read_text())["KPlugin"]["Version"]
    output.mkdir(parents=True, exist_ok=True)
    package = output / f"plasma-island-{version}.plasmoid"
    files = [metadata, ROOT / "LICENSE"]
    for path in sorted((ROOT / "contents").rglob("*")):
        if path.is_file() and path.suffix in {".qml", ".xml", ".svg", ".png", ".py", ".sh"}:
            files.append(path)
    with ZipFile(package, "w") as archive:
        for path in files:
            entry = ZipInfo(path.relative_to(ROOT).as_posix())
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)
    digest = hashlib.sha256(package.read_bytes()).hexdigest()
    package.with_suffix(".plasmoid.sha256").write_text(f"{digest}  {package.name}\n")
    return package


if __name__ == "__main__":
    print(build(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist"))
