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

/// Most CPU cores / volumes passed on to the app (display only).
const MAX_LISTED: usize = 256;

/// A list of numbers; anything that is not a number is dropped, a non-list is empty.
fn lenient_numbers<'de, D: Deserializer<'de>>(d: D) -> Result<Vec<f64>, D::Error> {
    Ok(match Value::deserialize(d)? {
        Value::Array(items) => items.iter().filter_map(Value::as_f64).filter(|v| v.is_finite()).take(MAX_LISTED).collect(),
        _ => Vec::new(),
    })
}

fn lenient_opt_f64<'de, D: Deserializer<'de>>(d: D) -> Result<Option<f64>, D::Error> {
    Ok(Value::deserialize(d)?.as_f64().filter(|v| v.is_finite()))
}

fn lenient_opt_u32<'de, D: Deserializer<'de>>(d: D) -> Result<Option<u32>, D::Error> {
    Ok(Value::deserialize(d)?.as_u64().map(|v| v.min(u32::MAX as u64) as u32))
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
    /// Memory only: bytes available without swapping (Keel sends it; older versions do not).
    #[serde(deserialize_with = "lenient_opt_f64", skip_serializing_if = "Option::is_none")]
    pub available: Option<f64>,
}

/// Disk throughput in bytes per second (`metrics.io`).
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct DiskIo {
    #[serde(deserialize_with = "lenient_f64")]
    pub read: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub write: f64,
}

/// One volume of `server.host.disks`.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Volume {
    #[serde(deserialize_with = "lenient_string")]
    pub device: String,
    #[serde(deserialize_with = "lenient_string")]
    pub mount: String,
    #[serde(deserialize_with = "lenient_string")]
    pub filesystem: String,
    #[serde(deserialize_with = "lenient_f64")]
    pub used: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub total: f64,
    #[serde(deserialize_with = "lenient_f64")]
    pub percent: f64,
}

fn lenient_swap<'de, D: Deserializer<'de>>(d: D) -> Result<Option<Usage>, D::Error> {
    let v = Value::deserialize(d)?;
    Ok(if v.is_object() { Usage::deserialize(v).ok() } else { None })
}

fn lenient_io<'de, D: Deserializer<'de>>(d: D) -> Result<Option<DiskIo>, D::Error> {
    let v = Value::deserialize(d)?;
    Ok(if v.is_object() { DiskIo::deserialize(v).ok() } else { None })
}

fn lenient_volumes<'de, D: Deserializer<'de>>(d: D) -> Result<Vec<Volume>, D::Error> {
    Ok(match Value::deserialize(d)? {
        Value::Array(items) => items.iter().filter_map(|v| Volume::deserialize(v).ok()).take(32).collect(),
        _ => Vec::new(),
    })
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
    /// Per-core CPU percent, when Keel sends it.
    #[serde(deserialize_with = "lenient_numbers", skip_serializing_if = "Vec::is_empty")]
    pub per_cpu: Vec<f64>,
    #[serde(deserialize_with = "lenient_swap", skip_serializing_if = "Option::is_none")]
    pub swap: Option<Usage>,
    #[serde(deserialize_with = "lenient_io", skip_serializing_if = "Option::is_none")]
    pub io: Option<DiskIo>,
    #[serde(deserialize_with = "lenient_opt_u32", skip_serializing_if = "Option::is_none")]
    pub process_count: Option<u32>,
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
    /// Processor name as the server reports it.
    #[serde(deserialize_with = "lenient_string")]
    pub cpu: String,
    #[serde(deserialize_with = "lenient_opt_u32", skip_serializing_if = "Option::is_none")]
    pub cores: Option<u32>,
    #[serde(deserialize_with = "lenient_volumes", skip_serializing_if = "Vec::is_empty")]
    pub disks: Vec<Volume>,
}

/// Machine type Keel reports in `server.hardware.kind`. Anything Vigil does not know is `Unknown`, so a
/// newer Keel with more kinds never breaks parsing.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Hash)]
pub enum HardwareKind {
    MacMini,
    MacStudio,
    MacPro,
    Imac,
    Macbook,
    Laptop,
    Desktop,
    MiniPc,
    RaspberryPi,
    Nas,
    Vps,
    Cloud,
    Container,
    Phone,
    #[default]
    Unknown,
}

impl HardwareKind {
    pub const ALL: [HardwareKind; 15] = [
        HardwareKind::MacMini,
        HardwareKind::MacStudio,
        HardwareKind::MacPro,
        HardwareKind::Imac,
        HardwareKind::Macbook,
        HardwareKind::Laptop,
        HardwareKind::Desktop,
        HardwareKind::MiniPc,
        HardwareKind::RaspberryPi,
        HardwareKind::Nas,
        HardwareKind::Vps,
        HardwareKind::Cloud,
        HardwareKind::Container,
        HardwareKind::Phone,
        HardwareKind::Unknown,
    ];

