// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:9701fcf3b493deac - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Request time. Keel accepts a 60 s skew, so the client keeps an offset learned from the server's `Date`
//! header when the local clock is clearly wrong. A forged `Date` can only make our own requests fail
//! (which an on-path attacker can do anyway); it cannot make Keel accept anything.

use std::sync::atomic::{AtomicI64, Ordering};
use std::time::{SystemTime, UNIX_EPOCH};

pub const MAX_SKEW_SECONDS: i64 = 60;
/// Only correct when we are this far off; small drift is left alone.
const CORRECT_ABOVE_SECONDS: i64 = 20;
/// Never trust a correction larger than a day.
const MAX_CORRECTION_SECONDS: i64 = 86_400;

#[derive(Debug, Default)]
pub struct Clock {
    offset: AtomicI64,
}

impl Clock {
    pub fn system_now() -> i64 {
        SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
    }

    pub fn now(&self) -> i64 {
        Self::system_now() + self.offset.load(Ordering::Relaxed)
    }

    pub fn offset(&self) -> i64 {
        self.offset.load(Ordering::Relaxed)
    }

    /// Feed the server time (Unix seconds) seen on a response.
    pub fn observe_server_time(&self, server_now: i64) {
        let diff = server_now - Self::system_now();
        if diff.abs() > MAX_CORRECTION_SECONDS {
            return;
        }
        if (diff - self.offset()).abs() > CORRECT_ABOVE_SECONDS {
            self.offset.store(diff, Ordering::Relaxed);
        }
    }
}

/// Parses an RFC 7231 IMF-fixdate (`Sun, 06 Nov 1994 08:49:37 GMT`) to Unix seconds.
pub fn parse_http_date(text: &str) -> Option<i64> {
    let parts: Vec<&str> = text.split_whitespace().collect();
    if parts.len() != 6 || parts[5] != "GMT" {
        return None;
    }
    let day: i64 = parts[1].parse().ok()?;
    let month = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].iter().position(|m| *m == parts[2])? as i64 + 1;
    let year: i64 = parts[3].parse().ok()?;
    let hms: Vec<i64> = parts[4].split(':').map(|x| x.parse().ok()).collect::<Option<Vec<_>>>()?;
    if hms.len() != 3 || !(1..=31).contains(&day) || hms[0] > 23 || hms[1] > 59 || hms[2] > 60 {
        return None;
    }
    Some(days_from_civil(year, month, day) * 86_400 + hms[0] * 3600 + hms[1] * 60 + hms[2])
}

/// Days since 1970-01-01 (Howard Hinnant's algorithm).
fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = (if y >= 0 { y } else { y - 399 }) / 400;
    let yoe = y - era * 400;
    let mp = (m + 9) % 12;
    let doy = (153 * mp + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn http_date() {
        assert_eq!(parse_http_date("Sun, 06 Nov 1994 08:49:37 GMT"), Some(784_111_777));
        assert_eq!(parse_http_date("Thu, 01 Jan 1970 00:00:00 GMT"), Some(0));
        assert_eq!(parse_http_date("garbage"), None);
    }

    #[test]
    fn clock_correction() {
        let clock = Clock::default();
        clock.observe_server_time(Clock::system_now() + 5);
        assert_eq!(clock.offset(), 0);
        clock.observe_server_time(Clock::system_now() + 300);
        assert!((clock.offset() - 300).abs() <= 1);
        clock.observe_server_time(Clock::system_now() + 10 * 86_400);
        assert!((clock.offset() - 300).abs() <= 1);
    }
}
