"""Master regression runner for DHARMAYUDHA Phase 0.4."""
import json, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / "Build" / "RegressionReport.json"
MD = ROOT / "TEST_REPORT.md"

def run(name, cmd):
    t = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True)
    return {"name": name, "returncode": r.returncode, "seconds": round(time.time()-t,2),
            "stdout": r.stdout[-2000:], "stderr": r.stderr[-2000:]}

results = []
results.append(run("prepare_fighters", [sys.executable, str(ROOT/"Scripts"/"prepare_fighters.py")]))
results.append(run("verify_content", [sys.executable, str(ROOT/"Scripts"/"verify_content.py")]))

passed = sum(1 for r in results if r["returncode"] == 0)
report = {"total": len(results), "passed": passed, "failed": len(results)-passed, "results": results}
REPORT.parent.mkdir(parents=True, exist_ok=True)
REPORT.write_text(json.dumps(report, indent=2))
lines = ["# Phase 0.4 Regression Report", "", f"Passed {passed}/{len(results)}", ""]
for r in results:
    lines.append(f"- {r['name']}: {'PASS' if r['returncode']==0 else 'FAIL'} ({r['seconds']}s)")
MD.write_text("\n".join(lines)+"\n")
print(json.dumps({"passed": passed, "total": len(results)}, indent=2))
sys.exit(0 if passed == len(results) else 1)
PY