    /// Wire name, as Keel sends it.
    pub fn as_str(self) -> &'static str {
        match self {
            HardwareKind::MacMini => "mac-mini",
            HardwareKind::MacStudio => "mac-studio",
            HardwareKind::MacPro => "mac-pro",
            HardwareKind::Imac => "imac",
            HardwareKind::Macbook => "macbook",
            HardwareKind::Laptop => "laptop",
            HardwareKind::Desktop => "desktop",
            HardwareKind::MiniPc => "mini-pc",
            HardwareKind::RaspberryPi => "raspberry-pi",
            HardwareKind::Nas => "nas",
            HardwareKind::Vps => "vps",
            HardwareKind::Cloud => "cloud",
            HardwareKind::Container => "container",
            HardwareKind::Phone => "phone",
            HardwareKind::Unknown => "unknown",
        }
    }

    /// Exact, case-insensitive match on the wire name (surrounding spaces ignored); anything else is `Unknown`.
    pub fn parse(s: &str) -> Self {
        let s = s.trim();
        Self::ALL.into_iter().find(|k| k.as_str().eq_ignore_ascii_case(s)).unwrap_or(HardwareKind::Unknown)
    }
}

impl Serialize for HardwareKind {
    fn serialize<S: serde::Serializer>(&self, s: S) -> Result<S::Ok, S::Error> {
        s.serialize_str(self.as_str())
    }
}

impl<'de> Deserialize<'de> for HardwareKind {
    fn deserialize<D: Deserializer<'de>>(d: D) -> Result<Self, D::Error> {
        Ok(match Value::deserialize(d)? {
            Value::String(s) => HardwareKind::parse(&s),
            _ => HardwareKind::Unknown,
        })
    }
}

/// Free-text hardware field (`vendor`, `model`, `provider`): strings only, control characters removed,
/// at most 60 characters, empty becomes `None`. Display only.
fn lenient_label<'de, D: Deserializer<'de>>(d: D) -> Result<Option<String>, D::Error> {
    Ok(match Value::deserialize(d)? {
        Value::String(s) => {
            let clean: String = s.chars().filter(|c| !c.is_control()).take(60).collect();
            let clean = clean.trim().to_owned();
            (!clean.is_empty()).then_some(clean)
        }
        _ => None,
    })
}

/// `server.hardware` in the summary and in the approved pair status. Older Keel versions omit it, which
/// parses as `Unknown` with no labels.
#[derive(Debug, Clone, Default, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(default)]
pub struct Hardware {
    pub kind: HardwareKind,
    #[serde(deserialize_with = "lenient_label")]
    pub vendor: Option<String>,
    #[serde(deserialize_with = "lenient_label")]
    pub model: Option<String>,
    /// Hosting provider, e.g. `hetzner`, `aws`. Lower-cased.
    #[serde(deserialize_with = "lenient_provider")]
    pub provider: Option<String>,
}

fn lenient_provider<'de, D: Deserializer<'de>>(d: D) -> Result<Option<String>, D::Error> {
    Ok(lenient_label(d)?.map(|s| s.to_lowercase()))
}

impl Hardware {
    pub fn is_unknown(&self) -> bool {
        *self == Hardware::default()
    }

    /// Tolerant parse of any JSON value: a non-object (or a missing field) is `Unknown`.
    pub fn from_value(v: Option<&Value>) -> Self {
        match v {
            Some(v @ Value::Object(_)) => Hardware::deserialize(v).unwrap_or_default(),
            _ => Hardware::default(),
        }
    }
}

