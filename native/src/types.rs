//! What the app is given and gives: plain records, with names where the engine has enums.

use std::collections::HashMap;

use hitechcloud_mail_ffi as ffi;
use napi_derive_ohos::napi;
use napi_ohos::bindgen_prelude::Uint8Array;
use napi_ohos::{Error, Result};

use crate::accounts::Alias;

#[napi(object)]
pub struct Account {
    pub id: String,
    pub email: String,
    /// What the user calls it; empty shows the address.
    pub nickname: String,
    /// The name its mail goes out with (Gmail uses its own).
    pub sender_name: String,
    pub is_default: bool,
    /// `google` or `microsoft` when it signs in on the provider's page, else none.
    pub provider: Option<String>,
    /// Turned off: kept, but not checked, listed or sent from.
    pub off: bool,
    pub aliases: Vec<Alias>,
    pub always_bcc: Vec<String>,
}

impl From<ffi::Account> for Account {
    fn from(account: ffi::Account) -> Self {
        Account {
            id: account.id,
            email: account.email,
            nickname: account.nickname,
            sender_name: account.name,
            is_default: account.is_default,
            provider: match account.kind {
                ffi::AccountKind::Gmail => Some("google".into()),
                ffi::AccountKind::Microsoft => Some("microsoft".into()),
                _ => None,
            },
            off: account.off,
            aliases: account.aliases.into_iter().map(Alias::from).collect(),
            always_bcc: account.always_bcc,
        }
    }
}

#[napi(object)]
pub struct MailServer {
    pub host: String,
    pub port: u32,
    /// `tls` or `startTls`.
    pub security: String,
}

impl From<ffi::MailServer> for MailServer {
    fn from(server: ffi::MailServer) -> Self {
        MailServer {
            host: server.host,
            port: server.port.into(),
            security: match server.security {
                ffi::ServerSecurity::Tls => "tls",
                ffi::ServerSecurity::StartTls => "startTls",
            }
            .into(),
        }
    }
}

impl TryFrom<MailServer> for ffi::MailServer {
    type Error = Error;

    fn try_from(server: MailServer) -> Result<Self> {
        let invalid = |words: &str| Error::from_reason(format!("invalid: {words}"));
        Ok(ffi::MailServer {
            host: server.host.trim().to_string(),
            port: u16::try_from(server.port)
                .ok()
                .filter(|port| *port > 0)
                .ok_or_else(|| invalid("The port must be from 1 to 65535."))?,
            security: match server.security.as_str() {
                "tls" => ffi::ServerSecurity::Tls,
                "startTls" => ffi::ServerSecurity::StartTls,
                _ => return Err(invalid("Choose TLS or STARTTLS.")),
            },
        })
    }
}

#[napi(object)]
pub struct MailServers {
    pub username: String,
    pub imap: MailServer,
    pub smtp: MailServer,
    pub smtp_username: Option<String>,
}

impl From<ffi::MailServers> for MailServers {
    fn from(servers: ffi::MailServers) -> Self {
        MailServers {
            username: servers.username,
            imap: servers.imap.into(),
            smtp: servers.smtp.into(),
            smtp_username: servers.smtp_username,
        }
    }
}

impl TryFrom<MailServers> for ffi::MailServers {
    type Error = Error;

    fn try_from(servers: MailServers) -> Result<Self> {
        Ok(ffi::MailServers {
            username: servers.username.trim().to_string(),
            imap: servers.imap.try_into()?,
            smtp: servers.smtp.try_into()?,
            smtp_username: servers.smtp_username,
        })
    }
}

#[napi(object)]
pub struct Discovery {
    /// `servers`, `google` (with servers that take an app password), `oauth` (only the
    /// provider's own sign-in page) or `unknown`.
    pub kind: String,
    pub servers: Option<MailServers>,
    pub provider: Option<String>,
}

impl From<ffi::Discovery> for Discovery {
    fn from(found: ffi::Discovery) -> Self {
        let (kind, servers, provider) = match found {
            ffi::Discovery::Servers { servers } => ("servers", Some(servers.into()), None),
            ffi::Discovery::Google { servers } => ("google", Some(servers.into()), None),
            ffi::Discovery::NeedsOAuth { provider } => ("oauth", None, Some(provider)),
            ffi::Discovery::Unknown => ("unknown", None, None),
        };
        Discovery {
            kind: kind.into(),
            servers,
            provider,
        }
    }
}

