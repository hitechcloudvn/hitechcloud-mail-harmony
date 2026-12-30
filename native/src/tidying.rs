//! Keeping mail in order: many conversations at once, filters, Gatekeeper, notes, templates,
//! and what is set up here as a file.

use hitechcloud_mail_ffi::{self as ffi, HiTechCloudMailError};
use napi_derive_ohos::napi;
use napi_ohos::bindgen_prelude::Uint8Array;
use napi_ohos::{Error, Result};

use crate::ask;
use crate::types::{Account, ThreadRow, action_named};

/// The most conversations changed in one request.
const BATCH: usize = 200;

/// `apply` for many conversations of one account: the ids of those it could not be made for.
/// Network.
#[napi]
pub async fn apply_many(
    account_id: String,
    thread_ids: Vec<String>,
    action: String,
) -> Result<Vec<String>> {
    let action = action_named(&action)?;
    ask(move |engine| {
        let mut failed = Vec::new();
        for (at, batch) in thread_ids.chunks(BATCH).enumerate() {
            match engine.apply_many(account_id.clone(), batch.to_vec(), action) {
                Ok(outcomes) => failed.extend(refused(batch, &outcomes)),
                // Nothing was changed yet: why is worth more than which.
                Err(error) if at == 0 => return Err(error),
                Err(_) => failed.extend_from_slice(batch),
            }
        }
        Ok(failed)
    })
    .await
}

fn refused(ids: &[String], outcomes: &[ffi::ThreadOutcome]) -> Vec<String> {
    ids.iter()
        .zip(outcomes)
        .filter(|(_, outcome)| matches!(outcome, ffi::ThreadOutcome::Failed { .. }))
        .map(|(id, _)| id.clone())
        .collect()
}

/// Deletes all of `trash` or `spam` for good: how many. Network.
#[napi]
pub async fn empty_bin(account_id: String, mailbox: String) -> Result<u32> {
    let bin = match mailbox.as_str() {
        "trash" => ffi::MessageBin::Trash,
        "spam" => ffi::MessageBin::Spam,
        _ => {
            return Err(Error::from_reason(
                "invalid: Only Trash and Spam can be emptied.",
            ));
        }
    };
    ask(move |engine| engine.empty_bin(account_id, bin)).await
}

// ---------------------------------------------------------------- Gatekeeper

#[napi]
pub async fn gatekeeper_on(account_id: String) -> Result<bool> {
    ask(move |engine| engine.screener_on(account_id)).await
}

/// Turned off, what waited is in the inbox again. Disk.
#[napi]
pub async fn set_gatekeeper(account_id: String, on: bool) -> Result<()> {
    ask(move |engine| engine.set_screener(account_id, on)).await
}

/// Mail from people not known yet, of one account or all: as last looked up, or looked up
/// now with `look` (network).
#[napi]
pub async fn gatekeeper_waiting(account_id: Option<String>, look: bool) -> Result<Vec<ThreadRow>> {
    ask(move |engine| {
        let rows = if look {
            engine.check_screener(account_id)?
        } else {
            engine.screener_waiting(account_id)?
        };
        Ok(rows.into_iter().map(ThreadRow::from).collect())
    })
    .await
}

/// Lets a sender's mail into the inbox, or blocks them. What waited is filtered as new mail
/// is. Network to block.
#[napi]
pub async fn answer_sender(account_id: String, address: String, let_in: bool) -> Result<()> {
    ask(move |engine| {
        if !let_in {
            return engine.block_waiting_sender(account_id, address);
        }
        engine.let_sender_in(account_id.clone(), address)?;
        // They are let in all the same; the next check filters it.
        let _ = engine.sweep_filters(account_id);
        Ok(())
    })
    .await
}

#[napi]
pub async fn undo_sender_answer(account_id: String, address: String) -> Result<()> {
    ask(move |engine| engine.undo_sender_answer(account_id, address)).await
}

// ---------------------------------------------------------------- filters

/// What to do with new mail that a search matches.
#[napi(object)]
pub struct Filter {
    /// Empty for a new one.
    pub id: String,
    pub query: String,
    pub archive: bool,
    pub mark_read: bool,
    pub star: bool,
    pub trash: bool,
    /// The label to add or folder to move to, as a mailbox: `label:<id>`.
    pub folder: Option<String>,
}

const LABEL: &str = "label:";

impl From<ffi::MailFilter> for Filter {
    fn from(filter: ffi::MailFilter) -> Self {
        let folder = filter.move_to.or(filter.label_ids.into_iter().next());
        Filter {
            id: filter.id,
            query: filter.query,
            archive: filter.archive,
            mark_read: filter.mark_read,
            star: filter.star,
            trash: filter.trash,
            folder: folder.map(|id| format!("{LABEL}{id}")),
        }
    }
}

