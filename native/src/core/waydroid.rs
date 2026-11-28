use crate::consts::WAYDROID_TARGET_MARKER;
use std::io::Read;

pub fn is_waydroid_target_mode() -> bool {
    let Ok(mut file) = std::fs::File::open(WAYDROID_TARGET_MARKER) else {
        return false;
    };
    let mut content = String::new();
    if file.read_to_string(&mut content).is_err() {
        return false;
    }
    content
        .lines()
        .any(|line| line.trim() == "version=1")
}

pub fn print_waydroid_mode() -> i32 {
    println!("{}", i32::from(is_waydroid_target_mode()));
    0
}