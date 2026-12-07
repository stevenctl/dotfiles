#!/usr/bin/env bash
# One-time, large downloads: Flutter (stable) into ~/flutter and the Android
# command-line SDK into ~/Android/Sdk. Not run by bootstrap.sh.
set -euo pipefail

[[ -d ~/flutter ]] || git clone --branch stable https://github.com/flutter/flutter.git ~/flutter

sdk="$HOME/Android/Sdk"
if [[ ! -x "$sdk/cmdline-tools/latest/bin/sdkmanager" ]]; then
  # The download URL carries a build number; find the current one on
  # https://developer.android.com/studio#command-line-tools-only
  : "${CMDLINE_TOOLS_URL:?set CMDLINE_TOOLS_URL to the commandlinetools-linux-*_latest.zip link}"
  tmp="$(mktemp -d)"
  curl -fL -o "$tmp/tools.zip" "$CMDLINE_TOOLS_URL"
  mkdir -p "$sdk/cmdline-tools"
  unzip -q "$tmp/tools.zip" -d "$tmp"
  mv "$tmp/cmdline-tools" "$sdk/cmdline-tools/latest"
  rm -rf "$tmp"
fi

export ANDROID_HOME="$sdk"
yes | "$sdk/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null
"$sdk/cmdline-tools/latest/bin/sdkmanager" "platform-tools" "platforms;android-36" "build-tools;36.0.0"
~/flutter/bin/flutter config --android-sdk "$sdk"
~/flutter/bin/flutter doctor
