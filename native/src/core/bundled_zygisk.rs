use crate::consts::DATABIN;
use crate::ffi::DbEntryKey;
use crate::daemon::MagiskD;
use crate::ffi::fork_dont_care;
use crate::waydroid::is_waydroid_target_mode;
use base::const_format::concatcp;
use base::{cstr, error, info, libc, warn, ResultExt, Utf8CStr};
use std::os::unix::process::CommandExt;
use std::process::Command;
use std::sync::atomic::Ordering;

pub const BUNDLED_STOCK: &str = concatcp!(DATABIN, "/rezygisk");
const REZYGISK_TMP: &str = "/data/adb/rezygisk";

pub fn use_bundled_zygisk(zygisk_enabled: bool) -> bool {
    zygisk_enabled && is_waydroid_target_mode()
}

pub fn use_builtin_zygisk(zygisk_enabled: bool) -> bool {
    zygisk_enabled && !is_waydroid_target_mode()
}

pub fn magisk_use_builtin_zygisk() -> bool {
    use_builtin_zygisk(MagiskD::get().zygisk_enabled.load(Ordering::Acquire))
}

#[cfg(target_pointer_width = "64")]
fn monitor_binary() -> &'static Utf8CStr {
    cstr!(concatcp!(BUNDLED_STOCK, "/x86_64/bin/zygisk-ptrace64"))
}

#[cfg(target_pointer_width = "32")]
fn monitor_binary() -> &'static Utf8CStr {
    cstr!(concatcp!(BUNDLED_STOCK, "/x86/bin/zygisk-ptrace32"))
}

/// Used by `magisk --bundled-zygisk-route` (Waydroid contract tests).
pub fn bundled_zygisk_route_active() -> bool {
    if !is_waydroid_target_mode() {
        return false;
    }
    MagiskD::get().get_db_setting(DbEntryKey::ZygiskConfig) != 0
}

fn prepare_rezygisk_tmp() -> bool {
    let tmp = cstr!(REZYGISK_TMP);
    tmp.remove_all().log_ok();
    if tmp.mkdir(0o555).is_err() {
        warn!("Bundled Zygisk: failed to create {}", REZYGISK_TMP);
        return false;
    }
    true
}

pub fn bundled_zygisk_start() {
    if !use_bundled_zygisk(MagiskD::get().zygisk_enabled.load(Ordering::Acquire)) {
        return;
    }
    let monitor = monitor_binary();
    if !monitor.exists() {
        error!(
            "Bundled Zygisk: missing {} (install / sync ReZygisk payload)",
            monitor
        );
        return;
    }
    if !prepare_rezygisk_tmp() {
        return;
    }
    info!("* Starting Bundled Zygisk (ReZygisk)");

    if fork_dont_care() == 0 {
        let mut cmd = Command::new(monitor);
        cmd.arg("monitor");
        cmd.current_dir(monitor.parent_dir().unwrap_or_default());
        let err = cmd.exec();
        unsafe {
            libc::exit(err.raw_os_error().unwrap_or(127));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bundled_requires_marker_and_zygisk_flag() {
        assert!(!use_bundled_zygisk(false));
        assert!(!use_builtin_zygisk(false));
    }
}