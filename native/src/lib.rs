//! The mail engine as a Node-API module for the ArkTS app: `hitechcloud-mail-ffi` with plain
//! records and promises. Everything here is a translation; what mail means is the engine's.
//!
//! Every call that reads the disk or the network runs on its own thread and gives a promise,
//! so the interface never waits. A failure rejects with `kind: words to show` (`failure`).

#[cfg(target_env = "ohos")]
mod asset;
mod types;

use std::sync::{Arc, OnceLock};

use hitechcloud_mail_ffi::{Engine, EngineConfig, HiTechCloudMailError, SecretStore};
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
        // No Google or Microsoft client: those sign-ins are not in this app yet.
        let config = EngineConfig {
            google_client_id: None,
            google_client_secret: None,
            microsoft_client_id: None,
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
        let rows = engine.cached_threads(account_id, mailbox)?;
        Ok(rows.into_iter().map(ThreadRow::from).collect())
    })
    .await
}

/// A mailbox brought up to date: the whole list, to replace the one shown. Network.
#[napi]
pub async fn refresh_mailbox(account_id: String, mailbox: String) -> Result<ThreadPage> {
    let mailbox = mailbox_named(&mailbox)?;
    ask(move |engine| {
        engine
            .refresh_mailbox(account_id, mailbox)
            .map(ThreadPage::from)
    })
    .await
}

/// The page after what is listed, to add to it. Network.
#[napi]
pub async fn load_more(account_id: String, mailbox: String, page: String) -> Result<ThreadPage> {
    let mailbox = mailbox_named(&mailbox)?;
    ask(move |engine| {
        engine
            .load_more(account_id, mailbox, page)
            .map(ThreadPage::from)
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
pub async fn cached_thread(account_id: String, thread_id: String) -> Result<Option<MailThread>> {
    ask(move |engine| {
        let thread = engine.cached_thread(account_id, thread_id)?;
        Ok(thread.map(MailThread::from))
    })
    .await
}

#[napi]
pub async fn read_thread(account_id: String, thread_id: String) -> Result<MailThread> {
    ask(move |engine| {
        engine
            .read_thread(account_id, thread_id)
            .map(MailThread::from)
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

/// Sends a message: `sent`, `waiting` for the connection (`catch_up` sends it), or `unsure`
/// (it may have gone: never sent again by itself). A message the server refused is taken
/// back, so the app still has the only one, and is an error. Network.
#[napi]
pub async fn send(account_id: String, message: OutgoingMessage) -> Result<String> {
    ask(move |engine| {
        use hitechcloud_mail_ffi::SendOutcome;
        let send = engine.queue_send(account_id.clone(), message.into(), None)?;
        match send.deliver() {
            SendOutcome::Sent => Ok("sent".into()),
            SendOutcome::WaitingForConnection => {
                engine.wait_for_connection(send);
                Ok("waiting".into())
            }
            SendOutcome::MaybeSent { .. } | SendOutcome::NotWaiting => Ok("unsure".into()),
            SendOutcome::Refused { message } => {
                send.undo();
                Err(HiTechCloudMailError::Invalid { message })
            }
            SendOutcome::SignedOut => {
                send.undo();
                Err(HiTechCloudMailError::SignedOut {
                    account_id: Some(account_id),
                })
            }
        }
    })
    .await
}

/// Makes the changes and sends the messages that waited for the connection. Network.
#[napi]
pub async fn catch_up(account_id: String) -> Result<()> {
    ask(move |engine| engine.catch_up(account_id).map(|_| ())).await
}

/// Sends what an earlier run of the app left unsent: once when the app starts. Network.
#[napi]
pub async fn resume_unsent(account_id: String) -> Result<()> {
    ask(move |engine| {
        for send in engine.unsent(account_id)?.to_send {
            if send.deliver() == hitechcloud_mail_ffi::SendOutcome::WaitingForConnection {
                engine.wait_for_connection(send);
            }
        }
        Ok(())
    })
    .await
}
