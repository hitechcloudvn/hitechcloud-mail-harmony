//! What an account is called and sends from, its folders, its notes and what it keeps here.

use hitechcloud_mail_ffi as ffi;
use napi_derive_ohos::napi;
use napi_ohos::{Error, Result};

use crate::ask;

/// Another address an account sends from.
#[napi(object)]
pub struct Alias {
    pub address: String,
    pub name: String,
    /// Kept by the provider: it is taken off there, not here.
    pub from_provider: bool,
}

impl From<ffi::Alias> for Alias {
    fn from(alias: ffi::Alias) -> Self {
        Alias {
            address: alias.address,
            name: alias.name,
            from_provider: alias.from_gmail || alias.from_server,
        }
    }
}

/// What the user calls an account; empty shows its address. Disk.
#[napi]
pub async fn set_nickname(account_id: String, nickname: String) -> Result<()> {
    ask(move |engine| engine.set_account_nickname(account_id, nickname)).await
}

/// The name mail from the account goes out with. Gmail uses its own instead. Disk.
#[napi]
pub async fn set_sender_name(account_id: String, name: String) -> Result<()> {
    ask(move |engine| engine.set_account_name(account_id, name)).await
}

#[napi]
pub async fn set_default_account(account_id: String) -> Result<()> {
    ask(move |engine| engine.set_default_account(account_id)).await
}

/// Turns an account on or off: off, it stays with its sign-in and settings but is not
/// checked, listed or sent from. Whether it is on now: the last one on stays on. Disk.
#[napi]
pub async fn turn_account(account_id: String, on: bool) -> Result<bool> {
    ask(move |engine| {
        if on {
            engine.turn_account_on(account_id)?;
            return Ok(true);
        }
        Ok(!engine.turn_account_off(account_id)?)
    })
    .await
}

/// Addresses that get a blind copy of every message, as typed: those kept. Disk.
#[napi]
pub async fn set_always_bcc(account_id: String, typed: String) -> Result<Vec<String>> {
    ask(move |engine| engine.set_always_bcc(account_id, typed_list(&typed))).await
}

fn typed_list(typed: &str) -> Vec<String> {
    typed
        .split([',', ';', '\n'])
        .map(str::trim)
        .filter(|one| !one.is_empty())
        .map(str::to_string)
        .collect()
}

#[napi]
pub async fn add_alias(account_id: String, address: String, name: String) -> Result<()> {
    ask(move |engine| engine.add_alias(account_id, address.trim().into(), name)).await
}

#[napi]
pub async fn remove_alias(account_id: String, address: String) -> Result<()> {
    ask(move |engine| engine.remove_alias(account_id, address)).await
}

/// The addresses the provider lets the account send from, read again. Network.
#[napi]
pub async fn refresh_aliases(account_id: String) -> Result<Vec<Alias>> {
    ask(move |engine| {
        let aliases = engine.refresh_aliases(account_id)?;
        Ok(aliases.into_iter().map(Alias::from).collect())
    })
    .await
}

/// How many bytes an account's mail takes on this device. Disk.
#[napi]
pub async fn account_storage(account_id: String) -> Result<i64> {
    ask(move |engine| {
        let kept = engine.storage();
        let bytes = kept
            .iter()
            .find(|one| one.account_id == account_id)
            .map_or(0, |one| one.bytes);
        Ok(i64::try_from(bytes).unwrap_or(i64::MAX))
    })
    .await
}

/// Takes an account's kept mail off this device; it is read from the server again. Disk.
#[napi]
pub async fn clear_account_mail(account_id: String) -> Result<()> {
    ask(move |engine| engine.clear_account_mail(account_id)).await
}

// ---------------------------------------------------------------- folders

/// A folder or label of the user's.
#[napi(object)]
pub struct Folder {
    pub id: String,
    /// Its whole path: `Parent/Child`.
    pub name: String,
    /// The mail in it stays when it is deleted, as a label's does: a folder's goes with it.
    pub keeps_mail: bool,
}

/// Whether deleting any of the account's folders leaves its mail: they are labels. So they are
/// on Gmail's servers too when it is signed in to with a password; the engine names none of
/// their Trash or Sent (`roles`), as it does of any other server's.
fn has_labels(kind: ffi::AccountKind, email: &str, roles: &[ffi::RoleFolder]) -> bool {
    match kind {
        ffi::AccountKind::Gmail | ffi::AccountKind::Jmap => true,
        ffi::AccountKind::Microsoft => false,
        ffi::AccountKind::Imap => {
            let email = email.to_lowercase();
            (email.ends_with("@gmail.com") || email.ends_with("@googlemail.com"))
                && roles.iter().all(|role| role.server_label_id.is_none())
        }
    }
}

