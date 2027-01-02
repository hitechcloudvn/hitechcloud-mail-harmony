//! The mail engine as a Node-API module for the ArkTS app: `hitechcloud-mail-ffi` with plain
//! records and promises. Everything here is a translation; what mail means is the engine's.
//!
//! Every call that reads the disk or the network runs on its own thread and gives a promise,
//! so the interface never waits. A failure rejects with `kind: words to show` (`failure`).

pub mod accounts;
#[cfg(target_env = "ohos")]
mod asset;
pub mod compose;
#[cfg(test)]
mod no_runtime;
pub mod settings;
#[cfg(test)]
mod testing;
pub mod tidying;
pub mod types;

use std::sync::{Arc, OnceLock};

use hitechcloud_mail_ffi::{Engine, EngineConfig, HiTechCloudMailError, Mailbox, SecretStore};
use napi_derive_ohos::napi;
use napi_ohos::bindgen_prelude::{Uint8Array, spawn_blocking};
use napi_ohos::{Error, Result};

use types::*;

static ENGINE: OnceLock<Arc<Engine>> = OnceLock::new();

fn engine() -> Result<&'static Arc<Engine>> {
    ENGINE
        .get()
        .ok_or_else(|| Error::from_reason("closed: The mail engine is not open."))
}

/// `kind: words`, for the app to tell them apart without reading the words.
fn failure(error: HiTechCloudMailError) -> Error {
    let kind = match &error {
        HiTechCloudMailError::SignedOut { .. } => "signedOut",
        HiTechCloudMailError::NeedsAppPassword { .. } => "needsAppPassword",
        HiTechCloudMailError::Offline => "offline",
        HiTechCloudMailError::NotFound => "notFound",
        HiTechCloudMailError::Busy => "busy",
        HiTechCloudMailError::Keychain { .. } => "keychain",
        HiTechCloudMailError::CertificateName { .. } => "certificate",
        HiTechCloudMailError::Invalid { .. } => "invalid",
        _ => "failed",
    };
    Error::from_reason(format!("{kind}: {error}"))
}

/// Runs `work` on a thread that may wait. One that panics is an error, not a crash.
async fn on_a_thread<T: Send + 'static>(
    work: impl FnOnce() -> Result<T> + Send + 'static,
) -> Result<T> {
    spawn_blocking(work)
        .await
        .map_err(|_| Error::from_reason("failed: Something went wrong in the mail engine."))?
}

/// `work` with the open engine, on a thread that may wait.
async fn ask<T: Send + 'static>(
    work: impl FnOnce(&Engine) -> std::result::Result<T, HiTechCloudMailError> + Send + 'static,
) -> Result<T> {
    let engine = engine()?.clone();
    on_a_thread(move || work(&engine).map_err(failure)).await
}

fn secrets() -> Option<Arc<dyn SecretStore>> {
    #[cfg(target_env = "ohos")]
    return Some(Arc::new(asset::AssetStore));
    #[cfg(not(target_env = "ohos"))]
    None
}

/// The engine's client id for signing in through HiTechCloud ID.
const HITECHCLOUD_ID: &str = "hitechcloud-mail";

/// The engine's version.
#[napi]
pub fn core_version() -> String {
    hitechcloud_mail_ffi::core_version()
}

/// Opens the engine in the app's own folders, once per process: again does nothing.
#[napi]
pub async fn open(data_dir: String, cache_dir: String) -> Result<()> {
    on_a_thread(move || {
        static OPENING: std::sync::Mutex<()> = std::sync::Mutex::new(());
        let _one = OPENING
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if ENGINE.get().is_some() {
            return Ok(());
        }
        // Google and Microsoft sign in through HiTechCloud ID, which has the clients.
        let config = EngineConfig {
            google_client_id: Some(HITECHCLOUD_ID.into()),
            google_client_secret: None,
            microsoft_client_id: Some(HITECHCLOUD_ID.into()),
            push: false,
            inbox_categories: false,
        };
        let engine = Engine::new(config, data_dir, cache_dir, secrets()).map_err(failure)?;
        let _ = ENGINE.set(engine);
        Ok(())
    })
    .await
}

/// Writes what is waiting to be written: when the app goes to the background.
#[napi]
pub async fn flush() -> Result<bool> {
    ask(|engine| Ok(engine.flush())).await
}

