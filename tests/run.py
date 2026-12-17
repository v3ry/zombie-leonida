from pathlib import Path
import subprocess, tempfile
root = Path(__file__).resolve().parents[1]
mock = (root / 'tests/mock.luau').read_text(encoding='utf8')
source = (root / 'scripts/zombie-leonida.luau').read_text(encoding='utf8')
assert mock.count('-- INSERT') == 1
with tempfile.TemporaryDirectory() as d:
    test = Path(d) / 'suite.luau'
    test.write_text(mock.replace('-- INSERT', source), encoding='utf8')
    subprocess.run(['luau', str(test)], check=True)
