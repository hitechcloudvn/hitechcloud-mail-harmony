//! Writing: answers, drafts, sending with a time to undo, and sending later.

use std::collections::HashMap;
use std::sync::{Arc, LazyLock, Mutex, MutexGuard, PoisonError};

use hitechcloud_mail_ffi::{self as ffi, HiTechCloudMailError, OutgoingSend, SendOutcome};
use napi_derive_ohos::napi;
use napi_ohos::bindgen_prelude::Uint8Array;
use napi_ohos::{Error, Result};

use crate::types::{Attachment, scheme_name, scheme_named};
use crate::{ask, engine, failure, on_a_thread};

/// A file to attach, read whole.
#[napi(object)]
pub struct OutgoingFile {
    pub name: String,
    pub mime: String,
    pub bytes: Uint8Array,
}

/// What a message answers: given with an answer or a draft, and handed back as it was.
#[napi(object)]
#[derive(Clone)]
pub struct ReplyRef {
    pub thread_id: String,
    pub message_id: String,
    pub references: Vec<String>,
}

impl From<ffi::ReplyRef> for ReplyRef {
    fn from(reply: ffi::ReplyRef) -> Self {
        ReplyRef {
            thread_id: reply.thread_id,
            message_id: reply.message_id,
            references: reply.references,
        }
    }
}

/// Whether a message is signed and encrypted, and with what.
#[napi(object)]
#[derive(Clone)]
pub struct Protection {
    pub sign: bool,
    pub encrypt: bool,
    /// `smime` or `openPgp`.
    pub scheme: String,
}

impl From<ffi::MessageProtection> for Protection {
    fn from(protection: ffi::MessageProtection) -> Self {
        Protection {
            sign: protection.sign,
            encrypt: protection.encrypt,
            scheme: scheme_name(protection.scheme),
        }
    }
}

#[napi(object)]
pub struct OutgoingMessage {
    pub to: String,
    pub cc: String,
    pub bcc: String,
    pub subject: String,
    /// What was written, as text, without the signature and the quote.
    pub body: String,
    /// The signature's HTML (`signature`), under what is written.
    pub signature: Option<String>,
    /// The earlier message, as text, under it all.
    pub quoted: Option<String>,
    pub files: Vec<OutgoingFile>,
    /// Files already on the server: a forward's, or a draft's.
    pub kept: Vec<Attachment>,
    pub reply: Option<ReplyRef>,
    pub protection: Option<Protection>,
    /// The address it is from: the account's own or one of its aliases. None: its own.
    pub from: Option<String>,
    /// Of high importance, which the recipient's app marks.
    pub urgent: bool,
}

/// Who mail from `address` is from: one of the account's aliases, or the account by its name.
/// `None` is its bare address, as is an address that is not its own.
fn sender(account: &ffi::Account, address: Option<&str>) -> Option<ffi::Person> {
    let alias = address.and_then(|address| {
        account
            .aliases
            .iter()
            .find(|alias| alias.address.eq_ignore_ascii_case(address))
    });
    match alias {
        Some(alias) => Some(ffi::Person {
            name: alias.name.clone(),
            address: alias.address.clone(),
        }),
        None if account.name.is_empty() => None,
        None => Some(ffi::Person {
            name: account.name.clone(),
            address: account.email.clone(),
        }),
    }
}

/// `message` as the engine takes it, from `address`.
fn from_address(
    engine: &ffi::Engine,
    account_id: &str,
    mut message: ffi::OutgoingMessage,
    address: Option<String>,
) -> ffi::OutgoingMessage {
    let account = engine
        .accounts()
        .into_iter()
        .find(|account| account.id == account_id);
    message.from = account.and_then(|account| sender(&account, address.as_deref()));
    message
}