#[napi]
pub fn accounts() -> Result<Vec<Account>> {
    Ok(engine()?
        .accounts()
        .into_iter()
        .map(Account::from)
        .collect())
}

/// An address's servers, looked up. Network.
#[napi]
pub async fn discover_servers(email: String) -> Result<Discovery> {
    ask(move |engine| engine.discover_servers(email).map(Discovery::from)).await
}

/// Adds an account once both servers take the password. Network.
#[napi]
pub async fn add_imap_account(
    email: String,
    servers: MailServers,
    password: String,
) -> Result<Account> {
    let servers = servers.try_into()?;
    ask(move |engine| {
        engine
            .add_imap_account(email, servers, password)
            .map(Account::from)
    })
    .await
}

/// Takes an account off this device: its mail stays on its server.
#[napi]
pub async fn remove_account(account_id: String) -> Result<()> {
    ask(move |engine| engine.remove_account(account_id)).await
}

#[napi]
pub async fn mailboxes(account_id: String) -> Result<Vec<MailboxEntry>> {
    ask(move |engine| {
        let entries = engine.mailboxes(account_id)?;
        Ok(entries
            .into_iter()
            .filter_map(MailboxEntry::shown)
            .collect())
    })
    .await
}

/// A mailbox as kept on the device. Disk.
#[napi]
pub async fn cached_threads(account_id: String, mailbox: String) -> Result<Vec<ThreadRow>> {
    let mailbox = mailbox_named(&mailbox)?;
    ask(move |engine| {
        let rows = engine.cached_threads(account_id.clone(), mailbox.clone())?;
        Ok(listed(engine, Some(&account_id), mailbox, rows))
    })
    .await
}

/// A mailbox brought up to date: the whole list, to replace the one shown. Network.
#[napi]
pub async fn refresh_mailbox(account_id: String, mailbox: String) -> Result<ThreadPage> {
    let mailbox = mailbox_named(&mailbox)?;
    ask(move |engine| {
        let page = engine.refresh_mailbox(account_id.clone(), mailbox.clone())?;
        Ok(ThreadPage {
            threads: listed(engine, Some(&account_id), mailbox, page.threads),
            next_page: page.next_page,
        })
    })
    .await
}

/// The page after what is listed, to add to it. Network.
#[napi]
pub async fn load_more(account_id: String, mailbox: String, page: String) -> Result<ThreadPage> {
    let mailbox = mailbox_named(&mailbox)?;
    ask(move |engine| {
        let page = engine.load_more(account_id.clone(), mailbox.clone(), page)?;
        Ok(ThreadPage {
            threads: listed(engine, Some(&account_id), mailbox, page.threads),
            next_page: page.next_page,
        })
    })
    .await
}

#[napi]
pub async fn search(account_id: String, query: String, page: Option<String>) -> Result<ThreadPage> {
    ask(move |engine| {
        engine
            .search(account_id, query, page, 50)
            .map(ThreadPage::from)
    })
    .await
}

/// A thread as kept on the device, if its messages are. Disk.
#[napi]
pub async fn cached_thread(
    account_id: String,
    thread_id: String,
    subject: String,
) -> Result<Option<MailThread>> {
    ask(move |engine| {
        let thread = engine.cached_thread(account_id, thread_id)?;
        Ok(thread.map(|thread| MailThread::of(thread, subject)))
    })
    .await
}

/// `subject` is the thread's, as listed: a sign-in code may be named there.
#[napi]
pub async fn read_thread(
    account_id: String,
    thread_id: String,
    subject: String,
) -> Result<MailThread> {
    ask(move |engine| {
        engine
            .read_thread(account_id, thread_id)
            .map(|thread| MailThread::of(thread, subject))
    })
    .await
}

/// Done, star, read and the like: `true` when made, `false` when it waits for the
/// connection. Network.
#[napi]
pub async fn apply(account_id: String, thread_id: String, action: String) -> Result<bool> {
    let action = action_named(&action)?;
    ask(move |engine| {
        let outcome = engine.apply(account_id, thread_id, action)?;
        Ok(matches!(outcome, hitechcloud_mail_ffi::ActionOutcome::Done))
    })
    .await
}

/// The sender's picture, `None` when there is none to show. Network the first time.
#[napi]
pub async fn sender_picture(
    address: String,
    authenticity: String,
    pixels: u32,
) -> Result<Option<SenderPicture>> {
    let authenticity = authenticity_named(&authenticity);
    ask(move |engine| {
        let picture = engine.sender_picture(address, authenticity, pixels)?;
        Ok(picture.map(SenderPicture::from))
    })
    .await
}

