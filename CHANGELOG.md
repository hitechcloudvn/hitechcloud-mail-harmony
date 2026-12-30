# Changelog

## [Unreleased]

## [0.1.0-hitechcloud.1] - 2026-12-30

The first version, for HarmonyOS 5 and later.

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet. Huawei phones on EMUI or HarmonyOS 4 and earlier take the [Android app](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases) instead.

- Google and Microsoft accounts, signed in on their own page through HiTechCloud ID.
- IMAP and SMTP accounts, with their servers found from the address or typed in; several at once.
- All inboxes in one list; mailboxes and folders, kept encrypted on the device; search, in one account or all.
- Done, trash, star, read, spam and move to a folder; a mailing list's unsubscribe link.
- Snooze until a time, or a reminder if nobody replied by then.
- Block a sender, and unblock them in Settings.
- Threads with their HTML shut in (no scripts, and no network until you ask for the pictures), and attachments to save.
- The sender's verified logo (BIMI) on mail that passed its checks, with the badge and the certificate behind it.
- Signed and encrypted mail (S/MIME and OpenPGP): whether the signature holds, whose it is and who issued it.
- Your own S/MIME certificate from a `.p12` or `.pfx` file, to sign and encrypt what you send, by default if you like.
- Writing in plain text, reply, reply all and forward, with files, a signature and address suggestions.
- Drafts, undo send and send later.
- Settings: undo time, quoting, pictures in emails, Gravatar and website icons (both off at first).
