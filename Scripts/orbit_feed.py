"""Build the LiveContainer source from the actual packaged app."""
import datetime
import json
from pathlib import Path
import plistlib
import re
import sys
import zipfile

repo = "Catsarepro21/blackbox-multi"
bundle = "com.blackboxmulti.BlackboxMulti"
root = f"https://raw.githubusercontent.com/{repo}"
source = f"{root}/orbit-feed/source.json"


def generate(path, revision, run):
    if not re.fullmatch("[0-9a-f]{40}", revision):
        raise ValueError("Expected an immutable artifact commit")
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError("Corrupt IPA")
        info = plistlib.loads(archive.read("Payload/BlackboxMulti.app/Info.plist"))
        archive.getinfo("Payload/BlackboxMulti.app/BlackboxMulti")
    version = f"1.1.{run}"
    if (info["CFBundleIdentifier"], info["CFBundleShortVersionString"],
            info["CFBundleVersion"], info["OrbitBuild"]) != (bundle, version, str(run), str(run)):
        raise ValueError("Unexpected Orbit bundle or version")
    url = f"{root}/{revision}/Orbit.ipa"
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    size = path.stat().st_size
    icon = "https://github.com/Catsarepro21.png"
    release = dict(version=version, buildVersion=str(run), date=stamp,
                   downloadURL=url, size=size, minOSVersion=info["MinimumOSVersion"])
    app = dict(name="Orbit", bundleIdentifier=bundle, developerName="Catsarepro21",
               localizedDescription="105 puzzles for one or two iPhones. Find clues in the map, your clock, a file or a second phone. Update both players before playing Together.",
               iconURL=icon, tintColor="61CDDF", versions=[release],
               version=version, versionDate=stamp, downloadURL=url, size=size)
    return dict(name="Orbit", identifier="com.blackboxmulti.orbit.source",
                sourceURL=source, iconURL=icon, apps=[app], news=[])


if __name__ == "__main__":
    print(json.dumps(generate(Path(sys.argv[1]), sys.argv[2], int(sys.argv[3])), indent=2))
