// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:a68846bc0abcda2a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Typed responses of the Keel device API (contract section 6), shaped after `server/vigil.py` in Keel.
//!
//! Parsing is tolerant: every field has a default, unknown fields are ignored and a field of an unexpected
//! type becomes its default. Values are only displayed; the security-relevant ones (dashboard link, tunnel
//! URL) are checked separately in `client`.

use serde::{Deserialize, Deserializer, Serialize};
use serde_json::Value;

/// Accepts any JSON value; strings pass through, anything else becomes "".
fn lenient_string<'de, D: Deserializer<'de>>(d: D) -> Result<String, D::Error> {
    Ok(match Value::deserialize(d)? {
        Value::String(s) => s,
        Value::Number(n) => n.to_string(),
        _ => String::new(),
    })
}

/// Accepts any JSON value; numbers pass through, anything else becomes 0.
fn lenient_f64<'de, D: Deserializer<'de>>(d: D) -> Result<f64, D::Error> {
    Ok(Value::deserialize(d)?.as_f64().unwrap_or(0.0))
}

fn lenient_u32<'de, D: Deserializer<'de>>(d: D) -> Result<u32, D::Error> {
    Ok(Value::deserialize(d)?.as_u64().map(|v| v.min(u32::MAX as u64) as u32).unwrap_or(0))
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Usage {
    #[serde(deserialize_with = "lenient_f64")]
    pub used: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub total: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub percent: f64,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Network {
    /// Bytes per second.
    #[serde(deserialize_with = "lenient_f64")]
    pub rx: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub tx: f64,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Metrics {
    /// Percent 0..100.
    #[serde(deserialize_with = "lenient_f64")]
    pub cpu: f64,
    pub memory: Usage,
    pub disk: Usage,
    pub network: Network,
    pub load: Option<Vec<f64>>,
    /// Seconds.
    #[serde(deserialize_with = "lenient_f64")]
    pub uptime: f64,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Host {
    #[serde(deserialize_with = "lenient_string")]
    pub hostname: String,
    #[serde(deserialize_with = "lenient_string")]
    pub os: String,
    #[serde(deserialize_with = "lenient_string")]
    pub kernel: String,
    #[serde(deserialize_with = "lenient_string")]
    pub arch: String,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct SummaryServer {
    #[serde(deserialize_with = "lenient_string")]
    pub id: String,
    #[serde(deserialize_with = "lenient_string")]
    pub name: String,
    /// Keel version.
    #[serde(deserialize_with = "lenient_string")]
    pub keel: String,
    pub host: Host,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Sites {
    #[serde(deserialize_with = "lenient_u32")]
    pub total: u32,
    #[serde(deserialize_with = "lenient_u32")]
    pub published: u32,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct AlertCounts {
    #[serde(deserialize_with = "lenient_u32")]
    pub danger: u32,
    #[serde(deserialize_with = "lenient_u32")]
    pub warning: u32,
}

/// `GET /api/vigil/v1/summary`.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Summary {
    pub server: SummaryServer,
    pub metrics: Metrics,
    pub sites: Sites,
    pub alerts: AlertCounts,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Alert {
    #[serde(deserialize_with = "lenient_string")]
    pub id: String,
    /// `danger`, `warning` or `info`.
    #[serde(deserialize_with = "lenient_string")]
    pub level: String,
    #[serde(deserialize_with = "lenient_string")]
    pub title: String,
    #[serde(deserialize_with = "lenient_string")]
    pub detail: String,
}

/// `GET /api/vigil/v1/alerts` (the `history` field is not used yet).
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct AlertList {
    pub alerts: Vec<Alert>,
}

/// `POST /api/vigil/v1/dashboard` after validation: the one URL the app may open.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct DashboardLink {
    pub url: String,
    pub expires: f64,
}

/// `GET /api/vigil/v1/tunnel` (and the answers of `POST`/`DELETE`). Serialized for the app with the same
/// `state` tag Keel uses.
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(tag = "state", rename_all = "lowercase")]
pub enum TunnelState {
    Open { url: String, expires: f64 },
    Starting,
    Closed,
}

impl TunnelState {
    /// Parsed by hand so extra fields (`job`, ...) are ignored and an unknown state is an error.
    pub fn parse(body: &[u8]) -> Option<Self> {
        let v: Value = serde_json::from_slice(body).ok()?;
        match v.get("state")?.as_str()? {
            "open" => Some(TunnelState::Open { url: v.get("url")?.as_str()?.to_owned(), expires: v.get("expires")?.as_f64()? }),
            "starting" => Some(TunnelState::Starting),
            "closed" => Some(TunnelState::Closed),
            _ => None,
        }
    }
}

/// Answer to `POST /api/vigil/v1/devices` (delegation).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Delegated {
    pub device: String,
    pub role: String,
    #[serde(default)]
    pub server: Option<crate::pairing::ServerInfo>,
    /// Keel's identity key and its signature over the delegation (contract 6.1).
    #[serde(default)]
    pub keel_key: Option<String>,
    #[serde(default)]
    pub keel_sig: Option<String>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keel_summary_shape() {
        let raw = r#"{"server":{"id":"ks_1","name":"web","keel":"1.4.0","host":{"hostname":"web","os":{"weird":1},"kernel":"6.8"}},
            "metrics":{"cpu":12.5,"memory":{"used":2,"total":8,"percent":25.0},"disk":{"percent":61},"network":{"rx":10,"tx":"x"},"load":null,"uptime":3600.5},
            "sites":{"total":3,"published":2},"alerts":{"danger":1,"warning":0},"device":{"id":"vd_x","role":"admin"},"tunnel":null}"#;
        let s: Summary = serde_json::from_str(raw).unwrap();
        assert_eq!(s.server.keel, "1.4.0");
        assert_eq!(s.server.host.os, "");
        assert_eq!(s.metrics.memory.percent, 25.0);
        assert_eq!(s.metrics.network.tx, 0.0);
        assert_eq!(s.metrics.load, None);
        assert_eq!(s.alerts.danger, 1);
        let empty: Summary = serde_json::from_str("{}").unwrap();
        assert_eq!(empty, Summary::default());
    }

    #[test]
    fn tunnel_states() {
        assert_eq!(TunnelState::parse(br#"{"state":"starting","job":"j"}"#), Some(TunnelState::Starting));
        assert_eq!(TunnelState::parse(br#"{"state":"closed"}"#), Some(TunnelState::Closed));
        assert!(matches!(TunnelState::parse(br#"{"state":"open","url":"https://a.trycloudflare.com","expires":1.5}"#), Some(TunnelState::Open { .. })));
        assert_eq!(TunnelState::parse(br#"{"state":"open"}"#), None);
        assert_eq!(TunnelState::parse(br#"{"state":"weird"}"#), None);
        assert_eq!(serde_json::to_string(&TunnelState::Starting).unwrap(), r#"{"state":"starting"}"#);
    }

    #[test]
    fn alerts_shape() {
        let a: AlertList = serde_json::from_str(r#"{"alerts":[{"id":"a1","level":"danger","title":"Disco","detail":"/ a 91 %"}],"history":[]}"#).unwrap();
        assert_eq!(a.alerts[0].level, "danger");
    }
}
