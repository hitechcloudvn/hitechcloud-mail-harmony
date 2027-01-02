<p align="center"><img src="images/banner-en.png" alt="HiTechCloud Mail for HarmonyOS"></p>

# HiTechCloud Mail for HarmonyOS: showcase

**English** · [Tiếng Việt](SHOWCASE.vi.md) · [Back to README](../../README.md)

Mail app for HarmonyOS 5 in ArkTS and ArkUI, early and not yet run on a device.

Download: [PowerPoint](hitechcloud-mail-harmony-en.pptx) · [PDF](hitechcloud-mail-harmony-en.pdf)

In Vietnamese: [full deck, PowerPoint](hitechcloud-mail-harmony-day-du-vi.pptx) · [PDF](hitechcloud-mail-harmony-day-du-vi.pdf) · [catalog](hitechcloud-mail-harmony-catalog-vi.pdf) · [handbook](hitechcloud-mail-harmony-so-tay-ky-thuat-vi.pdf) · [guides](../vi/README.md)

## A place in the HarmonyOS family

| Before | With this project |
| --- | --- |
| HarmonyOS NEXT cannot run Android apps | An app written for the platform in ArkTS |
| A new platform means a new mail engine | Reuses the Rust engine of the other apps |
| Passwords end up in app files | Stored in the system Asset Store |

## Already written

<img src="images/features-en.png" alt="One list for all inboxes; Snooze and reminders; S/MIME and OpenPGP; Safe HTML view; Writing; Gatekeeper and filters">

New in 1.1.0: high importance, a Reminders mailbox with the time of each, pictures allowed for one sender at a time, one-press unsubscribe, and more search buttons.

The pictures and decks on this page were made for 0.5.0 or earlier, so they do not show these yet.

## How the layers fit

<img src="images/flow-en.png" alt="ArkUI pages → Native module → Rust engine → Your provider">

## In the repository

| Part | What it does |
| --- | --- |
| entry/ | The app: ArkTS pages and resources |
| native/ | Rust module that wraps the mail engine |
| scripts/ | Build the native module and the HAP |
| docs/development.md | Tools you need and how to build |
| docs/vi/TRIEN-KHAI.md | Building on Linux, signing, hdc, AppGallery (Vietnamese) |

## For developers

1. Read docs/development.md and install the HarmonyOS tools
2. Build the native module, then the HAP
3. Sign it with a Huawei developer account
4. Run it on a HarmonyOS 5 device and report what happens

```bash
gh repo clone hitechcloudvn/hitechcloud-mail-harmony
cd hitechcloud-mail-harmony

# public OpenHarmony SDK and hvigor, into .tools/
./scripts/setup-tools.sh
rustup target add {aarch64,x86_64}-unknown-linux-ohos

# mail engine as a native module, then the unsigned HAP
OHOS_NDK_HOME=.tools/sdk/20 ./scripts/build-native.sh
./scripts/build-hap.sh
```

## Still missing

- **Never run on a device.** Treat everything here as untested in practice
- **No notifications.** And no background checks: snoozed and scheduled mail waits for the app to open
- **Pictures load by default.** Turn that off in Settings if senders should not know you opened their mail
- **Plain text editor.** A formatted draft from another app is saved again as plain text
- **Two languages.** English and Vietnamese only

## Deck preview

[<img src="images/deck-en.png" alt="Deck preview">](hitechcloud-mail-harmony-en.pdf)