#[napi]
pub async fn download_attachment(
    account_id: String,
    message_id: String,
    attachment_id: String,
) -> Result<Uint8Array> {
    ask(move |engine| {
        engine
            .download_attachment(account_id, message_id, attachment_id)
            .map(Uint8Array::from)
    })
    .await
}

/// Makes the changes and sends the messages that waited for the connection, and filters the
/// mail that came. Network.
#[napi]
pub async fn catch_up(account_id: String) -> Result<()> {
    ask(move |engine| {
        engine.catch_up(account_id.clone())?;
        engine.sweep_filters(account_id).map(|_| ())
    })
    .await
}

/// Every account's inbox together, as kept. Disk.
#[napi]
pub async fn cached_all_inboxes() -> Result<Vec<ThreadRow>> {
    ask(|engine| {
        let rows = engine.cached_all_inboxes()?;
        Ok(listed(engine, None, Mailbox::Inbox, rows))
    })
    .await
}

/// The newest `per_account` threads of every account's inbox. Network.
#[napi]
pub async fn all_inboxes(per_account: u32) -> Result<AllInboxes> {
    ask(move |engine| {
        let page = engine.all_inboxes(per_account)?;
        Ok(AllInboxes {
            threads: listed(engine, None, Mailbox::Inbox, page.threads),
            failed_accounts: page.failed_accounts,
        })
    })
    .await
}

/// The times offered to snooze until, for now.
#[napi]
pub fn snooze_times() -> Vec<SnoozeTime> {
    let times = hitechcloud_mail_ffi::snooze_times();
    times.into_iter().map(SnoozeTime::from).collect()
}

#[napi]
pub async fn snooze(
    account_id: String,
    thread_id: String,
    until_ms: i64,
    only_if_no_reply: bool,
) -> Result<()> {
    ask(move |engine| engine.snooze(account_id, thread_id, until_ms, only_if_no_reply)).await
}

/// Back in the inbox now. Network.
#[napi]
pub async fn unsnooze(account_id: String, thread_id: String) -> Result<()> {
    ask(move |engine| engine.unsnooze(account_id, thread_id)).await
}

/// What is due: snoozed mail back in the inbox and messages to send later sent. Whether any
/// came back. Network.
#[napi]
pub async fn do_due(account_id: String) -> Result<bool> {
    ask(move |engine| {
        engine.send_due(account_id.clone())?;
        Ok(!engine.wake_due(account_id)?.is_empty())
    })
    .await
}

/// Leaves a mailing list by asking the list itself, without opening its page: whether it took
/// the request; when not, its page may still do it. `link` is a message's `unsubscribe`, and
/// only of one with `one_click`, when the user asked for it: the sender learns that the mail
/// was read. Network.
#[napi]
pub async fn leave_list(link: String) -> Result<bool> {
    on_a_thread(move || {
        let left = hitechcloud_mail_ffi::leave_mailing_list(link).map_err(failure)?;
        Ok(matches!(left, hitechcloud_mail_ffi::LeftList::Left))
    })
    .await
}

/// Blocks a sender: their mail leaves the inbox, now and from now on. Network.
#[napi]
pub async fn block_sender(account_id: String, address: String) -> Result<()> {
    ask(move |engine| {
        engine.block_sender(
            account_id,
            address,
            None,
            hitechcloud_mail_ffi::Mailbox::Inbox,
        )
    })
    .await
}

#[napi]
pub async fn unblock_sender(account_id: String, address: String) -> Result<()> {
    ask(move |engine| engine.unblock_sender(account_id, address, None)).await
}

#[napi]
pub async fn blocked_senders(account_id: String) -> Result<Vec<String>> {
    ask(move |engine| engine.blocked_senders(account_id)).await
}

/// Moves a thread from `from` to a label or folder (`label:<id>`). Network.
#[napi]
pub async fn move_to(
    account_id: String,
    thread_id: String,
    to: String,
    from: String,
) -> Result<()> {
    let from = mailbox_named(&from)?;
    let hitechcloud_mail_ffi::Mailbox::Label { id } = mailbox_named(&to)? else {
        return Err(Error::from_reason("invalid: Choose a folder."));
    };
    ask(move |engine| engine.move_to_label(account_id, thread_id, id, from)).await
}
