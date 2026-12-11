<p align="right">
<a href="../account.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/account.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/account.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/account.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/account.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-account-de.svg" width="100%" alt="XDC Vigil · Konto — jedes Gerät, eine Liste. Optionales Konto: verschlüsselte Serverliste, Genehmigung von Geräten, Übergabe an den Computer."/>

# Vigil-Konto (Spezifikation, nicht in der App)

> **Status: nicht Teil der App.** Dies ist die Spezifikation des serverseitigen Moduls (`Xdc.Modules.Vigil` in xdc-api), das die aktuelle App seit 0.2.0 nicht mehr nutzt. Die App hat kein Konto: Nichts darin meldet an, synchronisiert eine Serverliste oder nutzt das Postfach des Kontos. Der Kontocode wurde aus der App und aus dem Rust-Kern entfernt. Das Design bleibt als Referenz für das Servermodul und seine Testvektoren sowie für eine mögliche Rückkehr erhalten.
>
> Ersetzt wurde es durch die direkte Verbindung von Smartphone zu Computer („Ligar telemóvel“ am Computer, „Computadores“ am Smartphone): kein Konto und kein Relay, nichts wird auf den Servern von X Delta Core gespeichert. Siehe [Abläufe im App-README](../../app/README.md#flows). Alles Folgende beschreibt das Design und das Servermodul, nicht das heutige Verhalten der App.

<img src="../assets/v1/flow-account-de.svg" width="100%" alt="Vigil-Konto: Anmeldung mit Google oder dem X-Delta-Core-Konto, das neue Gerät wartet, beide Bildschirme zeigen dieselben 6 Ziffern und ein vertrauenswürdiges Gerät genehmigt es, die Serverliste bleibt verschlüsselt, und das Smartphone übergibt Server über das Postfach des Kontos an den Computer."/>

Das Vigil-Konto war als **optional** entworfen: Es sollte die Serverliste zwischen den eigenen Geräten des Nutzers synchronisieren und das Smartphone einen Server an den Computer übergeben lassen, ohne im selben Netzwerk zu sein. Die App funktioniert auch ohne Konto vollständig, und seit 0.2.0 enthält sie es gar nicht mehr.

Das Backend ist das Modul `vigil` von xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), das weiterhin in xdc-api liegt (aktiviert mit `VIGIL_ENABLED`). Der Client waren `account.rs` (Anfragen und der Konto-Client), `vault.rs` (Kryptografie des Tresors) und `link.rs` (ein Gerät hinzufügen) im Rust-Kern; diese Dateien gibt es in `core/src` nicht mehr. Die einzigen Überreste auf der Client-Seite sind die Testvektoren und ihr Generator (Abschnitt 10).

## 1. Regeln

1. **Das Konto gewährt nie Zugriff auf irgendeinen Server.** Ein Server wird weiterhin nur mit einem Code aus Keel hinzugefügt (von einem Smartphone als QR-Code gescannt oder auf einem Computer eingefügt, Abschnitt 1.1 des Vertrags) und mit einem Administrator, der den 6-stelligen Code in Keel genehmigt (`vigil-pairing.md` in [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server)), oder von einem Smartphone, das dort die Rolle Administrator hat, an einen Computer delegiert. Jedes Gerät behält seinen eigenen Ed25519-Schlüssel für Keel. Keel-Schlüssel werden nie synchronisiert und nie an xdc-api geschickt.
2. **Zero Knowledge.** xdc-api speichert die Serverliste nur als Chiffretext unter einem Tresorschlüssel, den es nie sieht.
3. **Keine langlebigen Bearer-Tokens.** Nach der Anmeldung ist jede Kontoanfrage mit dem eigenen Kontoschlüssel des Geräts signiert.
4. **Gehen alle Geräte verloren, ist der Tresor verloren.** Eine Wiederherstellung ohne jedes Gerät legt einen neuen, leeren Tresor an. Die App sagt das, bevor sie es tut.

