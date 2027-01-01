#!/usr/bin/env python3
"""Capture only the VenueOps native window against synthetic data (macOS)."""
import argparse
import subprocess
import tempfile
import time
from pathlib import Path

PROBE = """
import CoreGraphics
import Foundation
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0) as? [[String: Any]] ?? []
let pid = Int(CommandLine.arguments[1])!
for window in windows {
    if window["kCGWindowOwnerPID"] as? Int == pid,
       (window["kCGWindowName"] as? String ?? "").hasPrefix("VenueOps"),
       let id = window["kCGWindowNumber"] {
        print(id)
        break
    }
}
"""

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine")
    parser.add_argument("seeded_data", type=Path)
    parser.add_argument("acceptance_data", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    project = Path(__file__).resolve().parents[1] / "Project/VenueOps.4DProject"
    shots = [
        ("change-desk", args.seeded_data, "Change~VO-101~Light~140|LH1-Banquet|CH-101~Assessment only. The accepted room, headcount and contract are unchanged."),
        ("settlement-desk", args.acceptance_data, "Finance~VO-101~Dark~1~Reconciled close-out: the original contract remains available as revision 1."),
        ("venue-calendar", args.seeded_data, "Calendar~VO-10~Light~unused~The buffered room hold includes setup and strike time."),
    ]
    with tempfile.TemporaryDirectory(prefix="venue-window-") as scratch:
        probe = Path(scratch) / "window-id"
        subprocess.run(["swiftc", "-o", str(probe), "-"], input=PROBE, text=True, check=True)
        for name, source, state in shots:
            with subprocess.Popen([args.engine, "--project", str(project), "--data", str(source.resolve()),
                                   "--opening-mode", "interpreted", "--skip-onstartup", "--startup-method", "CaptureVenueOps",
                                   "--user-param", state]) as app:
                try:
                    for _ in range(40):
                        window = subprocess.check_output([str(probe), str(app.pid)], text=True).strip()
                        if window:
                            time.sleep(1)
                            target = args.output / (name + ".png")
                            subprocess.run(["screencapture", "-x", "-o", "-l" + window, str(target)], check=True)
                            print(target, flush=True)
                            break
                        if app.poll() is not None:
                            raise RuntimeError("4D exited before presenting the workspace")
                        time.sleep(0.5)
                    else:
                        raise RuntimeError("The VenueOps window did not appear")
                finally:
                    if app.poll() is None:
                        app.terminate()
                    app.wait(timeout=10)
