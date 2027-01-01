#!/usr/bin/env bash
# Puts the Flutter version of this app on a GitHub runner. Change the version here when you upgrade.
set -euo pipefail
version=3.50.4
git clone --quiet --depth 1 --branch "$version" https://github.com/flutter/flutter.git "$RUNNER_TEMP/flutter"
echo "$RUNNER_TEMP/flutter/bin" >> "$GITHUB_PATH"
"$RUNNER_TEMP/flutter/bin/flutter" --version
