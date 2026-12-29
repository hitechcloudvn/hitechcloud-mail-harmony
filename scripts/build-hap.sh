#!/usr/bin/env bash
# Builds the app, unsigned, with the tools of scripts/setup-tools.sh.
#
#   ./scripts/build-hap.sh             # a debug build
#   ./scripts/build-hap.sh release
#
# Needs the native libraries (scripts/build-native.sh) and Java 17 or later.
# Writes entry/build/default/outputs/default/entry-default-unsigned.hap.
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="${1:-debug}"
case "$MODE" in debug|release) ;; *) echo "error: debug or release" >&2; exit 1 ;; esac
HVIGOR="$PWD/.tools/hvigor/node_modules"
[ -d "$HVIGOR/@ohos/hvigor" ] && [ -d .tools/sdk ] || { echo "error: run scripts/setup-tools.sh first" >&2; exit 1; }
for abi in arm64-v8a x86_64; do
  [ -f "entry/libs/$abi/libhitechcloud_mail_harmony.so" ] || echo "warning: no engine for $abi: the app will not open there (scripts/build-native.sh)" >&2
done

# The one dependency is this repo's own types: linked as ohpm would.
mkdir -p entry/oh_modules
ln -sfn ../src/main/cpp/types/libhitechcloud_mail_harmony entry/oh_modules/libhitechcloud_mail_harmony.so

export OHOS_BASE_SDK_HOME="${OHOS_BASE_SDK_HOME:-$PWD/.tools/sdk}" NODE_PATH="$HVIGOR"
node "$HVIGOR/@ohos/hvigor/bin/hvigor.js" --no-daemon -p "buildMode=$MODE" assembleHap
ls -l entry/build/default/outputs/default/*.hap