const LABEL: &str = "label:";

/// The mailboxes by the names the app uses; a label or folder is `label:` and its id.
const MAILBOXES: [(&str, ffi::Mailbox); 11] = [
    ("inbox", ffi::Mailbox::Inbox),
    ("starred", ffi::Mailbox::Starred),
    ("important", ffi::Mailbox::Important),
    ("snoozed", ffi::Mailbox::Snoozed),
    ("reminders", ffi::Mailbox::Reminders),
    ("drafts", ffi::Mailbox::Drafts),
    ("sent", ffi::Mailbox::Sent),
    ("done", ffi::Mailbox::Done),
    ("allMail", ffi::Mailbox::AllMail),
    ("spam", ffi::Mailbox::Spam),
    ("trash", ffi::Mailbox::Trash),
];

pub fn mailbox_named(name: &str) -> Result<ffi::Mailbox> {
    if let Some(id) = name.strip_prefix(LABEL) {
        return Ok(ffi::Mailbox::Label { id: id.into() });
    }
    MAILBOXES
        .into_iter()
        .find(|(known, _)| *known == name)
        .map(|(_, mailbox)| mailbox)
        .ok_or_else(|| Error::from_reason("invalid: There is no such mailbox."))
}

pub fn mailbox_name(mailbox: &ffi::Mailbox) -> Option<String> {
    if let ffi::Mailbox::Label { id } = mailbox {
        return Some(format!("{LABEL}{id}"));
    }
    MAILBOXES
        .iter()
        .find(|(_, known)| known == mailbox)
        .map(|(name, _)| (*name).into())
}

#[napi(object)]
pub struct MailboxEntry {
    pub mailbox: String,
    /// A label's or folder's own name; the app names the others.
    pub name: Option<String>,
}

impl MailboxEntry {
    /// `None` for a mailbox this app does not show yet (categories).
    pub fn shown(entry: ffi::MailboxEntry) -> Option<Self> {
        Some(MailboxEntry {
            mailbox: mailbox_name(&entry.mailbox)?,
            name: entry.name,
        })
    }
}

pub fn authenticity_name(authenticity: ffi::Authenticity) -> String {
    match authenticity {
        ffi::Authenticity::Pass => "pass",
        ffi::Authenticity::Fail => "fail",
        ffi::Authenticity::Unknown => "unknown",
    }
    .into()
}

/// Anything not known is `unknown`, which shows no verified logo.
pub fn authenticity_named(name: &str) -> ffi::Authenticity {
    match name {
        "pass" => ffi::Authenticity::Pass,
        "fail" => ffi::Authenticity::Fail,
        _ => ffi::Authenticity::Unknown,
    }
}

const ACTIONS: [(&str, ffi::ThreadAction); 10] = [
    ("done", ffi::ThreadAction::Done),
    ("moveToInbox", ffi::ThreadAction::MoveToInbox),
    ("trash", ffi::ThreadAction::Trash),
    ("untrash", ffi::ThreadAction::Untrash),
    ("star", ffi::ThreadAction::Star),
    ("unstar", ffi::ThreadAction::Unstar),
    ("markRead", ffi::ThreadAction::MarkRead),
    ("markUnread", ffi::ThreadAction::MarkUnread),
    ("spam", ffi::ThreadAction::Spam),
    ("notSpam", ffi::ThreadAction::NotSpam),
];

pub fn action_named(name: &str) -> Result<ffi::ThreadAction> {
    ACTIONS
        .into_iter()
        .find(|(known, _)| *known == name)
        .map(|(_, action)| action)
        .ok_or_else(|| Error::from_reason("invalid: There is no such action."))
}

pub fn action_name(action: ffi::ThreadAction) -> Option<String> {
    ACTIONS
        .iter()
        .find(|(_, known)| *known == action)
        .map(|(name, _)| (*name).into())
}

