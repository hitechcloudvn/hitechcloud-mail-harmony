<p align="center"><img src="docs/presentation/images/banner-en.png" alt="HiTechCloud Mail for HarmonyOS: Mail app for HarmonyOS 5 in ArkTS and ArkUI, early and not yet run on a device"></p>

# HiTechCloud Mail for HarmonyOS

**English** · [Tiếng Việt](README.vi.md)

A native email app for HarmonyOS NEXT, written in ArkTS and ArkUI on the same Rust engine as HiTechCloud Mail for desktop, Android and iOS. **It builds, but nobody has run it on a HarmonyOS device yet, and its releases are not signed.** Phones with EMUI or HarmonyOS 4 and earlier should use the [Android app](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases).

**Showcase**: [features, flow, components](docs/presentation/SHOWCASE.md) · **Overview deck**: [PowerPoint](docs/presentation/hitechcloud-mail-harmony-en.pptx), [PDF](docs/presentation/hitechcloud-mail-harmony-en.pdf)

**Guides in Vietnamese**: [index](docs/vi/README.md) · [deployment](docs/vi/TRIEN-KHAI.md) · **Full deck in Vietnamese**: [PowerPoint](docs/presentation/hitechcloud-mail-harmony-day-du-vi.pptx), [PDF](docs/presentation/hitechcloud-mail-harmony-day-du-vi.pdf) · [catalog](docs/presentation/hitechcloud-mail-harmony-catalog-vi.pdf) · [handbook](docs/presentation/hitechcloud-mail-harmony-so-tay-ky-thuat-vi.pdf)

<p align="center"><img src="docs/presentation/images/features-en.png" alt="Already written: One list for all inboxes; Snooze and reminders; S/MIME and OpenPGP; Safe HTML view; Writing; Gatekeeper and filters"></p>

## How it works

<p align="center"><img src="docs/presentation/images/flow-en.png" alt="ArkUI pages → Native module → Rust engine → Your provider"></p>

## What it does

- Google and Microsoft accounts through HiTechCloud ID (once HiTechCloud has opened that sign-in; until then Gmail works with an app password), and IMAP and SMTP accounts with their servers found from the address.
- A search bar at the top of every list, your mailboxes and accounts in a drawer from the left, and Compose at the bottom right.
- All inboxes in one list, mailboxes, folders and search; mail kept encrypted on the device.
- Done, trash, star, read, spam and move; snooze, and reminders when nobody replies; blocked senders; unsubscribe.
- HTML mail in a view without scripts. Pictures load by default; with Always load pictures off, a message uses no network until you load them.
- Verified sender logos (BIMI), and S/MIME and OpenPGP signatures checked, with the certificate to look at.
- Your own S/MIME certificate, to sign and encrypt what you send and read what is encrypted to you.
- Several conversations changed at once; Trash and Spam emptied; Gatekeeper for people you don't know; filters; private notes.
- Mail grouped by sender, if you turn it on: one row for each person or service.
- High importance, marked in the list and chosen when writing; a Reminders mailbox for mail that waits for a reply, with the time of each.
- With Always load pictures off, pictures still load for the senders or domains you choose, never for a message that failed its checks.
- Mailing lists left with one press, where the list takes that.
- Undo after a change; one-tap searches; unread counts; folders made, renamed and deleted; all notes in one place.
- Aliases with their own signature, Always Bcc, account names, accounts turned off, and `mailto:` links.
- Writing, reply, reply all and forward with files, a signature, address suggestions, templates, drafts, undo send and send later.
- Sign-in codes to copy, and the settings as a file to take to another device.
- English and Vietnamese.

## Not yet

Notifications and background checks (so snoozed mail comes back, and mail to send later goes, once the
app is open, and filters work when it refreshes), formatting when writing (a draft formatted elsewhere is
saved again as plain text), and the rest of what the Android app has.

## Get it

Each [release](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases) carries a HAP that is
**not signed**. A HarmonyOS device installs only signed apps, so for now it is for developers: sign it, or
the build of your own, with a Huawei developer account in DevEco Studio.

## HiTechCloud Mail everywhere

| Where | Get it | Languages |
| --- | --- | --- |
| [Mac, Windows, Linux](https://github.com/hitechcloudvn/hitechcloud-mail-desktop) | [Releases](https://github.com/hitechcloudvn/hitechcloud-mail-desktop/releases/latest), or [Homebrew](https://github.com/hitechcloudvn/homebrew-tap) | 26 |
| [Android](https://github.com/hitechcloudvn/hitechcloud-mail-android) | [Releases](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases) | 26 |
| [iPhone and iPad](https://github.com/hitechcloudvn/hitechcloud-mail-ios) | [Releases](https://github.com/hitechcloudvn/hitechcloud-mail-ios/releases) | 26 |
| [HarmonyOS](https://github.com/hitechcloudvn/hitechcloud-mail-harmony) | [Releases](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases) (not run on a device yet) | English, Vietnamese |

All of them run the same [mail engine](https://github.com/hitechcloudvn/hitechcloud-mail-desktop-core), written in Rust.

## Building

See [docs/development.md](docs/development.md): plain Linux, no Docker. Signing with your own certificate, installing
with `hdc` and submitting to AppGallery are in [docs/vi/TRIEN-KHAI.md](docs/vi/TRIEN-KHAI.md) (Vietnamese). Nobody has
tried those three with this app yet.

The pictures and decks above were made for 0.5.0 or earlier and do not show what 1.1.0 adds.

## Privacy

Mail goes between this device and your mail servers only. Passwords are in the system's Asset Store and the
mail kept on the device is encrypted. For a sender's logo the engine asks DNS and the sender's own server,
only for mail that passed its checks; Gravatar and senders' websites are asked only if you turn them on.
Signing in with Google or Microsoft goes through HiTechCloud ID, which holds that sign-in and gives the app
short-lived access to the mailbox. There is no telemetry.

## License

GPL-3.0-or-later: see [LICENSE](LICENSE) and [NOTICE](NOTICE).

## Project documents

[License](LICENSE) · [Notices](NOTICE) · [Security policy](SECURITY.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Support](SUPPORT.md) · [Changelog](CHANGELOG.md)
