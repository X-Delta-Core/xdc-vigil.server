<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/account.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="pt-BR/account.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="es/account.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="fr/account.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="de/account.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="assets/v1/page-account-en.svg" width="100%" alt="XDC Vigil · Account — every device, one list. Optional account: encrypted server list, device approval, hand-off to the computer."/>

# Vigil account (specification, not in the app)

> **Status: not part of the app.** This is the specification of the server-side module (`Xdc.Modules.Vigil` in xdc-api) that the current app has not used since 0.2.0. The app has no account: nothing in it signs in, syncs a server list or uses the account mailbox. The account code was removed from the app and from the Rust core. The design is kept as the reference for the server module and its test vectors, and for a possible return.
>
> What replaced it is the direct phone-to-computer link ("Ligar telemóvel" on the computer, "Computadores" on the phone): no account and no relay, nothing stored on X Delta Core servers. See [Flows in the app README](../app/README.md#flows). Everything below describes the design and the server module, not behaviour of the app today.

<img src="assets/v1/flow-account-en.svg" width="100%" alt="Vigil account: sign in with Google or the X Delta Core account, the new device waits, both screens show the same 6 digits and a trusted device approves it, the server list stays encrypted, and the phone hands servers to the computer through the account mailbox."/>

The Vigil account was designed as **optional**: it would sync the list of servers between the user's own devices and let the phone hand a server to the desktop without being on the same network. The app works fully without it, and since 0.2.0 it does not include it at all.

The backend is the `vigil` module of xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), which is still in xdc-api (enabled with `VIGIL_ENABLED`). The client was `account.rs` (requests and the account client), `vault.rs` (vault crypto) and `link.rs` (adding a device) in the Rust core; these files no longer exist in `core/src`. The only client-side leftovers are the test vectors and their generator (section 10).

## 1. Rules

1. **The account never grants access to any server.** A server is still added only with a code from Keel (scanned as a QR code by a phone, or pasted on a computer, contract section 1.1) and an administrator approving the 6-digit code in Keel (`vigil-pairing.md` in [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server)), or delegated to a computer by a phone that holds the Administrator role there. Each device keeps its own Keel Ed25519 key. Keel keys are never synced and never sent to xdc-api.
2. **Zero knowledge.** xdc-api stores the server list only as ciphertext under a vault key it never sees.
3. **No long-lived bearer tokens.** After sign-in, every account request is signed by the device's own account key.
4. **Losing every device loses the vault.** Recovery without any device creates a new, empty vault. The app says so before it does it.

What xdc-api can see: that an account exists for a Google or X Delta Core account (stored only as an HMAC of the provider and subject), the devices' public keys, names and platforms, when they were last seen, the size and version of the vault ciphertext, and mailbox message sizes and times. It cannot see server names, URLs, keys or anything inside the vault or a hand-off.

What a malicious or compromised xdc-api can do: refuse service, delete the vault, or replay an old vault (the app refuses a version or epoch lower than the highest it has seen since it signed in). It cannot read the vault, add its own device without a human comparing 6 digits on two screens, or give any device access to a server.

## 2. Keys on each device

| Key | Algorithm | Purpose | Storage |
|---|---|---|---|
| Keel device key | Ed25519 | Signs Keel requests (pairing contract). Unchanged. | Platform keystore |
| Account key | Ed25519 | Signs every account request. Separate from the Keel key, so xdc-api cannot link a device to its Keel servers. | Platform keystore |
| Box key | X25519 | Receives the vault key. | Platform keystore |
| Vault key | 32 random bytes | Encrypts the server list. Same on every trusted device. | Platform keystore |

All seeds are generated in the Rust core from the OS CSPRNG and handed to Dart to be sealed by `flutter_secure_storage` (Keychain, Android Keystore, DPAPI). The Keel device seed is unsealed only for the duration of one call. The account keys and the vault key stay in the app's memory while the user is signed in, and are dropped on sign-out.

## 3. Sign-in

Two providers: **Google** (system browser, section 3.1) and the **X Delta Core account** (`xdc`, e-mail and password, section 3.2). `GET /auth/providers` lists the ones configured.

### 3.1 Google (system browser, PKCE)

The app never sees a Google password or token. It uses Google through xdc-api in the **system browser** with an app-level PKCE pair, as in RFC 8252:

1. The app creates `verifier` (32 random bytes, base64url) and `challenge = base64url(SHA-256(verifier))`. It starts a one-shot loopback listener on `http://127.0.0.1:<random port>/vigil-account` (RFC 8252 section 7.3).
2. It opens `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` in the system browser.
3. xdc-api runs Google's own OAuth flow (its own state, binding cookie, PKCE and nonce, scope `openid`) with the dedicated **Vigil** client `VIGIL_GOOGLE_CLIENT_ID`. Redirect URI: `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. On success xdc-api finds or creates the account for `(provider, sub)` and redirects to `<return>?code=<64 hex>` (or `?error=sign_in_failed`). The code is valid for 60 seconds and once.
5. The app calls `POST /api/vigil/auth/exchange`, **signed with its new account key** (section 4, `X-Vigil-Device` = the account public key), with body:

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

xdc-api checks the code, `SHA-256(verifier)` against the stored challenge, that `sign_key` equals the header and verifies the signature, and that both keys are valid (Ed25519 point not of small order, X25519 key not all zeros). It answers:

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- The **first** device of an account, or the first after every trusted device was removed, is `trusted` and creates a new vault (section 6). If an old vault existed with no trusted device left, xdc-api deletes it first.
- Any other device is `pending` until a trusted device approves it (section 7).

Accepted `return` values: `http://127.0.0.1:<1024..65535>/vigil-account` and `vigil://account`.

### 3.2 X Delta Core account (e-mail and password)

`POST /api/vigil/auth/password`, signed like `/auth/exchange`, body `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. xdc-api runs the site's own login checks (password hash, per-IP and per-e-mail limits, disabled accounts, and the 6-digit code when the account has two-step verification) and answers like `/auth/exchange`. Errors: `401 invalid_credentials` (the same for an unknown e-mail, a wrong password or a disabled account), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. The password goes only to xdc-api over TLS and is never stored or logged by the app or the module.

Accounts are separate per provider: a Google account and an X Delta Core account are two Vigil accounts, even with the same e-mail. The Vigil module stores no e-mail and no name for the account, only an HMAC of `(provider, subject)`.

## 4. Signed account requests

Every request after sign-in carries:

| Header | Value |
|---|---|
| `X-Vigil-Device` | account device id (`ad_…`); for `/auth/exchange`, the account public key |
| `X-Vigil-Time` | Unix seconds |
| `X-Vigil-Nonce` | 16 random bytes, base64url |
| `X-Vigil-Signature` | Ed25519 signature, base64url |

Signed message (the Keel request format with its own label, so a signature for one can never be used for the other):

```
"XDC-VIGIL-ACCOUNT-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

xdc-api rejects the request (`401 invalid_signature`) if the clock differs by more than 60 seconds, the nonce was used by that device in the last 10 minutes, the device is unknown, or the signature fails. Signatures are checked with strict verification. base64url is always without padding.

## 5. Endpoints

Errors are `{"error": "<code>", "reference": "<request id>"}`. Bodies are JSON unless stated. Request bodies are capped at 256 KiB (mailbox: 64 KiB).

| Method and path | Who | What it does |
|---|---|---|
| `GET /auth/providers` | anyone | `{"providers": ["google", "xdc"]}` (only those configured). |
| `GET /auth/{p}/start` | anyone | Section 3. |
| `GET /auth/{p}/callback` | provider | Section 3. |
| `POST /auth/exchange` | new device | Section 3.1. |
| `POST /auth/password` | new device | Section 3.2. |
| `GET /account` | any device | This device, every device (`id, name, platform, state, sign_key, box_key, created, last_seen`) and `vault: {version, epoch, updated}`. |
| `POST /account/reset` | any device | Body `{"confirm": "reset"}`. Recovery: deletes the vault, every other device, links and mailboxes; this device becomes the only trusted one with a new epoch. |
| `DELETE /account` | trusted | Deletes the account and everything in it. |
| `DELETE /devices/self` | any device | This device leaves the account. |
| `DELETE /devices/{id}` | trusted | Revokes another device and rotates the vault key (section 6.3). |
| `GET /vault` | trusted | `{"version", "epoch", "blob", "wrap"}`: the ciphertext and this device's wrap record for the current epoch (or `null`). |
| `PUT /vault` | trusted | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. `409 version_conflict` otherwise: the app re-reads, merges and retries. |
| `POST /link` | pending | Section 7. |
| `GET /link` | pending | Section 7. |
| `POST /link/reveal` | pending | Section 7. |
| `GET /links` | trusted | Open link requests. |
| `POST /links/{id}/answer` | trusted | Section 7. |
| `GET /links/{id}` | trusted | Section 7. |
| `POST /links/{id}/approve` | trusted | Section 7. |
| `POST /links/{id}/reject` | trusted | Section 7. |
| `POST /mailbox/{device}` | trusted | Section 8. |
| `GET /mailbox` | trusted | Section 8. |