Was xdc-api sehen kann: dass es ein Konto für ein Google- oder X-Delta-Core-Konto gibt (nur als HMAC von Anbieter und Subjekt gespeichert), die öffentlichen Schlüssel, Namen und Plattformen der Geräte, wann sie zuletzt gesehen wurden, Größe und Version des Chiffretexts des Tresors sowie Größe und Zeitpunkt der Nachrichten im Postfach. Es kann keine Servernamen, URLs, Schlüssel oder irgendetwas im Tresor oder in einer Übergabe sehen.

Was ein bösartiges oder kompromittiertes xdc-api tun kann: den Dienst verweigern, den Tresor löschen oder einen alten Tresor wieder einspielen (die App lehnt eine Version oder Epoche ab, die niedriger ist als die höchste, die sie seit der Anmeldung gesehen hat). Es kann den Tresor nicht lesen, kein eigenes Gerät hinzufügen, ohne dass ein Mensch 6 Ziffern auf zwei Bildschirmen vergleicht, und keinem Gerät Zugriff auf einen Server geben.

## 2. Schlüssel auf jedem Gerät

| Schlüssel | Algorithmus | Zweck | Speicherung |
|---|---|---|---|
| Geräteschlüssel für Keel | Ed25519 | Signiert Anfragen an Keel (Kopplungsvertrag). Unverändert. | Schlüsselspeicher der Plattform |
| Kontoschlüssel | Ed25519 | Signiert jede Kontoanfrage. Getrennt vom Keel-Schlüssel, sodass xdc-api ein Gerät nicht mit seinen Keel-Servern verknüpfen kann. | Schlüsselspeicher der Plattform |
| Box-Schlüssel | X25519 | Empfängt den Tresorschlüssel. | Schlüsselspeicher der Plattform |
| Tresorschlüssel | 32 Zufallsbytes | Verschlüsselt die Serverliste. Auf jedem vertrauenswürdigen Gerät gleich. | Schlüsselspeicher der Plattform |

Alle Seeds werden im Rust-Kern aus dem CSPRNG des Betriebssystems erzeugt und an Dart übergeben, um von `flutter_secure_storage` versiegelt zu werden (Keychain, Android Keystore, DPAPI). Der Geräte-Seed für Keel wird nur für die Dauer eines Aufrufs entsiegelt. Die Kontoschlüssel und der Tresorschlüssel bleiben im Speicher der App, solange der Nutzer angemeldet ist, und werden beim Abmelden verworfen.

## 3. Anmeldung

Zwei Anbieter: **Google** (Browser des Systems, Abschnitt 3.1) und das **X-Delta-Core-Konto** (`xdc`, E-Mail und Passwort, Abschnitt 3.2). `GET /auth/providers` listet die konfigurierten auf.

### 3.1 Google (Browser des Systems, PKCE)

Die App sieht nie ein Google-Passwort oder -Token. Sie nutzt Google über xdc-api im **Browser des Systems** mit einem PKCE-Paar auf App-Ebene, wie in RFC 8252:

