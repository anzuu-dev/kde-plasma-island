from collections import Counter
from pathlib import Path
import re
import tempfile
import unittest
import xml.etree.ElementTree as ET
from zipfile import ZipFile

from tools.package import build, ROOT


class ReleaseTests(unittest.TestCase):
    def test_configuration_coverage(self):
        schema = ET.parse(ROOT / "contents/config/main.xml")
        names = [e.attrib["name"] for e in schema.findall(".//{*}entry")]
        self.assertEqual(len(names), len(set(names)))
        pages = []
        for page in (ROOT / "contents/ui").glob("Config*.qml"):
            source = page.read_text()
            fields = re.findall(r"property\s+\w+\s+cfg_(\w+)", source)
            keys = re.search(r"keys:\s*\[([^\]]+)\]", source)
            self.assertIsNotNone(keys, page.name)
            self.assertCountEqual(fields, re.findall(r'"(\w+)"', keys[1]), page.name)
            pages.extend(fields)
        self.assertEqual(Counter(names), Counter(pages))

    def test_tokyo_night_defaults(self):
        schema = ET.parse(ROOT / "contents/config/main.xml")
        defaults = {e.attrib["name"]: e.findtext("{*}default")
                    for e in schema.findall(".//{*}group[@name='Appearance']/{*}entry")}
        expected = dict(themeMode="dark", pillBackground="#1a1b26", accentColor="#7aa2f7",
                        pillOpacity="0.96", pillBorderRadius="16", albumAccent="false",
                        surfaceGradient="true", surfaceBorder="true", surfaceShadow="true")
        for key, value in expected.items():
            self.assertEqual(defaults[key], value, key)

    def test_package(self):
        with tempfile.TemporaryDirectory() as tmp:
            package = build(Path(tmp))
            original = package.read_bytes()
            self.assertEqual(original, build(Path(tmp)).read_bytes())
            with ZipFile(package) as archive:
                self.assertIsNone(archive.testzip())
                files = {"LICENSE", "metadata.json"}
                for path in (ROOT / "contents").rglob("*"):
                    if path.is_file() and "__pycache__" not in path.parts and not path.name.startswith("."):
                        files.add(path.relative_to(ROOT).as_posix())
                self.assertCountEqual(archive.namelist(), files)
                for name in files:
                    self.assertEqual(archive.read(name), (ROOT / name).read_bytes())
