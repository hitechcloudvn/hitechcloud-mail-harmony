# Development

- `native/`: a Rust crate that gives the [mail engine](https://github.com/hitechcloudvn/hitechcloud-mail-desktop-core)
  to ArkTS as a Node-API module. What mail means is decided in the engine; this only translates.
- `entry/`: the app, in ArkTS. `entry/src/main/cpp/types/` describes the module: change it with `native/src`.

## Build without DevEco Studio (Linux, x86_64)

```bash
./scripts/setup-tools.sh
```

```bash
rustup target add aarch64-unknown-linux-ohos x86_64-unknown-linux-ohos
```

```bash
OHOS_NDK_HOME=.tools/sdk/20 ./scripts/build-native.sh
```

```bash
./scripts/build-hap.sh
```

The first command gets the public OpenHarmony SDK and hvigor into `.tools/`. The result,
`entry/build/default/outputs/default/entry-default-unsigned.hap`, is not signed.

The bridge's tests run on the computer:

```bash
cargo test --manifest-path native/Cargo.toml
```

## Run it on a device

A HarmonyOS device only installs signed apps. In DevEco Studio, build the native libraries as above, open
this folder, and sign in to a Huawei developer account under **File › Project Structure › Signing
Configs** with **Automatically generate signature**. A certificate and profile are personal: never commit
them.

`build-profile.json5` builds for the OpenHarmony runtime, which is all the public SDK can. For a HarmonyOS
device, add a product with `"runtimeOS": "HarmonyOS"` and the HarmonyOS version as its SDK versions
(`"5.0.0(12)"`), as DevEco Studio writes it for a new project. This has not been tried yet.

The command line way to sign, `hdc`, and AppGallery are in [vi/TRIEN-KHAI.md](vi/TRIEN-KHAI.md) (Vietnamese).

## A new engine

Change `tag` (both places) in `native/Cargo.toml`, then run `cargo update -p hitechcloud-mail-ffi`
there. `imap-proto` has to stay at the same release as the engine.