/// Those the user can rename and delete: not a shared mailbox's, the server's own, or tags.
fn own_folders(labels: Vec<ffi::Label>, all_keep_mail: bool) -> Vec<Folder> {
    labels
        .into_iter()
        .filter(|label| label.shared.is_none() && !label.fixed && !label.tag)
        .map(|label| Folder {
            // Proton Mail Bridge's stay in All Mail.
            keeps_mail: all_keep_mail || label.proton.is_some(),
            id: label.id,
            name: label.name,
        })
        .collect()
}

/// The account's folders, or labels. Network.
#[napi]
pub async fn folders(account_id: String) -> Result<Vec<Folder>> {
    ask(move |engine| {
        let labels = engine.labels(account_id.clone())?;
        let account = engine.accounts().into_iter().find(|a| a.id == account_id);
        let keep = match account {
            Some(account) if account.kind == ffi::AccountKind::Imap => engine
                .role_folders(account_id)
                .is_ok_and(|roles| has_labels(account.kind, &account.email, &roles)),
            Some(account) => has_labels(account.kind, &account.email, &[]),
            None => false,
        };
        Ok(own_folders(labels, keep))
    })
    .await
}

/// Makes a folder; `Parent/Child` makes it inside Parent. Network.
#[napi]
pub async fn create_folder(account_id: String, name: String) -> Result<()> {
    ask(move |engine| engine.create_label(account_id, name).map(|_| ())).await
}

/// Renames a folder by its path: those inside it move along. Network.
#[napi]
pub async fn rename_folder(account_id: String, folder_id: String, name: String) -> Result<()> {
    if name.trim().is_empty() {
        return Err(Error::from_reason("invalid: A folder needs a name."));
    }
    ask(move |engine| engine.rename_label(account_id, folder_id, name)).await
}

#[napi]
pub async fn delete_folder(account_id: String, folder_id: String) -> Result<()> {
    ask(move |engine| engine.delete_label(account_id, folder_id)).await
}

// ---------------------------------------------------------------- notes

/// A note, with the conversation it is on.
#[napi(object)]
pub struct NoteRow {
    pub account_id: String,
    pub thread_id: String,
    pub subject: String,
    pub text: String,
    pub updated_ms: i64,
}

/// The notes with every word of `query` (all of them when it is blank), of one account or of
/// all, newest first. Disk.
#[napi]
pub async fn search_notes(account_id: Option<String>, query: String) -> Result<Vec<NoteRow>> {
    ask(move |engine| {
        let accounts = match account_id {
            Some(id) => vec![id],
            None => {
                let all = engine.accounts();
                all.into_iter()
                    .filter(|account| !account.off)
                    .map(|account| account.id)
                    .collect()
            }
        };
        let mut found = Vec::new();
        for account in accounts {
            for note in engine.search_notes(account.clone(), query.clone())? {
                found.push(NoteRow {
                    account_id: account.clone(),
                    thread_id: note.thread_id,
                    subject: note.subject,
                    text: note.text,
                    updated_ms: note.updated_ms,
                });
            }
        }
        found.sort_by_key(|note| std::cmp::Reverse(note.updated_ms));
        Ok(found)
    })
    .await
}

// ---------------------------------------------------------------- counts and undo

/// How many conversations of a mailbox are unread (of Drafts, how many there are).
#[napi(object)]
pub struct MailboxCount {
    /// As `mailboxes` names it.
    pub mailbox: String,
    pub count: u32,
}

/// The mailboxes with a number beside them, and the engine's names for them.
const COUNTED: [(&str, &str); 3] = [("inbox", "INBOX"), ("drafts", "DRAFT"), ("spam", "SPAM")];
/// The most folders counted: each may be a question to the server.
const MOST_COUNTED: usize = 50;

fn counted(count: ffi::LabelCount) -> Option<MailboxCount> {
    let known = COUNTED.iter().find(|(_, id)| *id == count.label_id);
    let number = match known {
        Some(("drafts", _)) => count.total,
        _ => count.unread,
    };
    (number > 0).then(|| MailboxCount {
        mailbox: match known {
            Some((name, _)) => (*name).into(),
            None => format!("label:{}", count.label_id),
        },
        count: number,
    })
}

/// The numbers beside an account's mailboxes, those above 0: as last counted, or counted now
/// with `look` (network).
#[napi]
pub async fn mailbox_counts(account_id: String, look: bool) -> Result<Vec<MailboxCount>> {
    ask(move |engine| {
        let counts = if look {
            let mut ids: Vec<String> = COUNTED.iter().map(|(_, id)| (*id).into()).collect();
            let folders = engine.mailboxes(account_id.clone())?;
            ids.extend(
                folders
                    .into_iter()
                    .filter_map(|entry| match entry.mailbox {
                        ffi::Mailbox::Label { id } => Some(id),
                        _ => None,
                    })
                    .take(MOST_COUNTED),
            );
            engine.counts(account_id, ids)?
        } else {
            engine.cached_counts(account_id)?
        };
        Ok(counts.into_iter().filter_map(counted).collect())
    })
    .await
}