1. Die App erzeugt `verifier` (32 Zufallsbytes, base64url) und `challenge = base64url(SHA-256(verifier))`. Sie startet einen einmaligen Loopback-Listener auf `http://127.0.0.1:<random port>/vigil-account` (RFC 8252 Abschnitt 7.3).
2. Sie öffnet `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` im Browser des Systems.
3. xdc-api führt den eigenen OAuth-Ablauf von Google aus (eigener State, bindendes Cookie, PKCE und Nonce, Scope `openid`) mit dem eigenen **Vigil**-Client `VIGIL_GOOGLE_CLIENT_ID`. Weiterleitungs-URI: `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. Bei Erfolg findet oder erstellt xdc-api das Konto für `(provider, sub)` und leitet weiter zu `<return>?code=<64 hex>` (oder `?error=sign_in_failed`). Der Code ist 60 Sekunden und einmal gültig.
5. Die App ruft `POST /api/vigil/auth/exchange` auf, **signiert mit ihrem neuen Kontoschlüssel** (Abschnitt 4, `X-Vigil-Device` = der öffentliche Kontoschlüssel), mit dem Body:

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

xdc-api prüft den Code, `SHA-256(verifier)` gegen die gespeicherte Challenge, dass `sign_key` dem Header entspricht, verifiziert die Signatur und prüft, dass beide Schlüssel gültig sind (Ed25519-Punkt nicht von kleiner Ordnung, X25519-Schlüssel nicht nur Nullen). Es antwortet:

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- Das **erste** Gerät eines Kontos, oder das erste, nachdem alle vertrauenswürdigen Geräte entfernt wurden, ist `trusted` und legt einen neuen Tresor an (Abschnitt 6). Gab es einen alten Tresor ohne verbleibendes vertrauenswürdiges Gerät, löscht xdc-api ihn zuerst.
- Jedes andere Gerät ist `pending`, bis ein vertrauenswürdiges Gerät es genehmigt (Abschnitt 7).

Akzeptierte Werte für `return`: `http://127.0.0.1:<1024..65535>/vigil-account` und `vigil://account`.

### 3.2 X-Delta-Core-Konto (E-Mail und Passwort)

`POST /api/vigil/auth/password`, signiert wie `/auth/exchange`, Body `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. xdc-api führt die eigenen Login-Prüfungen der Website aus (Passwort-Hash, Limits pro IP und pro E-Mail, deaktivierte Konten und den 6-stelligen Code, wenn das Konto die Zwei-Schritt-Bestätigung nutzt) und antwortet wie `/auth/exchange`. Fehler: `401 invalid_credentials` (gleich für eine unbekannte E-Mail, ein falsches Passwort oder ein deaktiviertes Konto), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. Das Passwort geht nur über TLS an xdc-api und wird weder von der App noch vom Modul gespeichert oder protokolliert.

Konten sind pro Anbieter getrennt: Ein Google-Konto und ein X-Delta-Core-Konto sind zwei Vigil-Konten, auch mit derselben E-Mail. Das Vigil-Modul speichert für das Konto keine E-Mail und keinen Namen, nur ein HMAC von `(provider, subject)`.

## 4. Signierte Kontoanfragen

Jede Anfrage nach der Anmeldung trägt:

| Header | Wert |
|---|---|
| `X-Vigil-Device` | ID des Kontogeräts (`ad_…`); für `/auth/exchange` der öffentliche Kontoschlüssel |
| `X-Vigil-Time` | Unix-Sekunden |
| `X-Vigil-Nonce` | 16 Zufallsbytes, base64url |
| `X-Vigil-Signature` | Ed25519-Signatur, base64url |

Signierte Nachricht (das Anfrageformat von Keel mit einem eigenen Label, sodass eine Signatur für das eine nie für das andere verwendet werden kann):

```
"XDC-VIGIL-ACCOUNT-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

xdc-api lehnt die Anfrage ab (`401 invalid_signature`), wenn die Uhr um mehr als 60 Sekunden abweicht, die Nonce von diesem Gerät in den letzten 10 Minuten verwendet wurde, das Gerät unbekannt ist oder die Signatur nicht stimmt. Signaturen werden strikt verifiziert. base64url ist immer ohne Padding.

## 5. Endpunkte

Fehler sind `{"error": "<code>", "reference": "<request id>"}`. Bodys sind JSON, sofern nicht anders angegeben. Anfrage-Bodys sind auf 256 KiB begrenzt (Postfach: 64 KiB).