#[napi(object)]
pub struct ThreadRow {
    pub id: String,
    /// The account it is in, where several are listed together.
    pub account_id: Option<String>,
    pub sender: String,
    pub sender_address: Option<String>,
    pub subject: String,
    pub snippet: String,
    pub timestamp_ms: i64,
    pub message_count: u32,
    pub unread: bool,
    pub starred: bool,
    pub has_attachments: bool,
    /// `pass`, `fail` or `unknown`.
    pub authenticity: String,
    /// The one address the conversation is with, in a list that groups mail by sender
    /// (`Preferences::group_by_sender`).
    pub correspondent: Option<String>,
    /// Its latest message was marked as of high importance by its sender.
    pub urgent: bool,
    /// In Snoozed and Reminders, when it comes back, or is looked at for a reply.
    pub until_ms: Option<i64>,
}

impl From<ffi::ThreadRow> for ThreadRow {
    fn from(row: ffi::ThreadRow) -> Self {
        ThreadRow {
            id: row.id,
            account_id: row.account_id,
            sender: row.sender,
            sender_address: row.sender_address,
            subject: row.subject,
            snippet: row.snippet,
            timestamp_ms: row.timestamp_ms,
            message_count: row.message_count,
            unread: row.unread,
            starred: row.starred,
            has_attachments: row.has_attachments.unwrap_or(false),
            authenticity: authenticity_name(row.authenticity),
            correspondent: None,
            urgent: row.urgent,
            until_ms: None,
        }
    }
}

/// Says on the rows of Snoozed and Reminders when each comes back.
fn with_times(rows: &mut [ThreadRow], snoozed: Vec<ffi::SnoozedThread>) {
    let times: HashMap<String, i64> = snoozed
        .into_iter()
        .map(|one| (one.thread_id, one.until_ms))
        .collect();
    for row in rows {
        row.until_ms = times.get(&row.id).copied();
    }
}

/// The rows of a list, each with whom it is with when mail is grouped by sender, and in
/// Snoozed and Reminders with its time. `account_id` is the list's, `None` where the rows
/// name theirs. Memory, and for the times disk.
pub fn listed(
    engine: &ffi::Engine,
    account_id: Option<&str>,
    mailbox: ffi::Mailbox,
    rows: Vec<ffi::ThreadRow>,
) -> Vec<ThreadRow> {
    if let (Some(account), ffi::Mailbox::Snoozed | ffi::Mailbox::Reminders) = (account_id, &mailbox)
    {
        let mut rows: Vec<ThreadRow> = rows.into_iter().map(ThreadRow::from).collect();
        // Gmail's own snoozes have no time here, nor has any when it cannot be read.
        with_times(
            &mut rows,
            engine.snoozed(account.into()).unwrap_or_default(),
        );
        return rows;
    }
    if !engine.preferences().group_by_sender {
        return rows.into_iter().map(ThreadRow::from).collect();
    }
    // The engine names only the senders of two rows or more. The list grows a page at a time,
    // and the second may be on the next: with each row there twice, every sender is named.
    let twice = rows.iter().chain(&rows).cloned().collect();
    let account = account_id.map(String::from);
    let groups = engine.sender_groups(account, mailbox, ffi::GroupOptions::default(), twice);
    let mut senders = HashMap::new();
    for group in groups {
        for row in group.threads {
            senders.insert((row.account_id, row.id), group.sender.clone());
        }
    }
    rows.into_iter()
        .map(|row| {
            let correspondent = senders.remove(&(row.account_id.clone(), row.id.clone()));
            ThreadRow {
                correspondent,
                ..ThreadRow::from(row)
            }
        })
        .collect()
}

#[napi(object)]
pub struct ThreadPage {
    pub threads: Vec<ThreadRow>,
    pub next_page: Option<String>,
}

impl From<ffi::ThreadPage> for ThreadPage {
    fn from(page: ffi::ThreadPage) -> Self {
        ThreadPage {
            threads: page.threads.into_iter().map(ThreadRow::from).collect(),
            next_page: page.next_page,
        }
    }
}

#[napi(object)]
pub struct Person {
    pub name: String,
    pub address: String,
}

impl From<ffi::Person> for Person {
    fn from(person: ffi::Person) -> Self {
        Person {
            name: person.name,
            address: person.address,
        }
    }
}

