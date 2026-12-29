# HiTechCloud Mail for HarmonyOS

A native email app for HarmonyOS 5 and later (HarmonyOS NEXT), written in ArkTS and ArkUI on the
same Rust mail engine as HiTechCloud Mail for
[desktop](https://github.com/hitechcloudvn/hitechcloud-mail-desktop),
[Android](https://github.com/hitechcloudvn/hitechcloud-mail-android) and
[iOS](https://github.com/hitechcloudvn/hitechcloud-mail-ios).

> **Early.** It builds, but has not been run on a HarmonyOS device yet, and is not released.
> Huawei phones on EMUI or HarmonyOS 4 and earlier run Android apps: use the
> [Android app](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases) there.

## What it does

- IMAP and SMTP accounts, with their servers found from the address. Gmail, iCloud and Yahoo work with an app password.
- Mailboxes, folders and search; done, trash, star and read; mail kept encrypted on the device.
- HTML mail in a view without scripts, and without network until you load its pictures.
- Verified sender logos (BIMI), and S/MIME and OpenPGP signatures checked, with the certificate to look at.
- Writing and replying in plain text, in English and Vietnamese.

## Not yet

Signing in with Google or Microsoft (so Outlook.com and Microsoft 365 don't work), notifications and
background checks, attachments and formatting when writing, saved drafts, signing and encrypting your own
mail, snooze, filters, and the rest of what the Android app has.

## Building

See [docs/development.md](docs/development.md).

## Privacy

Mail goes between this device and your mail servers only. Passwords are in the system's Asset Store and the
mail kept on the device is encrypted. For a sender's logo the engine asks DNS and the sender's own server,
only for mail that passed its checks. There is no telemetry.

## License

GPL-3.0-or-later: see [LICENSE](LICENSE) and [NOTICE](NOTICE).
