"""Puts the styles, kits and guide into src/embedded.blood, so that the program is one file."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
files = sorted(ROOT.glob("styles/*.platelet")) + sorted(ROOT.glob("kits/*.platelet")) + sorted(ROOT.glob("docs/guide.md"))
out = ["/// Made by tools/embed.py from styles/, kits/ and docs/guide.md. Don't change it by hand.", "namespace platelet", "", "pub struct Built { name: str, text: str }", ""]
for i, path in enumerate(files):
    text = path.read_text()
    assert '"##' not in text, path
    out.append(f'const BUILT_{i}: str = r##"{text}"##')
out += ["", "pub fn built_in() -> Vec<Built> {", "    ["]
for i, path in enumerate(files):
    out.append(f'        Built {{ name: "{path.parent.name}/{path.stem}", text: BUILT_{i} }},')
out += ["    ]", "}", ""]
(ROOT / "src/embedded.blood").write_text("\n".join(out))
print(f"{len(files)} files")
