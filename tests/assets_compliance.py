# Vendored verbatim round154 from Godot Spike catalog
# addons/assets_compliance/assets_compliance.py (threed 91ef425).
# Dev tool only: tests/ is export-excluded, never ships.
#!/usr/bin/env python3
"""Assets compliance CLI mirror of assets_compliance.gd pure core.

Usage:
  assets_compliance.py CATALOG_ADDONS CONSUMER_ADDONS MANIFEST.json
      [--debt-threshold N] [--json]
Exit 1 on failure (unapproved game-only, duplicate class_name,
debt over threshold, junk manifest), 0 when compliant.
Missing-from-consumer is info only: the toolbox is bigger
than one game.
"""
import hashlib, json, pathlib, sys

STATUSES = ["identical", "diverged-approved", "diverged-debt",
            "game-only-approved", "game-only-unapproved",
            "missing-from-consumer"]
EXTS = {".gd", ".cfg", ".md"}

def walk(root):
    root = pathlib.Path(root)
    tree, classes = {}, {}
    if not root.is_dir():
        return tree, classes
    for addon in sorted(p for p in root.iterdir() if p.is_dir()):
        files = {}
        for f in sorted(addon.rglob("*")):
            if f.is_file() and f.suffix.lower() in EXTS:
                rel = str(f.relative_to(addon))
                files[rel] = hashlib.md5(f.read_bytes()).hexdigest()
                if f.suffix == ".gd":
                    for line in f.read_text(errors="ignore").splitlines():
                        t = line.strip()
                        if t.startswith("class_name "):
                            name = t[11:].strip().split(" ")[0]
                            classes.setdefault(name, []).append(
                                f"{addon.name}/{rel}")
                            break
        tree[addon.name] = files
    return tree, classes

def normalize_manifest(raw):
    out = {"catalog_commit": "", "addons": {}, "errors": []}
    if not isinstance(raw, dict):
        out["errors"].append("manifest is not a dictionary")
        return out
    out["catalog_commit"] = str(raw.get("catalog_commit", ""))
    addons = raw.get("addons", {})
    if not isinstance(addons, dict):
        out["errors"].append("manifest.addons is not a dictionary")
        return out
    for name, entry in addons.items():
        if not isinstance(entry, dict):
            out["errors"].append(f"manifest entry junk: {name}")
            continue
        status = str(entry.get("status", ""))
        if status not in ("identical", "diverged-approved",
                          "diverged-debt", "game-only"):
            out["errors"].append(f"manifest status junk: {name} {status}")
            continue
        out["addons"][str(name)] = {
            "status": status,
            "reason": str(entry.get("reason", "")),
            "vendored_from": str(entry.get("vendored_from", ""))}
    return out

def classify(catalog, consumer, manifest_raw, debt_threshold=0,
             catalog_classes=None, consumer_classes=None,
             ignore_files=("plugin.cfg", "plugin.gd", "README.md")):
    manifest = normalize_manifest(manifest_raw)
    entries = manifest["addons"]
    rows, counts = {}, {s: 0 for s in STATUSES}
    failures = [f"manifest: {e}" for e in manifest["errors"]]
    for addon in sorted(set(catalog) | set(consumer)):
        entry = entries.get(addon, {})
        mstatus, reason = entry.get("status", ""), entry.get("reason", "")
        row = {"addon": addon, "status": "", "reason": reason,
               "identical_files": 0, "diverged_files": 0,
               "consumer_only_files": [], "catalog_only_files": []}
        if addon in catalog and addon not in consumer:
            row["status"] = "missing-from-consumer"
        elif addon in consumer and addon not in catalog:
            if mstatus == "game-only" and reason:
                row["status"] = "game-only-approved"
            else:
                row["status"] = "game-only-unapproved"
                failures.append(f"game-only without waiver: {addon}")
            row["consumer_only_files"] = sorted(consumer[addon])
        else:
            cf, uf = catalog[addon], consumer[addon]
            for f in uf:
                if f in ignore_files:
                    continue
                if f not in cf:
                    row["consumer_only_files"].append(f)
                elif cf[f] == uf[f]:
                    row["identical_files"] += 1
                else:
                    row["diverged_files"] += 1
            row["catalog_only_files"] = [f for f in cf
                                         if f not in uf and f not in ignore_files]
            drift = (row["diverged_files"]
                     + len(row["consumer_only_files"])
                     + len(row["catalog_only_files"]))
            if drift == 0:
                row["status"] = "identical"
            elif mstatus == "diverged-approved" and reason:
                row["status"] = "diverged-approved"
            else:
                row["status"] = "diverged-debt"
        row["consumer_only_files"].sort()
        row["catalog_only_files"].sort()
        counts[row["status"]] += 1
        rows[addon] = row
    duplicates = []
    for cname, paths in (consumer_classes or {}).items():
        if len(paths) > 1:
            duplicates.append({"class_name": cname, "paths": paths,
                               "where": "consumer"})
        elif len(paths) == 1 and cname in (catalog_classes or {}):
            consumer_addon = paths[0].split("/")[0]
            kpaths = catalog_classes[cname]
            if not any(p.split("/")[0] == consumer_addon for p in kpaths):
                duplicates.append({"class_name": cname,
                                   "paths": paths + kpaths,
                                   "where": "consumer-vs-catalog"})
    failures += [f"duplicate class_name {d['class_name']}"
                 for d in duplicates]
    if debt_threshold >= 0 and counts["diverged-debt"] > debt_threshold:
        failures.append(f"diverged-debt {counts['diverged-debt']} "
                        f"over threshold {debt_threshold}")
    return {"rows": rows, "counts": counts, "failures": failures,
            "duplicates": duplicates,
            "catalog_commit": manifest["catalog_commit"],
            "ok": not failures}

def format_report(report):
    lines = ["assets compliance: " + ("OK" if report["ok"] else "FAIL")]
    lines += [f"  {s}: {report['counts'].get(s, 0)}" for s in STATUSES]
    for n in sorted(report["rows"]):
        r = report["rows"][n]
        if r["status"] in ("identical", "missing-from-consumer"):
            continue
        lines.append(
            f"  {r['status']} {n} diverged={r['diverged_files']} "
            f"consumer_only={len(r['consumer_only_files'])} "
            f"catalog_only={len(r['catalog_only_files'])} {r['reason']}")
    lines += [f"  FAIL {f}" for f in report["failures"]]
    return "\n".join(lines)

def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    threshold = 0
    for a in argv[1:]:
        if a.startswith("--debt-threshold="):
            threshold = int(a.split("=", 1)[1])
    if len(args) != 3:
        print(__doc__)
        return 2
    catalog, kclasses = walk(args[0])
    consumer, cclasses = walk(args[1])
    manifest = json.loads(pathlib.Path(args[2]).read_text())
    report = classify(catalog, consumer, manifest, threshold,
                      kclasses, cclasses)
    print(json.dumps(report, indent=1) if "--json" in argv
          else format_report(report))
    return 0 if report["ok"] else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv))
