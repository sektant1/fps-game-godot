"""Run isolated Godot suites. Script errors do not always set Godot's exit code."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ERROR = re.compile(r"(?m)^(?:SCRIPT |SHADER )?ERROR:|ObjectDB instances leaked|ObjectDB instances were leaked")
ANSI = re.compile(r"\x1b\[[\d;]*m")


def run(executable, script):
    cmd = [executable, "--path", str(ROOT)]
    visual = script and script.parent.name == "visual"
    if visual:
        (ROOT / "build").mkdir(exist_ok=True)
        (ROOT / "build" / ".gdignore").touch()
        cmd.extend(["--audio-driver", "Dummy", "--resolution", "1280x720"])
    else:
        cmd.append("--headless")
    if script:
        fps = "30" if script.name == "handling.gd" else ("60" if visual else "120")
        cmd.extend(["--fixed-fps", fps, "--script", str(script)])
    else:
        cmd.append("--import")
    print(f"== {script.name if script else 'import'} ==", flush=True)
    try:
        result = subprocess.run(
            cmd, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            timeout=45 if script else 120, text=True, encoding="utf-8", errors="replace",
        )
    except subprocess.TimeoutExpired as exc:
        print((exc.stdout or b"").decode(errors="replace"))
        raise SystemExit(f"Godot timed out after {exc.timeout}s") from exc
    output = ANSI.sub("", result.stdout)
    failed = result.returncode or ERROR.search(output)
    if script or failed:
        print(output, end="")
    if failed:
        raise SystemExit(1)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("suite", choices=["import", "test", "benchmark", "visual", "handling"])
    parser.add_argument("--godot", default=os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4"))
    args = parser.parse_args()
    if not args.godot or not shutil.which(args.godot):
        sys.exit("Set GODOT to the Godot 4.7 executable.")
    if args.suite == "import":
        run(args.godot, None)
        return
    if args.suite == "handling":
        run(args.godot, ROOT / "tests/visual/handling.gd")
        return
    if args.suite == "visual":
        run(args.godot, ROOT / "tests/visual/capture.gd")
        return
    scripts = sorted((ROOT / "tests").glob("*.gd"))
    tests = [p for p in scripts if p.stem.endswith("_benchmark") == (args.suite == "benchmark")]
    if not tests:
        sys.exit("No tests found.")
    for test in tests:
        run(args.godot, test)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="dead-air-test-") as folder:
        os.environ["DEAD_AIR_TEST_DIR"] = folder
        main()
