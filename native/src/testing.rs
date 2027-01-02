//! One engine for all the unit tests: a process has one, in one folder.

use std::sync::{Arc, LazyLock};

use hitechcloud_mail_ffi::{Engine, EngineConfig};

static ENGINE: LazyLock<Arc<Engine>> = LazyLock::new(|| {
    let dir = std::env::temp_dir().join("hitechcloud-mail-harmony-tests");
    // Left by an earlier run.
    let _ = std::fs::remove_dir_all(&dir);
    let place = |name: &str| dir.join(name).to_string_lossy().into_owned();
    let config = EngineConfig {
        google_client_id: None,
        google_client_secret: None,
        microsoft_client_id: None,
        push: false,
        inbox_categories: false,
    };
    Engine::new(config, place("data"), place("cache"), None).unwrap()
});

pub fn engine() -> &'static Engine {
    &ENGINE
}
