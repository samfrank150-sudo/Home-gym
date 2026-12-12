"""Check the compiled app, not just the source project declaration."""
import plistlib
import sys
from pathlib import Path
info = plistlib.loads(Path(sys.argv[1]).read_bytes())
assert info.get("UIBackgroundModes") == ["bluetooth-central"], "Missing or unexpected background modes"
assert info.get("NSBluetoothAlwaysUsageDescription"), "Missing Bluetooth permission purpose"
print("Compiled app declares bluetooth-central; no audio/location keepalive modes.")