#[napi(object)]
#[derive(Clone)]
pub struct Attachment {
    pub message_id: String,
    pub attachment_id: String,
    pub name: String,
    pub mime: String,
    pub size: i64,
}

impl From<ffi::AttachmentInfo> for Attachment {
    fn from(file: ffi::AttachmentInfo) -> Self {
        Attachment {
            message_id: file.message_id,
            attachment_id: file.attachment_id,
            name: file.name,
            mime: file.mime,
            size: i64::try_from(file.size).unwrap_or(i64::MAX),
        }
    }
}

impl From<Attachment> for ffi::AttachmentInfo {
    fn from(file: Attachment) -> Self {
        ffi::AttachmentInfo {
            message_id: file.message_id,
            attachment_id: file.attachment_id,
            name: file.name,
            mime: file.mime,
            size: u64::try_from(file.size).unwrap_or(0),
        }
    }
}

/// What a message was protected with (S/MIME or OpenPGP).
#[napi(object)]
pub struct Security {
    /// `smime` or `openPgp`.
    pub scheme: String,
    /// `trusted`, `untrusted`, `mismatch` or `invalid`; none when it is not signed.
    pub signature: Option<String>,
    pub signer_name: Option<String>,
    pub signer_addresses: Vec<String>,
    pub issuer: Option<String>,
    pub expires_ms: Option<i64>,
    pub fingerprint: Option<String>,
    /// `none`, `decrypted` or `locked`.
    pub encryption: String,
}

impl From<ffi::MessageSecurity> for Security {
    fn from(security: ffi::MessageSecurity) -> Self {
        let verdict = security.signature.as_ref().map(|signature| {
            match signature.verdict {
                ffi::SignatureVerdict::Trusted => "trusted",
                ffi::SignatureVerdict::Untrusted => "untrusted",
                ffi::SignatureVerdict::Mismatch => "mismatch",
                ffi::SignatureVerdict::Invalid => "invalid",
            }
            .to_string()
        });
        let signer = security.signature.and_then(|signature| signature.signer);
        let filled = |text: &String| Some(text.clone()).filter(|text| !text.is_empty());
        Security {
            scheme: scheme_name(security.scheme),
            signature: verdict,
            signer_name: signer.as_ref().and_then(|signer| filled(&signer.name)),
            issuer: signer.as_ref().and_then(|signer| filled(&signer.issuer)),
            expires_ms: signer
                .as_ref()
                .map(|signer| signer.expires_ms)
                .filter(|ms| *ms != 0),
            fingerprint: signer
                .as_ref()
                .and_then(|signer| filled(&signer.fingerprint)),
            signer_addresses: signer.map(|signer| signer.addresses).unwrap_or_default(),
            encryption: match security.encryption {
                ffi::EncryptionState::None => "none",
                ffi::EncryptionState::Decrypted => "decrypted",
                ffi::EncryptionState::Locked => "locked",
            }
            .into(),
        }
    }
}

#[napi(object)]
pub struct Message {
    /// What `start_answer` finds it by.
    pub key: String,
    pub from: Person,
    pub to: Vec<Person>,
    pub cc: Vec<Person>,
    pub reply_to: Option<Person>,
    pub timestamp_ms: i64,
    pub snippet: String,
    pub text: String,
    /// As it was sent: only for a view without scripts or network.
    pub html: Option<String>,
    pub attachments: Vec<Attachment>,
    pub authenticity: String,
    pub unread: bool,
    /// A link that leaves the mailing list it came from.
    pub unsubscribe: Option<String>,
    /// That link can be asked by the app itself, without opening its page (`leave_list`).
    pub one_click: bool,
    pub security: Option<Security>,
}

impl From<ffi::MailMessage> for Message {
    fn from(message: ffi::MailMessage) -> Self {
        Message {
            key: message.row_id.unwrap_or(message.key),
            from: message.from.into(),
            to: message.to.into_iter().map(Person::from).collect(),
            cc: message.cc.into_iter().map(Person::from).collect(),
            reply_to: message.reply_to.map(Person::from),
            timestamp_ms: message.timestamp_ms,
            snippet: message.snippet,
            text: message.text,
            html: message.html,
            attachments: message
                .attachments
                .into_iter()
                .map(Attachment::from)
                .collect(),
            authenticity: authenticity_name(message.authenticity),
            unread: message.unread,
            unsubscribe: message.unsubscribe,
            one_click: message.one_click,
            security: message.security.map(Security::from),
        }
    }
}

