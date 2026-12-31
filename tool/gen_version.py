"""Write the app's version constant from pubspec.yaml.

`version:` in pubspec.yaml is the single source of truth for the app version.
This rewrites lib/core/constants/app_version.dart from it, and CI runs it before
every build so the number the app shows can never drift from the build it came
from. The generated file is committed with the current value so a plain local
build still compiles.
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PUBSPEC = os.path.join(ROOT, "pubspec.yaml")
OUT = os.path.join(ROOT, "lib", "core", "constants", "app_version.dart")

TEMPLATE = """// GENERATED - do not edit by hand.
//
// Written by tool/gen_version.py from the `version:` line in pubspec.yaml.
// CI regenerates this file before every build, so the number the app shows is
// always the version of the build it came from.
//
// pubspec.yaml is the single source of truth: change the version there.

const String kAppVersion = '{version}';
const int kAppBuildNumber = {build};
"""


def main():
    with open(PUBSPEC, encoding="utf-8") as handle:
        text = handle.read()
    match = re.search(r"^version:\s*([0-9A-Za-z.\-+]+)\s*$", text, re.MULTILINE)
    if not match:
        print("no version: line in pubspec.yaml, leaving app_version.dart alone")
        sys.exit(1)
    version, _, build = match.group(1).partition("+")
    build = build or "0"
    with open(OUT, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(TEMPLATE.format(version=version, build=build))
    print("app version: {0} (build {1})".format(version, build))


if __name__ == "__main__":
    main()
