#!/usr/bin/env bash
# Builds the mail engine for HarmonyOS: native/ (a Node-API module over the engine) as a
# shared library per ABI.
#
#   OHOS_NDK_HOME=<sdk> ./scripts/build-native.sh                 # both ABIs
#   OHOS_NDK_HOME=<sdk> ./scripts/build-native.sh arm64-v8a       # one of them
#   NATIVE_PROFILE=debug …                                   # a debug build
#
# Writes entry/libs/<abi>/libhitechcloud_mail_harmony.so (ignored by git).
#
# <sdk> is the OpenHarmony SDK's folder that has `native` in it, as aws-lc's build expects
# (DevEco Studio has one, or the public SDK at https://repo.huaweicloud.com/openharmony/os/).
# Also needs rustup with the HarmonyOS targets
# (`rustup target add aarch64-unknown-linux-ohos x86_64-unknown-linux-ohos`). The OpenSSL
# that SQLCipher and S/MIME share is built from source, which needs perl.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -x "${OHOS_NDK_HOME:-}/native/llvm/bin/clang" ] || { echo "error: set OHOS_NDK_HOME to the OpenHarmony SDK's folder (the one with native in it)" >&2; exit 1; }
OHOS_NDK_HOME="$(cd "$OHOS_NDK_HOME" && pwd)"
export OHOS_NDK_HOME
NDK="$OHOS_NDK_HOME/native"
PROFILE="${NATIVE_PROFILE:-release}"
ABIS=("$@")
[ ${#ABIS[@]} -gt 0 ] || ABIS=(arm64-v8a x86_64)
OUT="$PWD/entry/libs"

# This app has no sign-in clients yet: none from the environment is built in.
unset HITECHCLOUD_MAIL_BUILTIN_GOOGLE_CLIENT_ID HITECHCLOUD_MAIL_BUILTIN_GOOGLE_CLIENT_SECRET HITECHCLOUD_MAIL_BUILTIN_MICROSOFT_CLIENT_ID

command -v rustup >/dev/null || { echo "error: rustup is needed (https://rustup.rs)" >&2; exit 1; }
CARGO_BIN="$(rustup which --toolchain stable cargo)"
RUSTC="$(rustup which --toolchain stable rustc)"
export RUSTC

export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$PWD/native/target}"
mkdir -p "$CARGO_TARGET_DIR/bin"
WRAPPERS="$(cd "$CARGO_TARGET_DIR/bin" && pwd)"
flags=()
[ "$PROFILE" = release ] && flags+=(--release)

for abi in "${ABIS[@]}"; do
  case "$abi" in
    arm64-v8a) target=aarch64-unknown-linux-ohos; clang_target=aarch64-linux-ohos ;;
    x86_64) target=x86_64-unknown-linux-ohos; clang_target=x86_64-linux-ohos ;;
    *) echo "error: unknown ABI $abi (arm64-v8a or x86_64)" >&2; exit 1 ;;
  esac
  # clang with the target and the SDK's own headers and libraries, for cc, cmake and rustc.
  for tool in clang clang++; do
    printf '#!/bin/sh\nexec "%s/llvm/bin/%s" -target %s --sysroot="%s/sysroot" -D__MUSL__ "$@"\n' \
      "$NDK" "$tool" "$clang_target" "$NDK" > "$WRAPPERS/$target-$tool"
    chmod +x "$WRAPPERS/$target-$tool"
  done
  env_name="$(echo "$target" | tr - _)"
  linker="CARGO_TARGET_$(echo "$env_name" | tr '[:lower:]' '[:upper:]')_LINKER"
  export "CC_$env_name=$WRAPPERS/$target-clang" "CXX_$env_name=$WRAPPERS/$target-clang++"
  export "AR_$env_name=$NDK/llvm/bin/llvm-ar" "RANLIB_$env_name=$NDK/llvm/bin/llvm-ranlib"
  export "$linker=$WRAPPERS/$target-clang"
  echo "Building hitechcloud-mail-harmony for $abi ($PROFILE)"
  "$CARGO_BIN" build --locked --manifest-path native/Cargo.toml --lib --target "$target" ${flags[@]+"${flags[@]}"}
  mkdir -p "$OUT/$abi"
  cp "$CARGO_TARGET_DIR/$target/$PROFILE/libhitechcloud_mail_harmony.so" "$OUT/$abi/"
  "$NDK/llvm/bin/llvm-strip" --strip-unneeded "$OUT/$abi/libhitechcloud_mail_harmony.so"
done
echo "Done: $OUT"