/// As the engine keeps it, over the one it was (`before`): labels this app shows only the
/// first of stay.
fn filter_to_keep(filter: Filter, before: Option<ffi::MailFilter>, moves: bool) -> ffi::MailFilter {
    let before = before.unwrap_or_default();
    let folder = filter
        .folder
        .as_deref()
        .and_then(|folder| folder.strip_prefix(LABEL))
        .map(str::to_string);
    let kept = before.move_to.as_ref().or(before.label_ids.first());
    let same = kept == folder.as_ref();
    let (label_ids, move_to) = match folder {
        _ if same => (before.label_ids, before.move_to),
        Some(id) if moves => (Vec::new(), Some(id)),
        Some(id) => (vec![id], None),
        None => (Vec::new(), None),
    };
    ffi::MailFilter {
        id: filter.id,
        query: filter.query.trim().into(),
        archive: filter.archive,
        mark_read: filter.mark_read,
        star: filter.star,
        trash: filter.trash,
        label_ids,
        move_to,
        made_ms: before.made_ms,
    }
}

#[napi]
pub async fn filters(account_id: String) -> Result<Vec<Filter>> {
    ask(move |engine| {
        let filters = engine.filters(account_id)?;
        Ok(filters.into_iter().map(Filter::from).collect())
    })
    .await
}

/// Saves a filter for mail that comes from now on, as it is kept. One that cannot be kept is
/// an error of the kind `filterNoSearch`, `filterGmailOnly`, `filterEverything`,
/// `filterNoAction` or `filterTooMany`. Disk.
#[napi]
pub async fn save_filter(account_id: String, filter: Filter) -> Result<Filter> {
    let engine = crate::engine()?.clone();
    crate::on_a_thread(move || {
        let before = engine
            .filters(account_id.clone())
            .map_err(crate::failure)?
            .into_iter()
            .find(|one| !filter.id.is_empty() && one.id == filter.id);
        let moves = engine
            .folders_only(account_id.clone())
            .map_err(crate::failure)?;
        let filter = filter_to_keep(filter, before, moves);
        let problem = engine
            .filter_problem(account_id.clone(), filter.clone())
            .map_err(crate::failure)?;
        if let Some(problem) = problem {
            return Err(Error::from_reason(problem_words(problem)));
        }
        engine
            .save_filter(account_id, filter)
            .map(Filter::from)
            .map_err(crate::failure)
    })
    .await
}

/// Does what a saved filter does to the mail already there: how many conversations it
/// changed. Network.
#[napi]
pub async fn apply_filter(account_id: String, filter_id: String) -> Result<u32> {
    ask(move |engine| {
        let filters = engine.filters(account_id.clone())?;
        match filters.into_iter().find(|one| one.id == filter_id) {
            Some(filter) => engine.apply_filter(account_id, filter),
            None => Ok(0),
        }
    })
    .await
}

fn problem_words(problem: ffi::FilterProblem) -> &'static str {
    match problem {
        ffi::FilterProblem::NotASearch => "filterNoSearch: Say which mail to look for.",
        ffi::FilterProblem::OnlyGmailKnows => {
            "filterGmailOnly: It has a word only Gmail's own search knows."
        }
        ffi::FilterProblem::MatchesEverything => "filterEverything: Every message would match.",
        ffi::FilterProblem::NoAction => "filterNoAction: Say what to do with the mail.",
        ffi::FilterProblem::TooMany => "filterTooMany: There are as many filters as are kept.",
    }
}

#[napi]
pub async fn delete_filter(account_id: String, filter_id: String) -> Result<()> {
    ask(move |engine| engine.delete_filter(account_id, filter_id)).await
}

/// The search for mail from, to, with a subject, with words and with a file: what is empty
/// is not asked. Several of one, apart by commas, are any of them.
#[napi]
pub fn filter_search(
    from: String,
    to: String,
    subject: String,
    words: String,
    attachment: bool,
) -> String {
    let any = |key: &str, typed: &str| {
        let values: Vec<String> = typed
            .split([',', '，', '、'])
            .map(|value| {
                let value = value.replace('"', " ");
                value.split_whitespace().collect::<Vec<_>>().join(" ")
            })
            .filter(|value| !value.is_empty())
            .map(|value| format!("{key}\"{value}\""))
            .collect();
        values.join(" OR ")
    };
    let mut parts = vec![
        any("from:", &from),
        any("to:", &to),
        any("subject:", &subject),
        any("", &words),
    ];
    if attachment {
        parts.push("has:attachment".into());
    }
    parts.retain(|part| !part.is_empty());
    parts.join(" ")
}

// ---------------------------------------------------------------- notes

/// The user's note on a conversation, on this device only; empty when there is none.
#[napi]
pub async fn note(account_id: String, thread_id: String) -> Result<String> {
    ask(move |engine| {
        let note = engine.note(account_id, thread_id)?;
        Ok(note.map(|note| note.text).unwrap_or_default())
    })
    .await
}