/// A signature's HTML as text: its lines, without its formatting.
pub fn as_text(html: &str) -> String {
    let mut text = String::new();
    let mut tag = String::new();
    let mut inside = false;
    for c in html.chars() {
        match c {
            '<' => {
                inside = true;
                tag.clear();
            }
            '>' if inside => {
                inside = false;
                let name = tag
                    .trim_start_matches('/')
                    .split(|c: char| !c.is_ascii_alphanumeric())
                    .next()
                    .unwrap_or("")
                    .to_ascii_lowercase();
                if matches!(name.as_str(), "br" | "div" | "p" | "li" | "tr")
                    && !text.is_empty()
                    && !text.ends_with('\n')
                {
                    text.push('\n');
                }
            }
            c if inside => tag.push(c),
            c => text.push(c),
        }
    }
    text.replace("&nbsp;", " ")
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&#39;", "'")
        .replace("&amp;", "&")
        .trim()
        .to_string()
}

impl TryFrom<OutgoingMessage> for ffi::OutgoingMessage {
    type Error = Error;

    fn try_from(message: OutgoingMessage) -> Result<Self> {
        let written = message.body.trim();
        let mut body = written.to_string();
        let signature = message.signature.filter(|html| !html.trim().is_empty());
        if let Some(text) = signature.as_deref().map(as_text).filter(|t| !t.is_empty()) {
            body.push_str("\n\n-- \n");
            body.push_str(&text);
        }
        if let Some(quoted) = &message.quoted {
            body.push_str("\n\n");
            body.push_str(quoted);
        }
        let html = ffi::message_html(
            ffi::text_to_html(written.to_string()),
            signature,
            message.quoted,
        );
        Ok(ffi::OutgoingMessage {
            to: message.to,
            cc: message.cc,
            bcc: message.bcc,
            subject: message.subject,
            body,
            html: Some(html),
            files: message
                .files
                .into_iter()
                .map(|file| ffi::OutgoingFile {
                    name: file.name,
                    mime: file.mime,
                    bytes: file.bytes.to_vec(),
                })
                .collect(),
            kept: message.kept.into_iter().map(Into::into).collect(),
            reply: message.reply.map(|reply| ffi::ReplyRef {
                thread_id: reply.thread_id,
                message_id: reply.message_id,
                references: reply.references,
            }),
            from: None,
            reply_to: None,
            protection: message
                .protection
                .map(|protection| {
                    Ok::<_, Error>(ffi::MessageProtection {
                        sign: protection.sign,
                        encrypt: protection.encrypt,
                        scheme: scheme_named(&protection.scheme)?,
                    })
                })
                .transpose()?,
            urgent: message.urgent,
        })
    }
}

/// What the composer opens with: a new message, an answer or a saved draft.
#[napi(object)]
pub struct Start {
    pub to: String,
    pub cc: String,
    pub bcc: String,
    pub subject: String,
    pub body: String,
    pub signature: Option<String>,
    pub quoted: Option<String>,
    pub kept: Vec<Attachment>,
    pub reply: Option<ReplyRef>,
    pub draft_id: Option<String>,
    /// None for an account with neither a certificate nor a key: then it cannot protect mail.
    pub protection: Option<Protection>,
    /// The address it starts from; none is the account's own.
    pub from: Option<String>,
    /// A draft saved as of high importance.
    pub urgent: bool,
}

/// The signature's HTML of mail from `from`. Memory only.
#[napi]
pub fn signature_of(account_id: String, from: Option<String>) -> Result<Option<String>> {
    Ok(engine()?
        .signature_for(account_id, from)
        .map(|signature| signature.html))
}

fn default_protection(
    engine: &ffi::Engine,
    account_id: &str,
) -> std::result::Result<Option<Protection>, HiTechCloudMailError> {
    let security = engine.account_security(account_id.to_string())?;
    Ok(security.scheme.map(|_| security.protection.into()))
}

/// A new message, with the account's signature, Always Bcc and what it asks for by default.
#[napi]
pub async fn start_message(account_id: String) -> Result<Start> {
    ask(move |engine| {
        let account = engine
            .accounts()
            .into_iter()
            .find(|account| account.id == account_id);
        let (from, always_bcc) = account
            .map(|account| (account.new_mail_from, account.always_bcc))
            .unwrap_or_default();
        let from = Some(from).filter(|from| !from.is_empty());
        Ok(Start {
            to: String::new(),
            cc: String::new(),
            bcc: always_bcc.join(", "),
            subject: String::new(),
            body: String::new(),
            signature: engine
                .signature_for(account_id.clone(), from.clone())
                .map(|signature| signature.html),
            quoted: None,
            kept: Vec::new(),
            reply: None,
            draft_id: None,
            protection: default_protection(engine, &account_id)?,
            from,
            urgent: false,
        })
    })
    .await
}