/// The action that undoes `action`; none when there is none.
#[napi]
pub fn undoing(action: String) -> Result<Option<String>> {
    let undone = ffi::undo_action(crate::types::action_named(&action)?);
    Ok(undone.and_then(crate::types::action_name))
}

// ---------------------------------------------------------------- links

/// A `mailto:` link as a message to write.
#[napi(object)]
pub struct Mailto {
    pub to: String,
    pub cc: String,
    pub bcc: String,
    pub subject: String,
    pub body: String,
}

/// `None` when it is no `mailto:` link. Nothing is sent: it only fills the composer.
#[napi]
pub fn parse_mailto(link: String) -> Option<Mailto> {
    let found = ffi::parse_mailto(link)?;
    Some(Mailto {
        to: found.to.join(", "),
        cc: found.cc.join(", "),
        bcc: found.bcc.join(", "),
        subject: found.subject,
        body: found.body,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn typed_addresses_are_told_apart() {
        assert_eq!(
            typed_list(" a@x.vn, b@x.vn;\nc@x.vn ,"),
            ["a@x.vn", "b@x.vn", "c@x.vn"]
        );
        assert!(typed_list(" , ").is_empty());
    }

    #[test]
    fn only_the_users_own_folders_can_be_changed() {
        let label = |id: &str, fixed, tag| ffi::Label {
            id: id.into(),
            name: id.into(),
            color: None,
            proton: None,
            shared: None,
            fixed,
            tag,
        };
        let bridge = ffi::Label {
            proton: Some(ffi::ProtonPlace::Folders),
            ..label("Folders/Home", false, false)
        };
        let listed = vec![
            label("Work", false, false),
            label("Ads", true, false),
            label("$todo", false, true),
            bridge,
        ];
        let kept = own_folders(listed.clone(), false);
        assert_eq!(kept.len(), 2);
        assert_eq!(kept[0].name, "Work");
        assert!(!kept[0].keeps_mail && kept[1].keeps_mail);
        assert!(own_folders(listed, true).iter().all(|one| one.keeps_mail));
    }

    #[test]
    fn deleting_a_folder_keeps_its_mail_only_where_it_is_a_label() {
        use ffi::AccountKind::{Gmail, Imap, Jmap, Microsoft};
        assert!(has_labels(Gmail, "ana@example.org", &[]));
        assert!(has_labels(Jmap, "ana@example.org", &[]));
        assert!(!has_labels(Microsoft, "ana@outlook.com", &[]));
        assert!(!has_labels(Imap, "ana@example.org", &[]));
        assert!(!has_labels(Imap, "ana@gmail.com.example.org", &[]));
        assert!(has_labels(Imap, "Ana@Gmail.com", &[]));
    }

    #[test]
    fn drafts_are_counted_whole_and_the_rest_unread() {
        let count = |id: &str, unread, total| {
            counted(ffi::LabelCount {
                label_id: id.into(),
                unread,
                total,
            })
            .map(|count| (count.mailbox, count.count))
        };
        assert_eq!(count("INBOX", 3, 9), Some(("inbox".into(), 3)));
        assert_eq!(count("DRAFT", 0, 2), Some(("drafts".into(), 2)));
        assert_eq!(count("Work", 1, 5), Some(("label:Work".into(), 1)));
        assert_eq!(count("Work", 0, 5), None);
    }

    #[test]
    fn what_can_be_undone_is() {
        let undone = |action: &str| undoing(action.into()).unwrap();
        assert_eq!(undone("done").as_deref(), Some("moveToInbox"));
        assert_eq!(undone("trash").as_deref(), Some("untrash"));
        assert_eq!(undone("spam").as_deref(), Some("notSpam"));
        assert_eq!(undone("markRead"), None);
        assert!(undoing("explode".into()).is_err());
    }

    #[test]
    fn a_mailto_link_fills_the_composer() {
        let link = "mailto:an@example.com,binh@example.com?subject=Xin%20ch%C3%A0o&cc=c@example.com&body=Hi";
        let draft = parse_mailto(link.into()).unwrap();
        assert_eq!(draft.to, "an@example.com, binh@example.com");
        assert_eq!(
            (draft.cc.as_str(), draft.body.as_str()),
            ("c@example.com", "Hi")
        );
        assert_eq!(draft.subject, "Xin chào");
        assert!(parse_mailto("https://example.com".into()).is_none());
    }
}
