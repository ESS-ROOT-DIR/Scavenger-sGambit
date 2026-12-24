#!/usr/bin/env python3
"""Compliance gate round154: manifest truth without the catalog,
checker truth with it.

Default: docs/COMPLIANCE_MANIFEST.json must classify every
addons/ dir exactly once, game-only entries need waiver
reasons, diverged-debt must not exceed the ratchet in
tests/compliance_debt.txt (may only fall), and no duplicate
class_name may exist inside the consumer tree.

--catalog DIR: also run the vendored checker against the real
catalog with --debt-threshold=<ratchet>. The round154 known
red, duplicate UiScale consumer-vs-catalog, resolved round159
by the atomic leaf+shim adoption slice, gate never weakened.

--self-test: synthetic positive controls. Debt above threshold
fails, debt at threshold passes, unwaivered game-only fails,
duplicate class_name fails. A gate never seen to fail proves
nothing.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, "docs", "COMPLIANCE_MANIFEST.json")
RATCHET = os.path.join(ROOT, "tests", "compliance_debt.txt")
CHECKER = os.path.join(ROOT, "tests", "assets_compliance.py")
STATUSES = {"identical", "diverged-approved", "diverged-debt",
            "game-only"}


def threshold():
    for line in open(RATCHET):
        line = line.strip()
        if line and not line.startswith("#"):
            return int(line)
    raise ValueError("no threshold in compliance_debt.txt")


def self_check(root=ROOT, manifest_path=MANIFEST, limit=None):
    problems = []
    manifest = json.load(open(manifest_path))
    entries = manifest.get("addons", {})
    addons_dir = os.path.join(root, "addons")
    on_disk = sorted(d for d in os.listdir(addons_dir)
                       if os.path.isdir(os.path.join(addons_dir, d)))
    for name in on_disk:
        if name not in entries:
            problems.append("unclassified addon: " + name)
    for name, entry in sorted(entries.items()):
        if name not in on_disk:
            problems.append("manifest entry not on disk: " + name)
        if entry.get("status") not in STATUSES:
            problems.append("junk status %s: %s"
                            % (name, entry.get("status")))
        if entry.get("status") == "game-only" \
                and not str(entry.get("reason", "")).strip():
            problems.append("game-only without waiver: " + name)
    debt = sum(1 for e in entries.values()
               if e.get("status") == "diverged-debt")
    limit = threshold() if limit is None else limit
    if debt > limit:
        problems.append("diverged-debt %d over threshold %d"
                        % (debt, limit))
    seen = {}
    for dirpath, _dirs, files in os.walk(addons_dir):
        for f in files:
            if f.endswith(".gd"):
                text = open(os.path.join(dirpath, f),
                            errors="ignore").read()
                m = re.search(r"^class_name\s+(\w+)", text, re.M)
                if m:
                    rel = os.path.relpath(
                        os.path.join(dirpath, f), addons_dir)
                    if m.group(1) in seen:
                        problems.append(
                            "duplicate class_name %s: %s, %s"
                            % (m.group(1), seen[m.group(1)], rel))
                    seen[m.group(1)] = rel
    return problems, debt, len(on_disk)


def run_checker(catalog, consumer, manifest, limit):
    proc = subprocess.run(
        [sys.executable, CHECKER, catalog, consumer, manifest,
         "--debt-threshold=%d" % limit, "--json"],
        capture_output=True, text=True)
    try:
        report = json.loads(proc.stdout)
    except ValueError:
        return proc.returncode, {"failures": [proc.stdout,
                                             proc.stderr]}
    return proc.returncode, report


def self_test():
    bad = 0

    def control(name, want_ok, got_ok):
        nonlocal bad
        print("control %s: want %s got %s"
              % (name, "green" if want_ok else "RED",
                 "green" if got_ok else "RED"))
        if want_ok != got_ok:
            bad += 1

    with tempfile.TemporaryDirectory() as tmp:
        catalog = os.path.join(tmp, "catalog")
        consumer = os.path.join(tmp, "consumer")
        for side in (catalog, consumer):
            for addon in ("alpha", "beta"):
                os.makedirs(os.path.join(side, addon))
                open(os.path.join(side, addon, addon + ".gd"),
                     "w").write("extends RefCounted\n")
        # Consumer drifts both shared addons: debt 2.
        for addon in ("alpha", "beta"):
            open(os.path.join(consumer, addon, addon + ".gd"),
                 "w").write("extends RefCounted\n# drift\n")
        manifest = os.path.join(tmp, "manifest.json")
        json.dump({"catalog_commit": "synthetic", "addons": {
            "alpha": {"status": "diverged-debt", "reason": "x"},
            "beta": {"status": "diverged-debt", "reason": "x"},
        }}, open(manifest, "w"))
        code, _ = run_checker(catalog, consumer, manifest, 1)
        control("debt-over-threshold", False, code == 0)
        code, _ = run_checker(catalog, consumer, manifest, 2)
        control("debt-at-threshold", True, code == 0)
        # Unwaivered game-only addon fails at any threshold.
        os.makedirs(os.path.join(consumer, "gamma"))
        open(os.path.join(consumer, "gamma", "gamma.gd"),
             "w").write("extends RefCounted\n")
        code, _ = run_checker(catalog, consumer, manifest, 99)
        control("unwaivered-game-only", False, code == 0)
        # Duplicate class_name inside consumer fails self-check.
        root = os.path.join(tmp, "root")
        for addon in ("one", "two"):
            os.makedirs(os.path.join(root, "addons", addon))
            open(os.path.join(root, "addons", addon, "x.gd"),
                 "w").write("class_name SameName\n")
        dup_manifest = os.path.join(tmp, "dup.json")
        json.dump({"addons": {
            "one": {"status": "identical", "reason": "x"},
            "two": {"status": "identical", "reason": "x"},
        }}, open(dup_manifest, "w"))
        problems, _debt, _n = self_check(root, dup_manifest, 99)
        control("duplicate-class", False, not problems)
    print("compliance gate self-test: %s"
          % ("all controls called right" if bad == 0
             else "%d CONTROL FAILURES" % bad))
    return 1 if bad else 0


def main(argv):
    if "--self-test" in argv:
        return self_test()
    problems, debt, total = self_check()
    print("compliance manifest: %d addons classified, "
          "diverged-debt %d, threshold %d"
          % (total, debt, threshold()))
    for p in problems:
        print("FAIL " + p)
    if problems:
        return 1
    if "--catalog" in argv:
        catalog = argv[argv.index("--catalog") + 1]
        code, report = run_checker(
            catalog, os.path.join(ROOT, "addons"), MANIFEST,
            threshold())
        print("checker counts:", report.get("counts"))
        for f in report.get("failures", []):
            print("FAIL " + str(f))
        return code
    print("compliance gate GREEN")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
