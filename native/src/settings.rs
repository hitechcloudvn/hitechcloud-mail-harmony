//! Accounts' sign-in with their provider, certificates, signatures and preferences.

use hitechcloud_mail_ffi as ffi;
use napi_derive_ohos::napi;
use napi_ohos::bindgen_prelude::Uint8Array;
use napi_ohos::{Error, Result};

use crate::ask;
use crate::types::Account;

/// Where HiTechCloud ID sends the browser back: the app's own scheme (module.json5), as
/// registered for it.
const REDIRECT: &str = "vn.hitechcloud.mail:/oauth";

#[napi(object)]
pub struct SignIn {
    pub id: String,
    /// The page to open in the browser.
    pub url: String,
}

fn is_google(provider: &str) -> Result<bool> {
    match provider {
        "google" => Ok(true),
        "microsoft" => Ok(false),
        _ => Err(Error::from_reason("invalid: There is no such provider.")),
    }
}

/// Starts signing in to `google` or `microsoft` through HiTechCloud ID, in the browser.
/// `account_id` signs in again to an account that was signed out.
#[napi]
pub async fn begin_sign_in(provider: String, account_id: Option<String>) -> Result<SignIn> {
    let google = is_google(&provider)?;
    ask(move |engine| {
        let request = if google {
            engine.begin_google_sign_in(REDIRECT.into(), account_id, false)?
        } else {
            engine.begin_microsoft_sign_in(REDIRECT.into(), account_id, None)?
        };
        Ok(SignIn {
            id: request.id,
            url: request.url,
        })
    })
    .await
}

/// Finishes a sign-in with the address the browser came back to. Network.
#[napi]
pub async fn finish_sign_in(provider: String, id: String, callback: String) -> Result<Account> {
    let google = is_google(&provider)?;
    ask(move |engine| {
        if google {
            engine.finish_google_sign_in(id, callback)
        } else {
            engine.finish_microsoft_sign_in(id, callback)
        }
        .map(Account::from)
    })
    .await
}

/// Forgets a sign-in that will not be finished.
#[napi]
pub fn cancel_sign_in(id: String) -> Result<()> {
    crate::engine()?.cancel_sign_in(id);
    Ok(())
}

#[napi(object)]
pub struct Certificate {
    pub name: String,
    pub addresses: Vec<String>,
    pub issuer: String,
    pub expires_ms: i64,
    pub fingerprint: String,
}

impl From<ffi::SecurityCertificate> for Certificate {
    fn from(certificate: ffi::SecurityCertificate) -> Self {
        Certificate {
            name: certificate.name,
            addresses: certificate.addresses,
            issuer: certificate.issuer,
            expires_ms: certificate.expires_ms,
            fingerprint: certificate.fingerprint,
        }
    }
}

/// An account's S/MIME certificate and what its new mail asks for.
#[napi(object)]
pub struct AccountSecurity {
    pub certificate: Option<Certificate>,
    pub sign: bool,
    pub encrypt: bool,
}

#[napi]
pub async fn account_security(account_id: String) -> Result<AccountSecurity> {
    ask(move |engine| {
        let asked = engine.account_security(account_id.clone())?.protection;
        Ok(AccountSecurity {
            certificate: engine.smime_certificate(account_id)?.map(Certificate::from),
            sign: asked.sign,
            encrypt: asked.encrypt,
        })
    })
    .await
}

/// Imports a `.p12` or `.pfx` file as the account's certificate. Neither the file nor its
/// password is kept: the key goes to the system's Asset Store.
#[napi]
pub async fn import_certificate(
    account_id: String,
    file: Uint8Array,
    password: String,
) -> Result<Certificate> {
    let file = file.to_vec();
    ask(move |engine| {
        engine
            .import_smime_certificate(account_id, file, password)
            .map(Certificate::from)
    })
    .await
}

#[napi]
pub async fn remove_certificate(account_id: String) -> Result<()> {
    ask(move |engine| engine.remove_smime_certificate(account_id)).await
}