| Methode und Pfad | Wer | Was es tut |
|---|---|---|
| `GET /auth/providers` | alle | `{"providers": ["google", "xdc"]}` (nur die konfigurierten). |
| `GET /auth/{p}/start` | alle | Abschnitt 3. |
| `GET /auth/{p}/callback` | Anbieter | Abschnitt 3. |
| `POST /auth/exchange` | neues Gerät | Abschnitt 3.1. |
| `POST /auth/password` | neues Gerät | Abschnitt 3.2. |
| `GET /account` | jedes Gerät | Dieses Gerät, alle Geräte (`id, name, platform, state, sign_key, box_key, created, last_seen`) und `vault: {version, epoch, updated}`. |
| `POST /account/reset` | jedes Gerät | Body `{"confirm": "reset"}`. Wiederherstellung: löscht den Tresor, alle anderen Geräte, Verknüpfungen und Postfächer; dieses Gerät wird das einzige vertrauenswürdige, mit einer neuen Epoche. |
| `DELETE /account` | vertrauenswürdig | Löscht das Konto und alles darin. |
| `DELETE /devices/self` | jedes Gerät | Dieses Gerät verlässt das Konto. |
| `DELETE /devices/{id}` | vertrauenswürdig | Widerruft ein anderes Gerät und wechselt den Tresorschlüssel (Abschnitt 6.3). |
| `GET /vault` | vertrauenswürdig | `{"version", "epoch", "blob", "wrap"}`: der Chiffretext und der Verpackungseintrag dieses Geräts für die aktuelle Epoche (oder `null`). |
| `PUT /vault` | vertrauenswürdig | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. Sonst `409 version_conflict`: Die App liest neu, führt zusammen und versucht es erneut. |
| `POST /link` | ausstehend | Abschnitt 7. |
| `GET /link` | ausstehend | Abschnitt 7. |
| `POST /link/reveal` | ausstehend | Abschnitt 7. |
| `GET /links` | vertrauenswürdig | Offene Verknüpfungsanfragen. |
| `POST /links/{id}/answer` | vertrauenswürdig | Abschnitt 7. |
| `GET /links/{id}` | vertrauenswürdig | Abschnitt 7. |
| `POST /links/{id}/approve` | vertrauenswürdig | Abschnitt 7. |
| `POST /links/{id}/reject` | vertrauenswürdig | Abschnitt 7. |
| `POST /mailbox/{device}` | vertrauenswürdig | Abschnitt 8. |
| `GET /mailbox` | vertrauenswürdig | Abschnitt 8. |

Alle Pfade liegen unter `/api/vigil`. Ein `pending`-Gerät erhält `403 device_pending` bei allem, was als vertrauenswürdig markiert ist.

## 6. Tresor

### 6.1 Inhalt