#[napi(object)]
pub struct MailThread {
    pub id: String,
    pub messages: Vec<Message>,
    /// The sign-in code its latest message gives, to copy.
    pub code: Option<String>,
}

impl MailThread {
    pub fn of(thread: ffi::MailThread, subject: String) -> Self {
        MailThread {
            code: thread
                .messages
                .last()
                .and_then(|message| ffi::sign_in_code(subject, message)),
            id: thread.id,
            messages: thread.messages.into_iter().map(Message::from).collect(),
        }
    }
}

#[napi(object)]
pub struct AllInboxes {
    pub threads: Vec<ThreadRow>,
    /// Accounts left out because they could not be read now.
    pub failed_accounts: u32,
}

#[napi(object)]
pub struct SnoozeTime {
    /// The engine's name for it, for the app's words (`tomorrow`, `nextWeek`...).
    pub kind: String,
    pub until_ms: i64,
    pub only_if_no_reply: bool,
}

impl From<ffi::SnoozeTime> for SnoozeTime {
    fn from(time: ffi::SnoozeTime) -> Self {
        SnoozeTime {
            kind: match time.kind {
                ffi::SnoozeKind::LaterToday => "laterToday",
                ffi::SnoozeKind::InThreeHours => "inThreeHours",
                ffi::SnoozeKind::Tomorrow => "tomorrow",
                ffi::SnoozeKind::TomorrowEvening => "tomorrowEvening",
                ffi::SnoozeKind::ThisWeekend => "thisWeekend",
                ffi::SnoozeKind::NextWeek => "nextWeek",
                ffi::SnoozeKind::NoReplyInThreeDays => "noReplyInThreeDays",
                ffi::SnoozeKind::NoReplyInAWeek => "noReplyInAWeek",
            }
            .into(),
            until_ms: time.until_ms,
            only_if_no_reply: time.only_if_no_reply,
        }
    }
}

/// A verified mark certificate: who the authority checked, for the badge by the name.
#[napi(object)]
pub struct VerifiedMark {
    pub organisation: String,
    pub domain: String,
    pub issuer: String,
}

#[napi(object)]
pub struct SenderPicture {
    pub bytes: Uint8Array,
    /// Only with a certificate that vouches for the logo.
    pub mark: Option<VerifiedMark>,
}

impl From<ffi::SenderPicture> for SenderPicture {
    fn from(picture: ffi::SenderPicture) -> Self {
        SenderPicture {
            bytes: picture.bytes.into(),
            mark: picture.mark.map(|mark| VerifiedMark {
                organisation: mark.organisation,
                domain: mark.domain,
                issuer: mark.issuer,
            }),
        }
    }
}

pub fn scheme_name(scheme: ffi::SecurityScheme) -> String {
    match scheme {
        ffi::SecurityScheme::Smime => "smime",
        ffi::SecurityScheme::OpenPgp => "openPgp",
    }
    .into()
}

