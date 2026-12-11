// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:1a8200f7748b1b62 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
/// Base version (MAJOR.MINOR.PATCH). Must equal `version:` in pubspec.yaml (without `+build`);
/// `scripts/release.py` and the tests check it.
const String baseVersion = '0.3.0';

/// Version of this build, compared with the signed release manifest by the updater.
///
/// Release builds get it from CI (`--dart-define=VIGIL_VERSION=...`): every push to `main` publishes a
/// prototype numbered MAJOR.MINOR.(run number), always higher than the one before, so installed apps see each
/// new commit as an update. Local builds use [baseVersion].
const String appVersion = String.fromEnvironment('VIGIL_VERSION', defaultValue: baseVersion);