Der Klartext ist JSON:

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` ist die Liste der vertrauenswürdigen Geräte, wie die Geräte selbst sie vereinbart haben, im authentifizierten Tresor. Ein Gerät verpackt den Tresorschlüssel nur für Schlüssel aus dieser Liste, sodass xdc-api keinen Schlüssel einschmuggeln kann.
- `handoff_key` ist der öffentliche Geräteschlüssel des Geräts für **Keel**, nur verwendet, um das Postfach eines Computers anhand seines QR-Codes für die Übergabe zu finden (Abschnitt 8). Jedes Gerät schreibt seinen eigenen Eintrag, sobald es vertrauenswürdig ist. Er wird nie im Klartext an xdc-api geschickt.
- `servers[].devices` listet die Geräte des Kontos, die eine eigene Kopplung mit Keel für diesen Server halten, und `admins` diejenigen, deren Kopplung Administrator ist (nur sie können ihn an einen Computer delegieren). Ein Server verschwindet aus dem Tresor, wenn kein Gerät ihn mehr hält. Die anderen Geräte zeigen ihn unter **Auf anderen Geräten**, ohne Zugriff: Ein Smartphone koppelt ihn durch Scannen des QR-Codes von Keel; ein Computer erhält ihn von einem Smartphone, das dort Administrator ist (Abschnitt 8.2), oder koppelt ihn mit einem Code aus Keel (Abschnitt 1.1 des Vertrags).
- Kein Geräteschlüssel für Keel, keine Geräte-ID bei Keel, keine Rolle und keine Signatur wird je in den Tresor geschrieben.

### 6.2 Verschlüsselung

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Weil die Version in die AAD eingebunden ist, kann xdc-api einen alten Blob nicht als neuere Version ausgeben; die App merkt sich außerdem die höchste Version, die sie akzeptiert hat, und lehnt alles Niedrigere ab. Blobs sind höchstens 128 KiB groß.

Der Tresorschlüssel wird für den Box-Schlüssel jedes vertrauenswürdigen Geräts verpackt:

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Jeder Verpackungseintrag ist von dem vertrauenswürdigen Gerät signiert, das ihn erstellt hat, und xdc-api wie der Empfänger prüfen diese Signatur:

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

Der Empfänger akzeptiert eine Verpackung nur von einem Gerät aus seiner eigenen Geräteliste im Tresor (oder, beim Beitritt, von dem genehmigenden Gerät, mit dem er die Codes verglichen hat).

### 6.3 Wechsel

Der Widerruf eines Geräts (`DELETE /devices/{id}`) trägt in derselben Anfrage einen neuen Tresorschlüssel: Body `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` mit einer Verpackung für jedes verbleibende vertrauenswürdige Gerät. xdc-api wendet das in einer Transaktion an und lehnt es ab (`409`), wenn die Verpackungen nicht genau die verbleibenden vertrauenswürdigen Geräte abdecken. Das widerrufene Gerät kannte den alten Schlüssel, daher steht alles, was danach geschrieben wird, unter dem neuen. Ein Gerät, das sich selbst abmeldet (`DELETE /devices/self`), löst keinen Wechsel aus; das erledigt der nächste Widerruf.

## 7. Ein Gerät hinzufügen

Ein neues Gerät meldet sich an und ist `pending`. Ein vertrauenswürdiges Gerät muss es genehmigen, nachdem der Nutzer geprüft hat, dass beide Bildschirme dieselben 6 Ziffern zeigen. Der Austausch ist ein numerischer Vergleich nach dem Prinzip Commit-then-Reveal, sodass xdc-api in der Mitte keine Schlüssel wählen kann, die einen passenden Code ergeben (es müsste raten, 1 zu einer Million pro Versuch):

1. **Das neue Gerät** wählt `r_new` (16 Zufallsbytes) und sendet `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Antwort: `{"link": "al_<24 hex>", "expires"}` (10 Minuten).
2. **Das vertrauenswürdige Gerät** listet `GET /links`, der Nutzer öffnet die Anfrage, das Gerät wählt `r_old` (16 Bytes) und sendet `POST /links/{id}/answer {"rand": r_old}`.
3. **Das neue Gerät** fragt `GET /link` ab, bis es das genehmigende Gerät (`id, sign_key, box_key, name, platform`) und `rand` erhält, und sendet dann `POST /link/reveal {"reveal": r_new}`. xdc-api prüft es gegen das Commitment.
4. **Beide** berechnen und zeigen

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   Das vertrauenswürdige Gerät prüft das Reveal selbst gegen das Commitment, bevor es irgendetwas anzeigt.
5. Stimmen die Codes überein, tippt der Nutzer auf dem vertrauenswürdigen Gerät auf **Genehmigen**. Es fügt das neue Gerät der Geräteliste im Tresor hinzu, schreibt den Tresor und eine signierte Verpackung für den neuen Box-Schlüssel: `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. Das Gerät wird `trusted`. **Ablehnen** löscht die Anfrage. Das neue Gerät zeigt sie als abgelehnt oder abgelaufen an und bietet an, sich abzumelden oder bei null anzufangen (Abschnitt 1, Regel 4); öffnet man die Kontoansicht erneut, beginnt eine neue Anfrage.
6. Das neue Gerät liest `GET /vault`, prüft, dass die Verpackung von dem genehmigenden Gerät signiert ist, mit dem es die Codes verglichen hat, und entpackt den Tresorschlüssel.

## 8. Postfach für die Übergabe

Abschnitt 6.1 des Vertrags `vigil-pairing.md` bleibt unverändert: Der Computer zeigt seinen QR-Code `vigil://delegate`, das Smartphone delegiert bei Keel und versiegelt das Paket mit dem Geheimnis `s` aus diesem QR-Code. Das Postfach ändert nur, wie die versiegelten Bytes reisen, wenn beide Geräte im selben Konto vertrauenswürdig sind:

