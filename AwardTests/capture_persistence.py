"""Run each Swift Testing process with private, process-lifetime synthetic stores."""
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shlex
import shutil
import subprocess
import sys
import time
import tempfile
import sqlite3
import uuid

os.umask(0o077)
work = Path(sys.argv[1])
runs = int(sys.argv[2])
args = sys.argv[3:]
root = Path("/private/tmp") / f"FitSync-Persistence-{os.getuid()}"
root.mkdir(mode=0o700, exist_ok=True)
if root.is_symlink() or root.stat().st_uid != os.getuid() or root.stat().st_mode & 0o077:
    sys.exit("Evidence directory must be owner-private")


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def output(*args):
    return subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, check=False).stdout.strip()


def relationship_inventory(stores):
    """Host diagnostic only. Read generated SQLite columns on a disposable copy."""
    results = {}
    with tempfile.TemporaryDirectory(dir=work) as scratch:
        for store in stores.glob("*/*.store"):
            key = str(store.relative_to(stores))
            copy = Path(scratch) / store.parent.name
            shutil.copytree(store.parent, copy, dirs_exist_ok=True)
            db = sqlite3.connect((copy / store.name).as_uri() + "?mode=ro", uri=True)
            try:
                columns = [row[1] for row in db.execute("pragma table_info(ZSESSIONEXERCISE)")
                           if re.fullmatch(r"ZSESSION|Z[0-9]+SESSIONEXERCISES", row[1])]
                if not columns:
                    continue
                fields = ",".join(columns)
                rows = db.execute(f"select Z_PK, hex(ZID), ZEXERCISE, {fields} from ZSESSIONEXERCISE")
                results[key] = dict(columns=["child", "uuid", "exercise", *columns], rows=rows.fetchall(),
                                    check=db.execute("pragma quick_check").fetchone()[0])
            except sqlite3.Error as error:
                results[key] = dict(error=str(error))
            finally:
                db.close()
    return results


def preserve(case, command, start, status):
    # swift test has waited for its test helper. The store directories are already
    # outside the disposable package. Never reopen or checkpoint the originals.
    log = (case / "run.log").read_text(errors="replace")
    pids = set(re.findall(r"STORE pid=(\d+)", log))
    metadata = dict(id=case.name, start=start, end=time.time(), status=status,
                    pids=sorted(pids), command=command, host=platform.platform(),
                    swift=output("swift", "--version"), xcode=output("xcodebuild", "-version"),
                    sdk=output("xcrun", "--sdk", "macosx", "--show-sdk-version"),
                    destination="macOS SwiftPM host, CloudKit off, synthetic fixtures",
                    graphCycles=os.getenv("FITSYNC_GRAPH_CYCLES", "1"),
                    reopenCycles=os.getenv("FITSYNC_REOPEN_CYCLES", "1"))
    (case / "execution.json").write_text(json.dumps(metadata, indent=2))
    (case / "reproduce.txt").write_text(shlex.join(["sh", "AwardTests/run-deletion.sh", *args]) +
        "\nVerify SHA256SUMS and use a separate analysis copy. Do not open original stores.\n")
    for name in ("Sources", "Tests"):
        shutil.copytree(work / name, case / name)
    for binary in (work / ".build").rglob("LibraryTests.xctest"):
        if binary.is_dir():
            shutil.copytree(binary, case / binary.name)
            exe = binary / "Contents/MacOS/LibraryTests"
            if exe.exists():
                (case / "symbols.txt").write_text(output("xcrun", "dwarfdump", "--uuid", str(exe)))
                subprocess.run(["xcrun", "dsymutil", str(exe), "-o", str(case / "LibraryTests.dSYM")],
                               check=False)
            break
    reports = Path.home() / "Library/Logs/DiagnosticReports"
    for report in reports.glob("swiftpm-testing-helper-*.ips"):
        if report.stat().st_mtime < start:
            continue
        try:
            crash = json.loads(report.read_text().split("\n", 1)[1])
            if str(crash.get("pid")) in pids and "LibraryTests" in str(crash.get("usedImages")):
                shutil.copyfile(report, case / report.name)
        except (OSError, ValueError, IndexError):
            continue
    inventory = {str(p.relative_to(case)): p.stat().st_size
                 for p in (case / "stores").rglob("*") if p.is_file()}
    (case / "inventory.json").write_text(json.dumps(inventory, indent=2))
    (case / "relationships.json").write_text(json.dumps(relationship_inventory(case / "stores"), indent=2))
    files = sorted(p for p in case.rglob("*") if p.is_file() and not p.is_symlink())
    (case / "SHA256SUMS").write_text("".join(f"{sha(p)}  {p.relative_to(case)}\n" for p in files))
    subprocess.run(["shasum", "-a", "256", "-c", "SHA256SUMS"], cwd=case,
                   stdout=subprocess.DEVNULL, check=True)


for run in range(1, runs + 1):
    if len(list(root.iterdir())) >= 8 or shutil.disk_usage(root).free < 3 * 1024**3:
        sys.exit("Capture limit reached. Preserve existing evidence and review space before testing.")
    case = root / str(uuid.uuid4())
    stores = case / "stores"
    stores.mkdir(parents=True)
    command = ["swift", "test", "--package-path", str(work), "--disable-sandbox",
               "--cache-path", str(work / "cache"), "--config-path", str(work / "config"),
               "--security-path", str(work / "security"), "--xunit-output", str(case / "tests.xml"), *args]
    print(f"Persistence run {run} of {runs} · {case}", flush=True)
    start = time.time()
    env = dict(os.environ, FITSYNC_CAPTURE_ROOT=str(stores), SWIFT_BACKTRACE="enable=yes,interactive=no")
    with (case / "run.log").open("wb") as log:
        process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
        for line in process.stdout:
            log.write(line)
            if not line.startswith(b"STORE "):
                sys.stdout.buffer.write(line)
        status = process.wait()
    if status:
        print(f"Stopped on failure. Private evidence at {case}", flush=True)
        preserve(case, command, start, status)
        sys.exit(1)
    # Only this successful process's new private directory is eligible for removal.
    shutil.rmtree(case)