pub fn scheme_named(name: &str) -> Result<ffi::SecurityScheme> {
    match name {
        "smime" => Ok(ffi::SecurityScheme::Smime),
        "openPgp" => Ok(ffi::SecurityScheme::OpenPgp),
        _ => Err(Error::from_reason("invalid: There is no such protection.")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_mailbox_name_goes_there_and_back() {
        for (name, mailbox) in MAILBOXES {
            assert_eq!(mailbox_named(name).unwrap(), mailbox);
            assert_eq!(mailbox_name(&mailbox).as_deref(), Some(name));
        }
        let label = mailbox_named("label:Work/label:a").unwrap();
        assert_eq!(mailbox_name(&label).as_deref(), Some("label:Work/label:a"));
        assert!(mailbox_named("nowhere").is_err());
        assert_eq!(mailbox_name(&ffi::Mailbox::Priority), None);
    }

    fn row(id: &str, address: &str) -> ffi::ThreadRow {
        ffi::ThreadRow {
            id: id.into(),
            account_id: None,
            sender: "Ana".into(),
            sender_address: Some(address.into()),
            subject: "Lunch".into(),
            snippet: String::new(),
            timestamp_ms: 0,
            message_count: 1,
            unread: false,
            starred: false,
            labels: Vec::new(),
            participants: String::new(),
            loaded: false,
            brand_domain: None,
            authenticity: ffi::Authenticity::Unknown,
            has_attachments: None,
            has_invite: None,
            urgent: false,
            draft: false,
            senders: vec![ffi::Person {
                name: "Ana".into(),
                address: address.into(),
            }],
            recipients: Vec::new(),
            message_key: None,
            latest_message_id: None,
            copies: Vec::new(),
            written_to: Vec::new(),
        }
    }

    #[test]
    fn each_row_names_whom_it_is_with_once_mail_is_grouped() {
        let engine = crate::testing::engine();
        let with = |mailbox| {
            // A sender of one row is named too: their next may be on the next page.
            let rows = vec![
                row("1", "Ana@example.org"),
                row("2", "ben@example.org"),
                row("3", "ana@example.org"),
            ];
            let rows = listed(engine, Some("a"), mailbox, rows);
            rows.into_iter()
                .map(|row| row.correspondent)
                .collect::<Vec<_>>()
        };
        assert_eq!(with(ffi::Mailbox::Inbox), [None, None, None]);
        let mut preferences = engine.preferences();
        preferences.group_by_sender = true;
        engine.set_preferences(preferences).unwrap();
        let (ana, ben) = ("ana@example.org", "ben@example.org");
        let named = [ana, ben, ana].map(|one| Some(one.to_string()));
        assert_eq!(with(ffi::Mailbox::Inbox), named);
        // Sent has no groups.
        assert_eq!(with(ffi::Mailbox::Sent), [None, None, None]);
    }

    #[test]
    fn high_importance_is_on_the_row() {
        let marked = ThreadRow::from(ffi::ThreadRow {
            urgent: true,
            ..row("1", "ana@example.org")
        });
        assert!(marked.urgent);
        assert!(!ThreadRow::from(row("2", "ben@example.org")).urgent);
    }

    #[test]
    fn a_snoozed_row_says_when_it_comes_back() {
        let mut rows =
            [row("1", "ana@example.org"), row("2", "ben@example.org")].map(ThreadRow::from);
        let snoozed = ffi::SnoozedThread {
            thread_id: "2".into(),
            account_id: None,
            until_ms: 42,
            only_if_no_reply: true,
            subject: String::new(),
            sender: String::new(),
            snippet: String::new(),
        };
        with_times(&mut rows, vec![snoozed]);
        assert_eq!(rows.map(|row| row.until_ms), [None, Some(42)]);
    }

    #[test]
    fn an_unknown_authenticity_never_passes() {
        assert_eq!(authenticity_named("PASS"), ffi::Authenticity::Unknown);
        assert_eq!(authenticity_named("pass"), ffi::Authenticity::Pass);
        assert_eq!(authenticity_named(""), ffi::Authenticity::Unknown);
    }

    #[test]
    fn a_port_and_security_that_are_none_are_refused() {
        let server = |port, security: &str| {
            ffi::MailServer::try_from(MailServer {
                host: " mail.example.com ".into(),
                port,
                security: security.into(),
            })
        };
        assert_eq!(server(993, "tls").unwrap().host, "mail.example.com");
        assert!(server(0, "tls").is_err());
        assert!(server(70_000, "tls").is_err());
        assert!(server(993, "none").is_err());
    }

    #[test]
    fn a_signature_without_a_signer_still_has_its_verdict() {
        let security = Security::from(ffi::MessageSecurity {
            scheme: ffi::SecurityScheme::Smime,
            signature: Some(ffi::MessageSignature {
                verdict: ffi::SignatureVerdict::Invalid,
                signer: None,
            }),
            encryption: ffi::EncryptionState::None,
            signer_key_changed: false,
        });
        assert_eq!(security.signature.as_deref(), Some("invalid"));
        assert!(security.signer_name.is_none() && security.signer_addresses.is_empty());
    }
}