All paths are under `/api/vigil`. A `pending` device gets `403 device_pending` on anything marked trusted.

## 6. Vault

### 6.1 Contents

The plaintext is JSON:

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` is the list of trusted devices as the devices themselves agreed it, inside the authenticated vault. A device only wraps the vault key for keys in this list, so xdc-api cannot slip in a key.
- `handoff_key` is the device's **Keel** device public key, used only to find a desktop's mailbox from its hand-off QR code (section 8). Each device writes its own entry once it is trusted. It is never sent to xdc-api in clear.
- `servers[].devices` lists the account devices that hold their own Keel pairing for that server, and `admins` those whose pairing is Administrator (only they can delegate it to a computer). A server disappears from the vault when no device holds it any more. The other devices show it under **On other devices**, without access: a phone pairs it by scanning Keel's QR code; a computer receives it from a phone that is Administrator there (section 8.2), or pairs it with a code from Keel (contract section 1.1).
- No Keel device key, device id at Keel, role or signature is ever written to the vault.

### 6.2 Encryption

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Binding the version into the AAD means xdc-api cannot present an old blob as a newer version; the app also remembers the highest version it has accepted and refuses anything lower. Blobs are at most 128 KiB.

The vault key is wrapped for each trusted device's box key:

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Each wrap record is signed by the trusted device that made it, and xdc-api and the recipient both check that signature:

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

The recipient accepts a wrap only from a device in its own vault device list (or, when joining, from the approver it compared codes with).

### 6.3 Rotation

Revoking a device (`DELETE /devices/{id}`) carries a new vault key in the same request: body `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` with one wrap for every remaining trusted device. xdc-api applies it in one transaction and refuses it (`409`) unless the wraps cover exactly the remaining trusted devices. The revoked device knew the old key, so everything written afterwards is under the new one. A device that signs itself out (`DELETE /devices/self`) does not rotate; the next revoke does.

## 7. Adding a device

A new device signs in and is `pending`. A trusted device must approve it, after the user checks that both screens show the same 6 digits. The exchange is a commit-then-reveal numeric comparison, so xdc-api in the middle cannot choose keys that produce a matching code (it would have to guess, 1 in a million per attempt):

1. **New device** picks `r_new` (16 random bytes) and sends `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Answer: `{"link": "al_<24 hex>", "expires"}` (10 minutes).
2. **Trusted device** lists `GET /links`, the user opens the request, it picks `r_old` (16 bytes) and sends `POST /links/{id}/answer {"rand": r_old}`.
3. **New device** polls `GET /link` until it gets the approver (`id, sign_key, box_key, name, platform`) and `rand`, then sends `POST /link/reveal {"reveal": r_new}`. xdc-api checks it against the commit.
4. **Both** compute and show

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   The trusted device checks the reveal against the commit itself before showing anything.
5. If the codes match, the user taps **Approve** on the trusted device. It adds the new device to the vault device list, writes the vault and a signed wrap for the new box key: `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. The device becomes `trusted`. **Reject** deletes the request. The new device shows it as refused or expired and offers to sign out or to start from zero (section 1, rule 4); opening the account screen again starts a new request.
6. The new device reads `GET /vault`, checks that the wrap is signed by the approver it compared codes with, and unwraps the vault key.

## 8. Hand-off mailbox

Contract section 6.1 of `vigil-pairing.md` is unchanged: the desktop shows its `vigil://delegate` QR code, the phone delegates on Keel and seals the bundle with the secret `s` from that QR code. The mailbox only changes how the sealed bytes travel when both devices are trusted in the same account:

1. The phone looks for a device in its vault whose `handoff_key` equals the QR code's `k`. If there is one, it sends the sealed bytes (exactly what it would POST to `http://<h>/vigil/handoff`) with `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Otherwise it uses the LAN as before. If the mailbox fails, it falls back to the LAN.
2. The desktop, while its QR code is on screen, polls `GET /mailbox` every 3 seconds. xdc-api returns `{"messages": [{"id", "from", "created", "body"}]}` and **deletes** them in the same transaction. The desktop opens each body with the secret only it and the phone know, checks every `keel_sig` exactly as on the LAN, then pins the key and makes its first signed request to Keel.

### 8.2 Automatic hand-off to a computer of the account

When the user signs in on a computer with the same account and approves it on the phone (section 7, 6 digits on both screens), the phone hands it its servers with no QR code and no shared network:

1. The computer, once trusted, writes its own vault entry with `handoff_key` = its Keel device public key.
2. The phone, while the app is open (after each sync, at least once a minute), looks at every computer in the vault that has a `handoff_key`. For every server where the phone holds an **Administrator** pairing and the computer is not yet in `servers[].devices`, it calls Keel `POST /api/vigil/v1/devices` with that key, name and platform (contract 6.1 step 2). Keel decides, as always; a delegation is not repeated for 15 minutes while the computer has not picked it up.
3. There is no QR secret in this flow, so the phone seals the bundle (the same `{"v":1,"servers":[...]}` with `keel_sig`) to the computer's **box key**, which it knows from the authenticated vault:

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. The phone posts it to the computer's mailbox. The computer polls its mailbox every 10 seconds while the app is open, opens the bundle with its box key and checks every `keel_sig` exactly as contract 6.1 step 4 says, then pins the key and makes its first signed request to Keel.

Servers where the phone is only **Operator** cannot be delegated (Keel refuses): the phone lists them as such, and the computer shows them as "abrir no telemóvel para autorizar"; the computer can also pair them itself with a code from Keel (contract section 1.1, "Adicionar com código"). The phone shows a list of every delivery and its state. A server paired on the phone later is delivered the same way at the next sync.

Limits: messages expire after **10 minutes**; body at most **64 KiB**; at most 16 waiting messages per mailbox; a sender may post 30 messages per hour; `GET /mailbox` 120 times per minute per device. xdc-api sees only ciphertext it cannot open (it never sees `s`).

## 9. Abuse limits and logging

- Per IP: sign-in start and callback 30 per 15 minutes, exchange 20 per 15 minutes, signed requests 600 per minute.
- Per account: at most 20 devices, 3 pending at once (pending devices expire after 24 hours), one open link per pending device.
- In the app: a vault holds at most 20 devices and 256 servers; a `409 version_conflict` is retried 3 times; e-mail up to 254 and password up to 1024 characters.
- App timings: the new device and the approving device poll the link every 2 seconds; the account screen refreshes open requests every 10 seconds; a phone syncs at start-up, after any change and every minute; a computer syncs at start-up and after changes, and checks its mailbox every 10 seconds (every 3 seconds while its hand-off QR code is on screen). There are no push notifications yet.
- Audit log (`vigil_audit`): sign-in, device added, approved, rejected, revoked, signed out, vault written, rotation, reset, account deleted, mailbox posted. Each row has the account, device, event, time and an HMAC of the IP address. Ciphertext, keys, wraps, nonces, codes and signatures are never logged.

## 10. Test vectors

`core/tests/vectors/account-v1.json` is generated by `tools/gen_account_vectors.py` (Python + `cryptography`). The Rust core reproduces every value; xdc-api keeps an identical copy (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) and reproduces the ones it verifies: the request message and signature, the PKCE challenge, the link commitment, the wrap-signature message and signature.

## 11. Configuration

Server: `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET`; for the X Delta Core account, `XDC_SITE_ENABLED=true` and `ConnectionStrings__Default`. Migrations: `dotnet Xdc.Api.dll migrate vigil`.

App: none. The 0.2.0 app does not connect to the account server. In the earlier design the app used `https://api.xdeltacore.com` (overridable by a build-time `--dart-define=VIGIL_ACCOUNT_URL=...` in debug builds only).

## 12. Not in v1

Besides the app no longer including the account, the design left out:

- iOS uses the same loopback sign-in for now; ASWebAuthenticationSession with `vigil://account` is planned and already accepted by the backend.
- Push notifications for link requests and mailbox messages (the app polls while it is open).
- Linking a Google and an X Delta Core sign-in to one Vigil account.

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