/// What new mail from the account asks for by default.
#[napi]
pub async fn set_default_protection(account_id: String, sign: bool, encrypt: bool) -> Result<()> {
    ask(move |engine| engine.set_default_protection(account_id, sign, encrypt)).await
}

/// The account's signature as text: the lines its HTML shows.
#[napi]
pub async fn signature_text(account_id: String) -> Result<String> {
    ask(move |engine| {
        Ok(engine
            .signature_for(account_id, None)
            .map(|signature| crate::compose::as_text(&signature.html))
            .unwrap_or_default())
    })
    .await
}

/// Writes the account's signature from text; empty takes it away. Disk.
#[napi]
pub async fn set_signature_text(account_id: String, text: String) -> Result<()> {
    ask(move |engine| {
        let default = engine
            .signatures(account_id.clone())
            .into_iter()
            .find(|signature| signature.is_default);
        let text = text.trim();
        match (default, text.is_empty()) {
            (Some(signature), true) => engine.delete_signature(signature.id),
            (None, true) => Ok(()),
            (default, false) => {
                let (id, name) = match default {
                    Some(signature) => (signature.id, signature.name),
                    None => (engine.add_signature(account_id.clone())?, String::new()),
                };
                engine.update_signature(id.clone(), name, ffi::text_to_html(text.into()))?;
                engine.set_default_signature(account_id, Some(id))
            }
        }
    })
    .await
}

/// The preferences this app has a switch for; the engine's others stay as they are.
#[napi(object)]
pub struct Preferences {
    pub load_images: bool,
    pub quote_replies: bool,
    pub undo_send_seconds: u32,
    /// Asks before sending a message that speaks of a file and has none.
    pub attachment_reminder: bool,
    /// The conversations with one sender share a row.
    pub group_by_sender: bool,
    /// Pictures from Gravatar and from the sender's website, for senders without a logo.
    pub gravatar: bool,
    pub website_icons: bool,
}

#[napi]
pub fn preferences() -> Result<Preferences> {
    let engine = crate::engine()?;
    let preferences = engine.preferences();
    let sources = engine.avatar_sources();
    let on = |id: ffi::AvatarSourceId| sources.iter().any(|s| s.id == id && s.enabled);
    Ok(Preferences {
        load_images: preferences.load_images,
        quote_replies: preferences.quote_replies,
        undo_send_seconds: preferences.undo_send_seconds,
        attachment_reminder: preferences.attachment_reminder,
        group_by_sender: preferences.group_by_sender,
        gravatar: on(ffi::AvatarSourceId::Gravatar),
        website_icons: on(ffi::AvatarSourceId::Website),
    })
}

#[napi]
pub async fn set_preferences(preferences: Preferences) -> Result<()> {
    ask(move |engine| {
        let mut kept = engine.preferences();
        kept.load_images = preferences.load_images;
        kept.quote_replies = preferences.quote_replies;
        kept.undo_send_seconds = preferences.undo_send_seconds;
        kept.attachment_reminder = preferences.attachment_reminder;
        kept.group_by_sender = preferences.group_by_sender;
        engine.set_preferences(kept)?;
        let mut sources = engine.avatar_sources();
        for source in &mut sources {
            match source.id {
                ffi::AvatarSourceId::Gravatar => source.enabled = preferences.gravatar,
                ffi::AvatarSourceId::Website => source.enabled = preferences.website_icons,
                _ => {}
            }
        }
        engine.set_avatar_sources(sources)
    })
    .await
}

/// Whether a message's pictures load by themselves, and what can be kept to have them do so.
#[napi(object)]
pub struct PictureRule {
    pub load: bool,
    /// What `keep_pictures_from` takes for this sender, and for everyone at their domain:
    /// none where it would change nothing for this message, as for one that failed its
    /// checks, or a domain of a personal mail provider.
    pub sender: Option<String>,
    pub domain: Option<String>,
}

