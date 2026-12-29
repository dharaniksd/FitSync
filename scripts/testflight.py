"""Project versioning and signing checks for deploy-testflight.sh."""
import datetime
import json
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile

project = Path("FitSync.xcodeproj/project.pbxproj")
source = project.read_text()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


data = json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", str(project)]))
objects = data["objects"]
configurations = {}
for target_id in objects[data["rootObject"]]["targets"]:
    target = objects[target_id]
    if target.get("productType") in ("com.apple.product-type.application",
                                     "com.apple.product-type.app-extension"):
        for config_id in objects[target["buildConfigurationList"]]["buildConfigurations"]:
            configurations[config_id] = objects[config_id]["buildSettings"]


def settings(key, count=None):
    values = [config[key] for config in configurations.values() if key in config]
    require(values and (count is None or len(values) == count), f"Unexpected {key} settings")
    return set(values)


def unique(key, count=None):
    values = settings(key, count)
    require(len(values) == 1, f"Inconsistent {key} across configurations")
    return values.pop()


version = unique("MARKETING_VERSION", 6)
current = unique("CURRENT_PROJECT_VERSION", 6)
require(current.isdecimal(), "Expected an integer build number")
team = unique("DEVELOPMENT_TEAM")
identifiers = settings("PRODUCT_BUNDLE_IDENTIFIER", 6)
require(len(identifiers) == 3, "Expected iOS, Watch and widget identifiers")


def verify(root, build, distribution):
    apps = list(root.rglob("*.app")) + list(root.rglob("*.appex"))
    remaining = identifiers.copy()
    main = next(root.glob("*.app"))
    main_id = plistlib.loads((main / "Info.plist").read_bytes())["CFBundleIdentifier"]
    for app in apps:
        info = plistlib.loads((app / "Info.plist").read_bytes())
        bid = info["CFBundleIdentifier"]
        require(bid in remaining, f"Unexpected or duplicate bundle {bid}")
        remaining.remove(bid)
        require(info["CFBundleVersion"] == build and info["CFBundleShortVersionString"] == version,
                f"Version mismatch in {bid}")
        if app.parent.name == "Watch":
            require(info.get("WKCompanionAppBundleIdentifier") == main_id, "Wrong Watch companion")
        subprocess.run(["codesign", "--verify", "--strict", "--deep", app], check=True)
        profile = plistlib.loads(subprocess.check_output(
            ["security", "cms", "-D", "-i", app / "embedded.mobileprovision"]))
        signed = plistlib.loads(subprocess.check_output(
            ["codesign", "-d", "--entitlements", ":-", app]))
        require(profile["TeamIdentifier"] == [team] and
                signed["com.apple.developer.team-identifier"] == team and
                signed["application-identifier"] == profile["Entitlements"]["application-identifier"]
                == team + "." + bid, f"Signing mismatch in {bid}")
        now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
        require(profile["ExpirationDate"] > now, f"Expired profile in {bid}")
        if distribution:
            require(not signed.get("get-task-allow") and "ProvisionedDevices" not in profile
                    and not profile.get("ProvisionsAllDevices"), f"Wrong distribution profile in {bid}")
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(["codesign", "-d", "--extract-certificates=" + folder + "/cert", app],
                           check=True)
            cert = (Path(folder) / "cert0").read_bytes()
            require(cert in profile["DeveloperCertificates"], f"Certificate mismatch in {bid}")
            subprocess.run(["openssl", "x509", "-inform", "DER", "-checkend", "0", "-noout"],
                           input=cert, check=True)
        print("Verified", bid, version, build)
    require(not remaining, f"Missing bundles {remaining}")
    require(len(list(main.glob("Watch/*.app"))) == len(list(main.glob("PlugIns/*.appex"))) == 1,
            "Missing embedded Watch app or widget")


action, *args = sys.argv[1:]
if action == "prepare":
    for destination in ("export", "upload"):
        options = dict(method="app-store-connect", destination=destination, teamID=team,
                       signingStyle="automatic", manageAppVersionAndBuildNumber=False,
                       testFlightInternalTestingOnly=False, uploadSymbols=True)
        (Path(args[0]) / (destination + ".plist")).write_bytes(plistlib.dumps(options))
    print(version, int(current) + 1)
elif action == "increment":
    require(int(current) + 1 == int(args[0]), "Build changed during deployment")
    # Preserve Xcode's formatting and leave test targets at their own build number.
    updated = source
    for config_id in configurations:
        pattern = (rf"^([ \t]*{re.escape(config_id)}\b[^\n]* = \{{\n"
                   rf"(?:(?!^[ \t]*\}};).)*?CURRENT_PROJECT_VERSION = ){current};")
        updated, count = re.subn(pattern, lambda match: match[1] + args[0] + ";",
                                 updated, flags=re.M | re.S)
        require(count == 1, f"Unexpected build setting in {config_id}")
    with tempfile.NamedTemporaryFile(dir=project.parent, delete=False) as temp:
        temp.write(updated.encode())
    path = Path(temp.name)
    path.chmod(project.stat().st_mode)
    path.replace(project)
elif action == "verify":
    verify(Path(args[0]), args[1], args[2] == "distribution")
else:
    raise SystemExit("Unknown action")