/// `hardware` as a struct field: never fails the surrounding object.
pub(crate) fn lenient_hardware<'de, D: Deserializer<'de>>(d: D) -> Result<Hardware, D::Error> {
    let v = Value::deserialize(d)?;
    Ok(Hardware::from_value(Some(&v)))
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
    #[serde(deserialize_with = "lenient_hardware")]
    pub hardware: Hardware,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Sites {
    #[serde(deserialize_with = "lenient_u32")]
    pub total: u32,
    #[serde(deserialize_with = "lenient_u32")]
    pub published: u32,
    pub items: Vec<SiteSummary>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct SiteSummary {
    pub id: String,
    pub name: String,
    pub published: bool,
    pub restartable: bool,
    pub deployed_at: Option<f64>,
    pub restart_status: Option<String>,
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
    pub pin_digits: u8,
    pub processes: Vec<ProcessSummary>,
    pub history: Vec<[f64; 4]>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct ProcessSummary {
    pub pid: u32,
    pub name: String,
    pub cpu: f64,
    pub memory: u64,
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
    fn extra_metrics_are_passed_on_and_tolerant() {
        let raw = r#"{"server":{"host":{"cpu":"Xeon","cores":4,"disks":[{"mount":"/","device":"/dev/sda1","fstype":"x","used":5,"total":10,"percent":50},"bad"]}},
            "metrics":{"per_cpu":[1,"x",3.5],"cores":4,"memory":{"used":1,"total":2,"percent":50,"available":1},"swap":{"used":0,"total":1,"percent":0},"io":{"read":5,"write":"x"},"process_count":120}}"#;
        let s: Summary = serde_json::from_str(raw).unwrap();
        assert_eq!(s.metrics.per_cpu, vec![1.0, 3.5]);
        assert_eq!(s.metrics.memory.available, Some(1.0));
        assert_eq!(s.metrics.io.as_ref().map(|i| (i.read, i.write)), Some((5.0, 0.0)));
        assert_eq!(s.metrics.process_count, Some(120));
        assert_eq!(s.server.host.disks.len(), 1);
        assert_eq!(s.server.host.cores, Some(4));
        // Wrong types never fail the summary.
        let bad: Summary = serde_json::from_str(r#"{"metrics":{"per_cpu":7,"swap":"x","io":[],"process_count":"many"},"server":{"host":{"disks":"x","cores":"x"}}}"#).unwrap();
        assert!(bad.metrics.per_cpu.is_empty() && bad.metrics.swap.is_none() && bad.metrics.io.is_none());
        assert!(bad.server.host.disks.is_empty());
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
    fn hardware_kinds() {
        for k in HardwareKind::ALL {
            assert_eq!(HardwareKind::parse(k.as_str()), k);
            assert_eq!(serde_json::to_string(&k).unwrap(), format!("\"{}\"", k.as_str()));
        }
        assert_eq!(HardwareKind::parse("Mac-Mini"), HardwareKind::MacMini);
        assert_eq!(HardwareKind::parse(" raspberry-pi "), HardwareKind::RaspberryPi);
        assert_eq!(HardwareKind::parse("toaster"), HardwareKind::Unknown);
        assert_eq!(HardwareKind::parse("mac_mini"), HardwareKind::Unknown);
        assert_eq!(HardwareKind::parse(""), HardwareKind::Unknown);
    }

    #[test]
    fn hardware_in_summary() {
        let raw = r#"{"server":{"id":"ks_1","name":"web","hardware":{"kind":"vps","vendor":"Hetzner\u0007 Online","model":null,"provider":"Hetzner"}}}"#;
        let s: Summary = serde_json::from_str(raw).unwrap();
        assert_eq!(s.server.hardware.kind, HardwareKind::Vps);
        assert_eq!(s.server.hardware.vendor.as_deref(), Some("Hetzner Online"));
        assert_eq!(s.server.hardware.model, None);
        assert_eq!(s.server.hardware.provider.as_deref(), Some("hetzner"));

        let mac: Summary = serde_json::from_str(r#"{"server":{"hardware":{"kind":"mac-mini","vendor":"Apple","model":"Macmini9,1"}}}"#).unwrap();
        assert_eq!(mac.server.hardware.kind, HardwareKind::MacMini);
        assert_eq!(mac.server.hardware.model.as_deref(), Some("Macmini9,1"));
        assert_eq!(mac.server.hardware.provider, None);
    }

    #[test]
    fn hardware_is_tolerant() {
        // Older Keel: no hardware at all.
        let old: Summary = serde_json::from_str(r#"{"server":{"id":"ks_1"}}"#).unwrap();
        assert!(old.server.hardware.is_unknown());
        // Wrong types never fail the summary.
        for bad in [r#""vps""#, "null", "42", "[]", r#"{"kind":7,"vendor":[],"model":{},"provider":true}"#, r#"{"kind":"spaceship"}"#] {
            let raw = format!(r#"{{"server":{{"name":"x","hardware":{bad}}},"sites":{{"total":2}}}}"#);
            let s: Summary = serde_json::from_str(&raw).unwrap();
            assert_eq!(s.server.hardware.kind, HardwareKind::Unknown, "{bad}");
            assert_eq!(s.server.hardware.vendor, None);
            assert_eq!(s.server.name, "x");
            assert_eq!(s.sites.total, 2);
        }
        // Labels are capped and cleaned; whitespace-only is None.
        let long = "a".repeat(200);
        let h = Hardware::from_value(Some(&serde_json::json!({"kind": "nas", "vendor": long, "model": "  \n "})));
        assert_eq!(h.kind, HardwareKind::Nas);
        assert_eq!(h.vendor.as_ref().map(String::len), Some(60));
        assert_eq!(h.model, None);
        // Unknown hardware serializes back to the same shape Keel sends.
        assert_eq!(serde_json::to_value(Hardware::default()).unwrap(), serde_json::json!({"kind":"unknown","vendor":null,"model":null,"provider":null}));
    }

    #[test]
    fn alerts_shape() {
        let a: AlertList = serde_json::from_str(r#"{"alerts":[{"id":"a1","level":"danger","title":"Disco","detail":"/ a 91 %"}],"history":[]}"#).unwrap();
        assert_eq!(a.alerts[0].level, "danger");
    }
}