/// Writes it, or takes it away when `text` is blank: the note as kept. Disk.
#[napi]
pub async fn set_note(
    account_id: String,
    thread_id: String,
    text: String,
    subject: String,
) -> Result<String> {
    ask(move |engine| {
        engine.set_note(account_id.clone(), thread_id.clone(), text, subject)?;
        engine.flush();
        let note = engine.note(account_id, thread_id)?;
        Ok(note.map(|note| note.text).unwrap_or_default())
    })
    .await
}

// ---------------------------------------------------------------- templates

/// A message saved to start others from, as text.
#[napi(object)]
pub struct Template {
    pub id: String,
    pub name: String,
    pub subject: String,
    pub text: String,
}

fn template_failure(error: ffi::TemplateError) -> Error {
    let kind = match error {
        ffi::TemplateError::Empty => "templateEmpty",
        ffi::TemplateError::TooLarge | ffi::TemplateError::NoRoom | ffi::TemplateError::Full => {
            "templateFull"
        }
        ffi::TemplateError::NameTaken => "templateNameTaken",
        _ => "failed",
    };
    Error::from_reason(format!("{kind}: {error}"))
}

#[napi]
pub fn templates() -> Result<Vec<Template>> {
    let templates = crate::engine()?.templates();
    Ok(templates
        .into_iter()
        .map(|template| Template {
            text: crate::compose::as_text(&template.html),
            id: template.id,
            name: template.name,
            subject: template.subject,
        })
        .collect())
}

/// Whether a template has the name, which `save_template` would replace.
#[napi]
pub fn template_exists(name: String) -> Result<bool> {
    Ok(crate::engine()?.template_named(name).is_some())
}

/// Saves what was written as a template, over the one of that name. `untitled` is what one
/// without a name is called. Disk.
#[napi]
pub async fn save_template(
    name: String,
    untitled: String,
    subject: String,
    text: String,
) -> Result<()> {
    let engine = crate::engine()?.clone();
    crate::on_a_thread(move || {
        let html = ffi::text_to_html(text.trim().into());
        engine
            .save_template(name, untitled, subject, html)
            .map(|_| ())
            .map_err(template_failure)
    })
    .await
}

/// Renames a template; one of another's name is an error. Disk.
#[napi]
pub async fn rename_template(id: String, name: String) -> Result<()> {
    let engine = crate::engine()?.clone();
    crate::on_a_thread(move || engine.rename_template(id, name).map_err(template_failure)).await
}

#[napi]
pub async fn delete_template(id: String) -> Result<()> {
    let engine = crate::engine()?.clone();
    crate::on_a_thread(move || {
        engine
            .delete_template(id)
            .map(|_| ())
            .map_err(template_failure)
    })
    .await
}

// ---------------------------------------------------------------- times and words

/// The time a few typed words or numbers say (`tomorrow 9am`, `3d`, `16:30`), after now.
#[napi]
pub fn parse_time(text: String, month_first: bool) -> Option<i64> {
    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .ok()?;
    let now = i64::try_from(now.as_millis()).ok()?;
    ffi::parse_snooze_text(text, now, month_first).map(|guess| guess.at_ms)
}

/// Some of what `parse_time` reads, to show in its field.
#[napi]
pub fn time_examples(english: bool) -> String {
    ffi::snooze_text_examples(english, true)
}

/// Whether what was written speaks of a file with the message, in the app's language (a
/// tag, such as `vi`).
#[napi]
pub fn mentions_attachment(written: String, language: String) -> bool {
    ffi::mentions_attachment(written, language).is_some()
}

// ---------------------------------------------------------------- the settings as a file

/// What importing a settings file does.
#[napi(object)]
pub struct BackupReview {
    /// Accounts here whose settings it replaces.
    pub accounts: Vec<String>,
    /// Accounts it adds, to sign in to again.
    pub added: Vec<String>,
    pub filters: u32,
    /// How many of those move mail to Trash.
    pub trash_filters: u32,
    pub templates: u32,
}

impl From<ffi::BackupReview> for BackupReview {
    fn from(review: ffi::BackupReview) -> Self {
        BackupReview {
            accounts: review.accounts,
            added: review.added,
            filters: review.filters,
            trash_filters: review.trash_filters,
            templates: review.templates,
        }
    }
}

#[napi]
pub fn settings_file_name() -> String {
    ffi::settings_backup_file_name()
}

/// The settings as a file: no password or sign-in, but the notes in plain text. Disk.
#[napi]
pub async fn export_settings() -> Result<Uint8Array> {
    ask(|engine| engine.export_settings().map(Uint8Array::from)).await
}