fn picture_rule(
    preferences: &ffi::Preferences,
    address: String,
    authenticity: ffi::Authenticity,
) -> PictureRule {
    let entry = |domain: bool| {
        let counts = match authenticity {
            ffi::Authenticity::Pass => true,
            ffi::Authenticity::Unknown => !domain,
            ffi::Authenticity::Fail => false,
        };
        ffi::images_entry(address.clone(), domain).filter(|_| counts)
    };
    PictureRule {
        sender: entry(false),
        domain: entry(true),
        load: ffi::images_load(preferences, address, authenticity),
    }
}

/// For a message from `address` with this `authenticity`. Memory only.
#[napi]
pub fn pictures_for(address: String, authenticity: String) -> Result<PictureRule> {
    let authenticity = crate::types::authenticity_named(&authenticity);
    let preferences = crate::engine()?.preferences();
    Ok(picture_rule(&preferences, address, authenticity))
}

/// The senders and domains whose pictures load although the others' do not. Memory only.
#[napi]
pub fn pictures_from() -> Result<Vec<String>> {
    Ok(crate::engine()?.preferences().images_from)
}

/// `list` with the entry, or without it.
fn with_entry(mut list: Vec<String>, entry: String, on: bool) -> Vec<String> {
    list.retain(|one| *one != entry);
    if on {
        list.push(entry);
    }
    list
}

/// Loads the pictures of an address or a domain (`PictureRule`) from now on, or no more. Disk.
#[napi]
pub async fn keep_pictures_from(entry: String, on: bool) -> Result<()> {
    ask(move |engine| {
        let mut kept = engine.preferences();
        kept.images_from = with_entry(kept.images_from, entry.clone(), on);
        engine.set_preferences(kept)?;
        // The engine keeps only so many, and only what is an address or a domain.
        if on && !engine.preferences().images_from.contains(&entry) {
            return Err(ffi::HiTechCloudMailError::Invalid {
                message: "This sender could not be added to the list.".into(),
            });
        }
        Ok(())
    })
    .await
}

#[cfg(test)]
mod tests {
    use super::*;

    fn preferences(images_from: &[&str]) -> ffi::Preferences {
        let mut preferences = crate::testing::engine().preferences();
        preferences.load_images = false;
        preferences.images_from = images_from.iter().map(|one| one.to_string()).collect();
        preferences
    }

    #[test]
    fn pictures_load_for_a_kept_sender_but_not_a_forged_one() {
        let kept = preferences(&["news@example.com"]);
        let rule = |address: &str, authenticity| picture_rule(&kept, address.into(), authenticity);
        use ffi::Authenticity::{Fail, Pass, Unknown};
        assert!(rule("News@Example.com", Pass).load);
        assert!(rule("news@example.com", Unknown).load);
        assert!(!rule("news@example.com", Fail).load);
        assert!(!rule("other@example.com", Pass).load);
    }

    #[test]
    fn only_what_would_load_this_message_is_offered() {
        let kept = preferences(&[]);
        let offered = |address: &str, authenticity| {
            let rule = picture_rule(&kept, address.into(), authenticity);
            (rule.sender, rule.domain)
        };
        use ffi::Authenticity::{Fail, Pass, Unknown};
        let sender = Some("ana@shop.example".to_string());
        let domain = Some("shop.example".to_string());
        assert_eq!(offered("Ana@shop.example", Pass), (sender.clone(), domain));
        assert_eq!(offered("ana@shop.example", Unknown), (sender, None));
        assert_eq!(offered("ana@shop.example", Fail), (None, None));
        let personal = Some("ana@gmail.com".to_string());
        assert_eq!(offered("ana@gmail.com", Pass), (personal, None));
        assert_eq!(offered("nobody", Pass), (None, None));
    }

    #[test]
    fn a_sender_is_kept_once_and_taken_off() {
        let list = with_entry(vec!["a@b.example".into()], "c.example".into(), true);
        let list = with_entry(list, "a@b.example".into(), true);
        assert_eq!(list, ["c.example", "a@b.example"]);
        assert_eq!(with_entry(list, "c.example".into(), false), ["a@b.example"]);
    }

    #[test]
    fn only_the_two_providers_sign_in() {
        assert!(is_google("google").unwrap());
        assert!(!is_google("microsoft").unwrap());
        assert!(is_google("Google").is_err());
    }
}
