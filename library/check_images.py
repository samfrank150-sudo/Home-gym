"""Verify each bundled exercise has a real, readable PNG position reference."""
import json
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[1]
library = json.loads((root / 'iOS/Resources/foundation-six-weeks.json').read_text(encoding='utf-8'))
pictures = root / 'iOS/Resources/ExerciseImages'
expected = {e['id'] for e in library['exercises']}
actual = {p.stem for p in pictures.glob('*.png')}
assert actual == expected, f'Picture IDs differ: missing={expected-actual}, extra={actual-expected}'
for id in sorted(expected):
    data = (pictures / f'{id}.png').read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', f'{id}: not a PNG'
    width, height = struct.unpack('>II', data[16:24])
    assert width >= 1000 and height >= 500, f'{id}: image too small'
    assert width >= height, f'{id}: expected side-by-side landscape positions'
print(f'All {len(expected)} exercises have full-resolution bundled pictures.')