/// An answer to one message of a thread: `reply`, `replyAll` or `forward`. `date_text` is
/// the message's date as the app writes it.
#[napi]
pub async fn start_answer(
    account_id: String,
    thread_id: String,
    message_key: String,
    kind: String,
    date_text: String,
) -> Result<Start> {
    let kind = match kind.as_str() {
        "reply" => ffi::AnswerKind::Reply,
        "replyAll" => ffi::AnswerKind::ReplyAll,
        "forward" => ffi::AnswerKind::Forward,
        _ => return Err(Error::from_reason("invalid: There is no such answer.")),
    };
    ask(move |engine| {
        let id = account_id.clone();
        let start = if message_key.is_empty() {
            engine.start_answer(id, thread_id, kind, date_text)?
        } else {
            engine.start_answer_to(id, thread_id, message_key, kind, date_text)?
        };
        Ok(Start {
            to: start.to.join(", "),
            cc: start.cc.join(", "),
            bcc: start.bcc.join(", "),
            subject: start.subject,
            body: String::new(),
            signature: start.signature.map(|signature| signature.html),
            quoted: start.quoted,
            kept: start.kept.into_iter().map(Attachment::from).collect(),
            reply: start.reply.map(ReplyRef::from),
            draft_id: None,
            protection: default_protection(engine, &account_id)?,
            from: Some(start.from).filter(|from| !from.is_empty()),
            urgent: false,
        })
    })
    .await
}

/// A saved draft, to go on with. Its text only: formatting made elsewhere is not kept when
/// it is saved again here. Network.
#[napi]
pub async fn open_draft(account_id: String, thread_id: String) -> Result<Start> {
    ask(move |engine| {
        let draft = engine.draft_for_thread(account_id.clone(), thread_id)?;
        let protection = match draft.protection {
            Some(protection) => Some(protection.into()),
            None => default_protection(engine, &account_id)?.map(|asked| Protection {
                // It was saved asking for neither.
                sign: false,
                encrypt: false,
                ..asked
            }),
        };
        // Its signature is in its text already.
        Ok(Start {
            to: draft.to,
            cc: draft.cc,
            bcc: draft.bcc,
            subject: draft.subject,
            body: draft.body,
            signature: None,
            quoted: draft.quoted,
            kept: draft
                .attachments
                .into_iter()
                .map(Attachment::from)
                .collect(),
            reply: draft.reply.map(ReplyRef::from),
            draft_id: Some(draft.id),
            protection,
            from: draft.from.map(|from| from.address),
            urgent: draft.urgent,
        })
    })
    .await
}

/// Saves a draft, new or over `draft_id`: its id now. Network.
#[napi]
pub async fn save_draft(
    account_id: String,
    draft_id: Option<String>,
    message: OutgoingMessage,
) -> Result<String> {
    let from = message.from.clone();
    let message = message.try_into()?;
    ask(move |engine| {
        let message = from_address(engine, &account_id, message, from);
        engine
            .save_draft(account_id, draft_id, message)
            .map(|saved| saved.id)
    })
    .await
}

#[napi]
pub async fn delete_draft(account_id: String, draft_id: String) -> Result<()> {
    ask(move |engine| engine.delete_draft(account_id, draft_id)).await
}

/// Messages held for their undo time, by the number the app has for each.
#[derive(Default)]
struct Held {
    last: u32,
    sends: HashMap<u32, Arc<OutgoingSend>>,
}

static HELD: LazyLock<Mutex<Held>> = LazyLock::new(Mutex::default);

fn held() -> MutexGuard<'static, Held> {
    HELD.lock().unwrap_or_else(PoisonError::into_inner)
}

#[napi(object)]
pub struct HeldSend {
    pub id: u32,
    /// When to call `deliver`: until then `undo_send` takes it back.
    pub deliver_at_ms: i64,
}

