# Changelog

## [Unreleased]

## [1.1.0] - 2027-01-02

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/vi/TRIEN-KHAI.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/vi/TRIEN-KHAI.md) (Vietnamese) and [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) say. It has not been run on a HarmonyOS device yet.

- High importance: a mark beside mail whose sender asked for it, and a choice in the composer's menu for what you send. A draft keeps it.
- Reminders, a mailbox of its own: the conversations you put away until somebody replies were kept but listed nowhere. Snoozed and Reminders say on each row when it comes back.
- Pictures from senders you trust: with Always load pictures off, a message offers to load them always from its sender or their whole domain. A message that failed its checks never loads them by itself. Settings lists the senders, to take them off.
- Unsubscribe with one press: where a mailing list takes the request itself, the app asks you, then asks the list, without opening its page.
- More search buttons: the last 30 days, over a year old, and over 5 MB.
- The mail engine is hitechcloud-mail-core 0.1.149-hitechcloud.1. Searches of the mail kept here find words near those typed, answer more searches offline and are quicker in large mailboxes; a change made as the connection drops waits instead of failing; tags work on iCloud and Zoho.
- Vietnamese guide to building on plain Linux without Docker, signing with your own certificate, installing with hdc and submitting to AppGallery: [docs/vi/TRIEN-KHAI.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/vi/TRIEN-KHAI.md). The last three have not been tried with this app.

## [0.5.0-hitechcloud.1] - 2026-12-31

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet.

- Group mail by sender: turned on in Settings › Reading, the conversations with one person or service share one row in the inbox, folders and labels, with their count and the newest two subjects. Tap it to see them under it, and its picture to choose them all. It is off until you turn it on.
- Deleting a folder says what happens to its mail. On an IMAP or Microsoft account the server deletes the folder with the mail in it, and until now the app said the mail was kept. Labels, as Gmail has, still keep theirs.

## [0.4.0-hitechcloud.1] - 2026-12-31

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet.

- A new layout. The search is one bar at the top, between the menu and the picture of the account shown.
- The accounts, mailboxes, Gatekeeper, notes, filters, folders and settings are in a drawer: tap the menu, or swipe from the left edge.
- In the list, unread mail is bold with its time in color, a star is one tap at the end of each conversation, and tapping a sender's picture chooses the conversation.
- The Compose button says so, and shrinks to its glyph while you scroll down.
- In a conversation: Mark as unread beside Done and Move to Trash, the star beside the subject, and Reply, Reply all and Forward always at the bottom. Earlier messages have them in their own menu.
- Several conversations chosen: marking them read or unread is one tap.
- Mark as unread also works in a conversation opened from Notes or Gatekeeper.

## [0.3.1-hitechcloud.1] - 2026-12-30

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet.

- A label or folder deleted somewhere else no longer stops an account from checking for new mail.
- People in spam are no longer suggested as recipients after a search that finds mail in Spam.
- The mail engine is hitechcloud-mail-core 0.1.143-hitechcloud.1.

## [0.3.0-hitechcloud.1] - 2026-12-30

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet.

- Undo after marking done, moving to Trash, reporting spam or snoozing, for one conversation or several.
- Unread, starred, with files and the last 7 days: one tap each beside the search, on their own or with what you typed.
- How many are unread beside each mailbox and folder.
- Folders made, renamed and deleted.
- All your notes in one place, to search and to open their conversations from.
- Another address to send from: aliases for each account, and a From line in the composer with the right signature.
- For each account: a name of your own, the name others see, the one new messages are from, Always Bcc, and an account turned off without removing it.
- How much mail an account keeps on this device, and clearing it.
- Templates renamed.
- An address tapped in another app or on a web page opens the composer (`mailto:`).
- Back ends choosing several conversations, instead of leaving the app.

## [0.2.0-hitechcloud.1] - 2026-12-30

**For testing.** The package is not signed (bản chưa ký), so a device refuses it as it is: sign it with your own Huawei developer certificate first, as [docs/development.md](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/blob/main/docs/development.md) says. It has not been run on a HarmonyOS device yet.

- Several conversations at once: press and hold one, choose **Select**, then mark them done, read, unread, starred or spam, or move them to Trash.
- Empty Trash and Empty Spam.
- Gatekeeper: mail from people you don't know waits until you let them in or block them. Off until you turn it on, for each account.
- Filters: what the app does by itself with mail from, to, about or with something; also for mail already there. New mail is filtered when the app refreshes.
- Templates in the composer.
- Private notes on conversations, on this device only.
- A sign-in code shown over its message, with a button to copy it.
- A question before a message that mentions a file goes without one; it can be turned off.
- A time to snooze until or send at can be typed, such as `tomorrow 9am` or `3d`.
- Messages to be sent later can be sent now, or given another time.
- The settings as a file, to export and import; it works with HiTechCloud Mail on other devices.
- Signing in again to an account, without removing it.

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