1. Das Smartphone sucht in seinem Tresor ein Gerät, dessen `handoff_key` dem `k` des QR-Codes entspricht. Gibt es eines, schickt es die versiegelten Bytes (genau das, was es per POST an `http://<h>/vigil/handoff` senden würde) mit `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Sonst nutzt es wie bisher das LAN. Scheitert das Postfach, weicht es auf das LAN aus.
2. Der Computer fragt, solange sein QR-Code auf dem Bildschirm ist, alle 3 Sekunden `GET /mailbox` ab. xdc-api gibt `{"messages": [{"id", "from", "created", "body"}]}` zurück und **löscht** sie in derselben Transaktion. Der Computer öffnet jeden Body mit dem Geheimnis, das nur er und das Smartphone kennen, prüft jede `keel_sig` genau wie im LAN, pinnt dann den Schlüssel und macht seine erste signierte Anfrage an Keel.

### 8.2 Automatische Übergabe an einen Computer des Kontos

Meldet sich der Nutzer auf einem Computer mit demselben Konto an und genehmigt ihn auf dem Smartphone (Abschnitt 7, 6 Ziffern auf beiden Bildschirmen), übergibt das Smartphone ihm seine Server ohne QR-Code und ohne gemeinsames Netzwerk:

1. Der Computer schreibt, sobald er vertrauenswürdig ist, seinen eigenen Eintrag in den Tresor mit `handoff_key` = sein öffentlicher Geräteschlüssel für Keel.
2. Das Smartphone schaut, solange die App offen ist (nach jeder Synchronisierung, mindestens einmal pro Minute), auf jeden Computer im Tresor, der einen `handoff_key` hat. Für jeden Server, auf dem das Smartphone eine Kopplung als **Administrator** hält und der Computer noch nicht in `servers[].devices` steht, ruft es bei Keel `POST /api/vigil/v1/devices` mit diesem Schlüssel, Namen und dieser Plattform auf (Vertrag 6.1, Schritt 2). Keel entscheidet, wie immer; eine Delegation wird 15 Minuten lang nicht wiederholt, solange der Computer sie nicht abgeholt hat.
3. In diesem Ablauf gibt es kein Geheimnis aus einem QR-Code, daher versiegelt das Smartphone das Paket (dasselbe `{"v":1,"servers":[...]}` mit `keel_sig`) für den **Box-Schlüssel** des Computers, den es aus dem authentifizierten Tresor kennt:

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. Das Smartphone legt es im Postfach des Computers ab. Der Computer fragt sein Postfach alle 10 Sekunden ab, solange die App offen ist, öffnet das Paket mit seinem Box-Schlüssel und prüft jede `keel_sig` genau so, wie es Vertrag 6.1, Schritt 4 sagt, pinnt dann den Schlüssel und macht seine erste signierte Anfrage an Keel.

Server, auf denen das Smartphone nur **Operator** ist, können nicht delegiert werden (Keel lehnt ab): Das Smartphone führt sie als solche auf, und der Computer zeigt sie als „abrir no telemóvel para autorizar“ (zum Autorisieren auf dem Smartphone öffnen); der Computer kann sie auch selbst mit einem Code aus Keel koppeln (Abschnitt 1.1 des Vertrags, „Adicionar com código“). Das Smartphone zeigt eine Liste aller Zustellungen und ihres Zustands. Ein Server, der später auf dem Smartphone gekoppelt wird, wird bei der nächsten Synchronisierung auf dieselbe Weise zugestellt.

Grenzen: Nachrichten verfallen nach **10 Minuten**; Body höchstens **64 KiB**; höchstens 16 wartende Nachrichten pro Postfach; ein Absender darf 30 Nachrichten pro Stunde ablegen; `GET /mailbox` 120-mal pro Minute pro Gerät. xdc-api sieht nur Chiffretext, den es nicht öffnen kann (es sieht `s` nie).

## 9. Missbrauchsgrenzen und Protokollierung

- Pro IP: Start und Callback der Anmeldung 30 pro 15 Minuten, Exchange 20 pro 15 Minuten, signierte Anfragen 600 pro Minute.
- Pro Konto: höchstens 20 Geräte, 3 gleichzeitig ausstehend (ausstehende Geräte verfallen nach 24 Stunden), eine offene Verknüpfung pro ausstehendem Gerät.
- In der App: Ein Tresor hält höchstens 20 Geräte und 256 Server; ein `409 version_conflict` wird 3-mal wiederholt; E-Mail bis 254 und Passwort bis 1024 Zeichen.
- Zeiten in der App: Das neue Gerät und das genehmigende Gerät fragen die Verknüpfung alle 2 Sekunden ab; die Kontoansicht aktualisiert offene Anfragen alle 10 Sekunden; ein Smartphone synchronisiert beim Start, nach jeder Änderung und jede Minute; ein Computer synchronisiert beim Start und nach Änderungen und prüft sein Postfach alle 10 Sekunden (alle 3 Sekunden, solange sein QR-Code für die Übergabe auf dem Bildschirm ist). Push-Benachrichtigungen gibt es noch nicht.
- Audit-Log (`vigil_audit`): Anmeldung, Gerät hinzugefügt, genehmigt, abgelehnt, widerrufen, abgemeldet, Tresor geschrieben, Wechsel, Zurücksetzen, Konto gelöscht, Nachricht im Postfach abgelegt. Jede Zeile enthält Konto, Gerät, Ereignis, Zeit und ein HMAC der IP-Adresse. Chiffretext, Schlüssel, Verpackungen, Nonces, Codes und Signaturen werden nie protokolliert.

## 10. Testvektoren

`core/tests/vectors/account-v1.json` wird von `tools/gen_account_vectors.py` (Python + `cryptography`) erzeugt. Der Rust-Kern reproduziert jeden Wert; xdc-api hält eine identische Kopie (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) und reproduziert die Werte, die es prüft: die Anfragenachricht und ihre Signatur, die PKCE-Challenge, das Commitment der Verknüpfung, die Nachricht der Verpackungssignatur und ihre Signatur.

## 11. Konfiguration

Server: `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET`; für das X-Delta-Core-Konto `XDC_SITE_ENABLED=true` und `ConnectionStrings__Default`. Migrationen: `dotnet Xdc.Api.dll migrate vigil`.

App: keine. Die App 0.2.0 verbindet sich nicht mit dem Kontoserver. Im früheren Design nutzte die App `https://api.xdeltacore.com` (überschreibbar durch ein `--dart-define=VIGIL_ACCOUNT_URL=...` beim Build, nur in Debug-Builds).

## 12. Nicht in v1

Abgesehen davon, dass die App das Konto nicht mehr enthält, hat das Design Folgendes ausgelassen:

- iOS nutzt vorerst dieselbe Loopback-Anmeldung; ASWebAuthenticationSession mit `vigil://account` ist geplant und wird vom Backend bereits akzeptiert.
- Push-Benachrichtigungen für Verknüpfungsanfragen und Nachrichten im Postfach (die App fragt ab, solange sie offen ist).
- Eine Anmeldung mit Google und eine mit dem X-Delta-Core-Konto mit einem einzigen Vigil-Konto zu verknüpfen.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