/// Checks a message and holds it, kept on the device, until `deliver`. Disk.
#[napi]
pub async fn queue_send(
    account_id: String,
    message: OutgoingMessage,
    draft_id: Option<String>,
) -> Result<HeldSend> {
    let from = message.from.clone();
    let message = message.try_into()?;
    ask(move |engine| {
        let message = from_address(engine, &account_id, message, from);
        let send = engine.queue_send(account_id, message, draft_id)?;
        let deliver_at_ms = send.deliver_at_ms();
        let mut held = held();
        held.last = held.last.wrapping_add(1);
        let id = held.last;
        held.sends.insert(id, send);
        Ok(HeldSend { id, deliver_at_ms })
    })
    .await
}

/// Takes a held message back: whether it was still here. Disk.
#[napi]
pub async fn undo_send(id: u32) -> Result<bool> {
    on_a_thread(move || {
        let send = held().sends.remove(&id);
        Ok(send.is_some_and(|send| send.undo()))
    })
    .await
}

/// Sends a held message: `sent`, `waiting` for the connection (`catch_up` sends it),
/// `unsure` (it may have gone, and is never sent again by itself) or `gone` (undone). One the
/// server refused is taken back, so the app has the only copy, and is an error. Network.
#[napi]
pub async fn deliver(id: u32) -> Result<String> {
    let engine = engine()?.clone();
    on_a_thread(move || {
        let Some(send) = held().sends.remove(&id) else {
            return Ok("gone".into());
        };
        match send.deliver() {
            SendOutcome::Sent => Ok("sent".into()),
            SendOutcome::WaitingForConnection => {
                engine.wait_for_connection(send);
                Ok("waiting".into())
            }
            SendOutcome::MaybeSent { .. } => Ok("unsure".into()),
            SendOutcome::NotWaiting => Ok("gone".into()),
            SendOutcome::Refused { message } => {
                send.undo();
                Err(failure(HiTechCloudMailError::Invalid { message }))
            }
            SendOutcome::SignedOut => {
                let account_id = Some(send.account_id());
                send.undo();
                Err(failure(HiTechCloudMailError::SignedOut { account_id }))
            }
        }
    })
    .await
}

/// Sends what an earlier run of the app left unsent: once when the app starts. Network.
#[napi]
pub async fn resume_unsent(account_id: String) -> Result<()> {
    ask(move |engine| {
        for send in engine.unsent(account_id)?.to_send {
            if send.deliver() == SendOutcome::WaitingForConnection {
                engine.wait_for_connection(send);
            }
        }
        Ok(())
    })
    .await
}

#[napi(object)]
pub struct Scheduled {
    pub draft_id: String,
    pub at_ms: i64,
    pub subject: String,
}

impl From<ffi::ScheduledSend> for Scheduled {
    fn from(send: ffi::ScheduledSend) -> Self {
        Scheduled {
            draft_id: send.draft_id,
            at_ms: send.at_ms,
            subject: send.subject,
        }
    }
}

/// Saves a message in Drafts to go at `at_ms`, once the app runs then or after. Network.
#[napi]
pub async fn schedule_send(
    account_id: String,
    message: OutgoingMessage,
    draft_id: Option<String>,
    at_ms: i64,
) -> Result<Scheduled> {
    let from = message.from.clone();
    let message = message.try_into()?;
    ask(move |engine| {
        let message = from_address(engine, &account_id, message, from);
        engine
            .schedule_send(account_id, message, draft_id, at_ms)
            .map(Scheduled::from)
    })
    .await
}

/// The times offered to send later, for now.
#[napi]
pub fn send_later_times() -> Vec<i64> {
    let times = ffi::send_later_times();
    times.into_iter().map(|time| time.at_ms).collect()
}

#[napi]
pub async fn scheduled_sends(account_id: String) -> Result<Vec<Scheduled>> {
    ask(move |engine| {
        let sends = engine.scheduled_sends(account_id)?;
        Ok(sends.into_iter().map(Scheduled::from).collect())
    })
    .await
}

/// Takes a message off the send-later list: it stays in Drafts. Disk.
#[napi]
pub async fn cancel_scheduled(account_id: String, draft_id: String) -> Result<()> {
    ask(move |engine| engine.cancel_scheduled(account_id, draft_id)).await
}

