//! The engine's secrets in HarmonyOS's Asset Store: encrypted by the system with a key its
//! secure hardware keeps, readable by this app only, on this device only, and only since it
//! was first unlocked after starting. Nothing here is written to a file or logged.
//!
//! A secret holds at most 1024 bytes there; the engine splits longer ones itself.

use std::ptr;

use hitechcloud_mail_ffi::{SecretError, SecretStore};

const TYPE_NUMBER: u32 = 2 << 28;
const TYPE_BYTES: u32 = 3 << 28;
const TAG_SECRET: u32 = TYPE_BYTES | 0x01;
const TAG_ALIAS: u32 = TYPE_BYTES | 0x02;
const TAG_ACCESSIBILITY: u32 = TYPE_NUMBER | 0x03;
const TAG_SYNC_TYPE: u32 = TYPE_NUMBER | 0x10;
const TAG_RETURN_TYPE: u32 = TYPE_NUMBER | 0x40;
const TAG_CONFLICT_RESOLUTION: u32 = TYPE_NUMBER | 0x44;

const FIRST_UNLOCKED: u32 = 1;
const SYNC_NEVER: u32 = 0;
const RETURN_ALL: u32 = 0;
const OVERWRITE: u32 = 0;

const SUCCESS: i32 = 0;
const NOT_FOUND: i32 = 24_000_002;

/// The longest name an item may have, in bytes.
const LONGEST_ALIAS: usize = 256;

#[repr(C)]
#[derive(Clone, Copy)]
struct Blob {
    size: u32,
    data: *mut u8,
}

#[repr(C)]
union Value {
    number: u32,
    blob: Blob,
}

#[repr(C)]
struct Attr {
    tag: u32,
    value: Value,
}

#[repr(C)]
struct Found {
    count: u32,
    attrs: *mut Attr,
}

#[repr(C)]
struct FoundSet {
    count: u32,
    results: *mut Found,
}

#[link(name = "asset_ndk.z")]
unsafe extern "C" {
    fn OH_Asset_Add(attributes: *const Attr, count: u32) -> i32;
    fn OH_Asset_Remove(query: *const Attr, count: u32) -> i32;
    fn OH_Asset_Query(query: *const Attr, count: u32, found: *mut FoundSet) -> i32;
    fn OH_Asset_ParseAttr(found: *const Found, tag: u32) -> *mut Attr;
    fn OH_Asset_FreeResultSet(found: *mut FoundSet);
}

fn number(tag: u32, number: u32) -> Attr {
    Attr {
        tag,
        value: Value { number },
    }
}

/// `bytes` must outlive the attribute's use; the system only reads them.
fn bytes(tag: u32, bytes: &[u8]) -> Attr {
    Attr {
        tag,
        value: Value {
            blob: Blob {
                size: bytes.len() as u32,
                data: bytes.as_ptr().cast_mut(),
            },
        },
    }
}

fn failed(status: i32) -> SecretError {
    SecretError::Unavailable {
        message: format!("the system's Asset Store refused (error {status})"),
    }
}

/// The item's name: the service's length keeps two pairs from giving the same one.
fn alias(service: &str, account: &str) -> Result<Vec<u8>, SecretError> {
    let alias = format!("{}:{service}:{account}", service.len()).into_bytes();
    if alias.len() > LONGEST_ALIAS {
        return Err(SecretError::Unavailable {
            message: "the item's name is too long for the Asset Store".into(),
        });
    }
    Ok(alias)
}

pub struct AssetStore;

impl SecretStore for AssetStore {
    fn get(&self, service: String, account: String) -> Result<Vec<u8>, SecretError> {
        let alias = alias(&service, &account)?;
        let query = [
            bytes(TAG_ALIAS, &alias),
            number(TAG_RETURN_TYPE, RETURN_ALL),
        ];
        let mut found = FoundSet {
            count: 0,
            results: ptr::null_mut(),
        };
        // SAFETY: `query` and what it points at live through the call, which writes `found`.
        let status = unsafe { OH_Asset_Query(query.as_ptr(), query.len() as u32, &mut found) };
        match status {
            SUCCESS => {}
            NOT_FOUND => return Err(SecretError::NotFound),
            status => return Err(failed(status)),
        }
        // SAFETY: on success the set holds `count` results, valid until it is freed below;
        // the secret's attribute is a blob, by its tag's type.
        let secret = unsafe {
            let attr = if found.count == 0 || found.results.is_null() {
                ptr::null_mut()
            } else {
                OH_Asset_ParseAttr(found.results, TAG_SECRET)
            };
            let secret = attr.as_ref().map(|attr| {
                let blob = attr.value.blob;
                if blob.data.is_null() || blob.size == 0 {
                    Vec::new()
                } else {
                    std::slice::from_raw_parts(blob.data, blob.size as usize).to_vec()
                }
            });
            OH_Asset_FreeResultSet(&mut found);
            secret
        };
        secret.ok_or(SecretError::NotFound)
    }

    fn set(&self, service: String, account: String, secret: Vec<u8>) -> Result<(), SecretError> {
        let alias = alias(&service, &account)?;
        let item = [
            bytes(TAG_ALIAS, &alias),
            bytes(TAG_SECRET, &secret),
            number(TAG_ACCESSIBILITY, FIRST_UNLOCKED),
            number(TAG_SYNC_TYPE, SYNC_NEVER),
            number(TAG_CONFLICT_RESOLUTION, OVERWRITE),
        ];
        // SAFETY: `item` and what it points at live through the call, which only reads them.
        match unsafe { OH_Asset_Add(item.as_ptr(), item.len() as u32) } {
            SUCCESS => Ok(()),
            status => Err(failed(status)),
        }
    }

    fn delete(&self, service: String, account: String) -> Result<(), SecretError> {
        let alias = alias(&service, &account)?;
        let query = [bytes(TAG_ALIAS, &alias)];
        // SAFETY: as in `set`.
        match unsafe { OH_Asset_Remove(query.as_ptr(), query.len() as u32) } {
            SUCCESS => Ok(()),
            NOT_FOUND => Err(SecretError::NotFound),
            status => Err(failed(status)),
        }
    }
}