/// What importing it would do; changes nothing. Disk.
#[napi]
pub async fn review_settings(file: Uint8Array) -> Result<BackupReview> {
    let file = file.to_vec();
    ask(move |engine| engine.review_settings_backup(file).map(BackupReview::from)).await
}

#[napi]
pub async fn import_settings(file: Uint8Array) -> Result<BackupReview> {
    let file = file.to_vec();
    ask(move |engine| engine.import_settings_backup(file).map(BackupReview::from)).await
}

/// Signs in again to an account that uses a password: one a settings file brought, or whose
/// password changed. Network.
#[napi]
pub async fn update_password(account_id: String, password: String) -> Result<Account> {
    ask(move |engine| {
        engine
            .update_imap_password(account_id, password)
            .map(Account::from)
    })
    .await
}

// ---------------------------------------------------------------- messages sent later

/// Another time for a message on the send-later list. Disk.
#[napi]
pub async fn reschedule(account_id: String, draft_id: String, at_ms: i64) -> Result<()> {
    ask(move |engine| engine.reschedule(account_id, draft_id, at_ms).map(|_| ())).await
}

/// Sends one now: `sent`, `unsure` (it may have gone: never sent again by itself) or `gone`.
/// Network.
#[napi]
pub async fn send_scheduled_now(account_id: String, draft_id: String) -> Result<String> {
    ask(move |engine| {
        let report = engine.send_scheduled_now(account_id, draft_id)?;
        Ok::<_, HiTechCloudMailError>(
            match report.map(|report| report.outcome) {
                Some(ffi::ScheduledOutcome::Sent { .. }) => "sent",
                Some(ffi::ScheduledOutcome::Unknown) => "unsure",
                Some(ffi::ScheduledOutcome::Gone) | None => "gone",
            }
            .into(),
        )
    })
    .await
}

#[cfg(test)]
mod tests {
    use super::*;

    fn filter(folder: Option<&str>) -> Filter {
        Filter {
            id: "f".into(),
            query: " from:a ".into(),
            archive: false,
            mark_read: true,
            star: false,
            trash: false,
            folder: folder.map(Into::into),
        }
    }

    #[test]
    fn a_filters_search_asks_only_what_was_typed() {
        let search = |from: &str, subject: &str, words: &str, attachment| {
            filter_search(
                from.into(),
                String::new(),
                subject.into(),
                words.into(),
                attachment,
            )
        };
        assert_eq!(search(" ", "", ",", false), "");
        assert_eq!(
            search("an@example.com, shop.example", "hoá  đơn", "-x \"OR", true),
            "from:\"an@example.com\" OR from:\"shop.example\" subject:\"hoá đơn\" \"-x OR\" has:attachment"
        );
    }

    #[test]
    fn a_filter_moves_or_labels_as_its_account_does() {
        let moved = filter_to_keep(filter(Some("label:Work")), None, true);
        assert_eq!(moved.move_to.as_deref(), Some("Work"));
        assert!(moved.label_ids.is_empty() && moved.mark_read);
        assert_eq!(moved.query, "from:a");
        let labelled = filter_to_keep(filter(Some("label:Work")), None, false);
        assert_eq!(labelled.label_ids, ["Work"]);
        assert_eq!(Filter::from(labelled).folder.as_deref(), Some("label:Work"));
    }

    #[test]
    fn labels_not_shown_here_stay_until_another_is_chosen() {
        let before = || {
            Some(ffi::MailFilter {
                label_ids: vec!["a".into(), "b".into()],
                made_ms: 7,
                ..Default::default()
            })
        };
        let kept = filter_to_keep(filter(Some("label:a")), before(), false);
        assert_eq!((kept.label_ids.len(), kept.made_ms), (2, 7));
        let other = filter_to_keep(filter(Some("label:c")), before(), false);
        assert_eq!(other.label_ids, ["c"]);
        assert!(
            filter_to_keep(filter(None), before(), false)
                .label_ids
                .is_empty()
        );
    }

    #[test]
    fn only_those_refused_come_back() {
        let ids = ["a", "b", "c"].map(String::from);
        let failed = ffi::ThreadOutcome::Failed { reason: "x".into() };
        let outcomes = [ffi::ThreadOutcome::Done, failed, ffi::ThreadOutcome::Queued];
        assert_eq!(refused(&ids, &outcomes), ["b"]);
    }

    #[test]
    fn typed_times_are_ahead_and_nonsense_is_none() {
        let now = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .unwrap();
        assert!(parse_time("3d".into(), true).unwrap() > now.as_millis() as i64);
        assert_eq!(parse_time("xyzzy".into(), true), None);
        assert!(!time_examples(false).is_empty());
    }

    #[test]
    fn a_missing_file_is_noticed() {
        assert!(mentions_attachment(
            "See the attached file".into(),
            "en".into()
        ));
        assert!(!mentions_attachment("See you".into(), "en".into()));
    }
}