/// Address suggestions for what is typed, best first, without those already there. Disk.
#[napi]
pub async fn suggest_contacts(
    account_id: String,
    query: String,
    present: Vec<String>,
) -> Result<Vec<crate::types::Person>> {
    ask(move |engine| {
        let people = engine.suggest_contacts(account_id, query, present)?;
        Ok(people.into_iter().map(Into::into).collect())
    })
    .await
}

#[cfg(test)]
mod tests {
    use super::*;

    fn message(body: &str) -> OutgoingMessage {
        OutgoingMessage {
            to: "a@example.com".into(),
            cc: String::new(),
            bcc: String::new(),
            subject: "Hi".into(),
            body: body.into(),
            signature: None,
            quoted: None,
            files: Vec::new(),
            kept: Vec::new(),
            reply: None,
            protection: None,
            from: None,
            urgent: false,
        }
    }

    #[test]
    fn high_importance_goes_with_the_message_only_when_asked() {
        let sent = |urgent| {
            ffi::OutgoingMessage::try_from(OutgoingMessage {
                urgent,
                ..message("x")
            })
            .unwrap()
            .urgent
        };
        assert!(sent(true));
        assert!(!sent(false));
    }

    #[test]
    fn mail_is_from_the_account_or_its_own_alias_only() {
        let account = |name: &str| ffi::Account {
            id: "a".into(),
            email: "me@example.com".into(),
            kind: ffi::AccountKind::Imap,
            is_default: true,
            aliases: vec![ffi::Alias {
                address: "Sales@example.com".into(),
                name: "Sales".into(),
                from_gmail: false,
                from_server: false,
                relay: String::new(),
                reply_to: String::new(),
                gmail_default: false,
                gmail_signature: false,
                unaligned: false,
            }],
            fastmail: false,
            jmap_password: false,
            reply_to: String::new(),
            gmail_signature: false,
            nickname: String::new(),
            color: None,
            space: String::new(),
            off: false,
            muted: false,
            always_bcc: Vec::new(),
            shared_mailboxes: Vec::new(),
            name: name.into(),
            default_from: String::new(),
            new_mail_from: String::new(),
            smtp_username: None,
        };
        let from = |name: &str, address| {
            sender(&account(name), address).map(|from| (from.name, from.address))
        };
        let own = Some(("An".to_string(), "me@example.com".to_string()));
        assert_eq!(
            from("An", Some("sales@example.com")),
            Some(("Sales".to_string(), "Sales@example.com".to_string()))
        );
        assert_eq!(from("An", Some("boss@example.com")), own);
        assert_eq!(from("An", None), own);
        assert_eq!(from("", None), None);
    }

    #[test]
    fn the_text_part_has_the_signature_and_then_the_quote() {
        let sent = ffi::OutgoingMessage::try_from(OutgoingMessage {
            signature: Some("<div>An &amp; co</div><div>Hanoi</div>".into()),
            quoted: Some("On Monday, B wrote:\n> one".into()),
            ..message("Yes <b>")
        })
        .unwrap();
        assert_eq!(
            sent.body,
            "Yes <b>\n\n-- \nAn & co\nHanoi\n\nOn Monday, B wrote:\n> one"
        );
        let html = sent.html.unwrap();
        assert!(html.contains("Yes &lt;b&gt;"), "{html}");
        assert!(html.find("Hanoi") < html.find("one"), "{html}");
    }

    #[test]
    fn an_empty_signature_adds_nothing() {
        let sent = ffi::OutgoingMessage::try_from(OutgoingMessage {
            signature: Some(" ".into()),
            ..message(" hello ")
        })
        .unwrap();
        assert_eq!(sent.body, "hello");
    }

    #[test]
    fn a_protection_that_is_none_is_refused() {
        let asked = |scheme: &str| {
            ffi::OutgoingMessage::try_from(OutgoingMessage {
                protection: Some(Protection {
                    sign: true,
                    encrypt: false,
                    scheme: scheme.into(),
                }),
                ..message("x")
            })
        };
        assert!(asked("smime").unwrap().protection.unwrap().sign);
        assert!(asked("rot13").is_err());
    }
}
