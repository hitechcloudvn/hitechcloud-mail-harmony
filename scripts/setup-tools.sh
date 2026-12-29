#!/usr/bin/env bash
# Gets what builds the app without DevEco Studio, into .tools/ (ignored by git): the public
# OpenHarmony 6.0 SDK (2.5 GB to download, about 5 GB on disk) and Huawei's hvigor.
# Linux on x86_64. Needs curl, unzip, openssl and Node 22.
set -euo pipefail
cd "$(dirname "$0")/.."

URL=https://repo.huaweicloud.com/openharmony/os/6.0-Release/ohos-sdk-windows_linux-public.tar.gz
SHA256=a315834ac133625efc912bd078f3e2b2550868d04aef1b5aa4f9679c8b3c9d8e
API=20
SDK="$PWD/.tools/sdk/$API"

if [ ! -f "$SDK/.complete" ]; then
  work="$PWD/.tools/download"
  rm -rf "$SDK" "$work"
  mkdir -p "$SDK" "$work"
  echo "Downloading the OpenHarmony SDK"
  curl -fsSL --retry 5 --retry-all-errors -o "$work/sdk.tar.gz" "$URL"
  echo "$SHA256  $work/sdk.tar.gz" | sha256sum -c -
  tar -xzf "$work/sdk.tar.gz" -C "$work" linux
  for part in "$work"/linux/*.zip; do
    unzip -q "$part" -d "$SDK"
  done
  rm -rf "$work"
  touch "$SDK/.complete"
fi

# hvigor's packages bring their own dependencies along: unpacked as npm would, nothing run.
HVIGOR_VERSION=6.26.24
hvigor_package() { # name, sha512 in base64 as npm gives it
  local to="$PWD/.tools/hvigor/node_modules/@ohos/$1" file
  [ "$(cat "$to/.version" 2>/dev/null)" = "$HVIGOR_VERSION" ] && return
  file="$(mktemp)"
  curl -fsSL --retry 5 --retry-all-errors -o "$file" "https://repo.harmonyos.com/npm/@ohos/$1/-/@ohos/$1-$HVIGOR_VERSION.tgz"
  [ "$(openssl dgst -sha512 -binary "$file" | base64 -w0)" = "$2" ] || { echo "error: $1 is not the file expected" >&2; exit 1; }
  rm -rf "$to"
  mkdir -p "$to"
  tar -xzf "$file" -C "$to" --strip-components=1
  rm "$file"
  echo "$HVIGOR_VERSION" > "$to/.version"
}
hvigor_package hvigor +kHB80Yg2Y/7TRUTuJ1NGaNBczzp5CjwffT75FO1rR/HHsq8lg08ReZ/COjJudK56TlRwi3/UiKeSxTNUH8YlA==
hvigor_package hvigor-ohos-plugin aavLe/T0wO+lvei4v5MbhhpoxwPCuqVthEnrfSj5SlA5p1emkpJGUjSWvZF+NMMN7XtjSifhVhPNGFaAW/yg9g==
echo "Ready: OHOS_NDK_HOME=$SDK"
