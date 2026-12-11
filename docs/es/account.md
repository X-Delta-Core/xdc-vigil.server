<p align="right">
<a href="../account.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/account.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/account.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/account.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/account.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-account-es.svg" width="100%" alt="XDC Vigil · Cuenta — todos los dispositivos, una sola lista. Cuenta opcional: lista de servidores cifrada, aprobación de dispositivos, entrega al ordenador."/>

# Cuenta Vigil (especificación, no está en la app)

> **Estado: no forma parte de la app.** Esta es la especificación del módulo del lado del servidor (`Xdc.Modules.Vigil` en xdc-api) que la app actual no usa desde la 0.2.0. La app no tiene cuenta: nada en ella inicia sesión, sincroniza una lista de servidores ni usa el buzón de la cuenta. El código de la cuenta se eliminó de la app y del núcleo Rust. El diseño se conserva como referencia del módulo del servidor y de sus vectores de prueba, y por si algún día vuelve.
>
> Lo que la sustituyó es el enlace directo entre móvil y ordenador ("Ligar telemóvel" en el ordenador, "Computadores" en el móvil): sin cuenta y sin relay, sin nada guardado en los servidores de X Delta Core. Consulta [Flujos en el README de la app](../../app/README.md#flows). Todo lo que sigue describe el diseño y el módulo del servidor, no el comportamiento actual de la app.

<img src="../assets/v1/flow-account-es.svg" width="100%" alt="Cuenta Vigil: inicia sesión con Google o con la cuenta X Delta Core, el nuevo dispositivo espera, las dos pantallas muestran los mismos 6 dígitos y un dispositivo de confianza lo aprueba, la lista de servidores sigue cifrada y el móvil entrega servidores al ordenador a través del buzón de la cuenta."/>

La cuenta Vigil se diseñó como **opcional**: sincronizaría la lista de servidores entre los propios dispositivos del usuario y permitiría que el móvil entregara un servidor al ordenador sin estar en la misma red. La app funciona por completo sin ella y, desde la 0.2.0, ni siquiera la incluye.

El backend es el módulo `vigil` de xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), que sigue en xdc-api (se activa con `VIGIL_ENABLED`). El cliente eran `account.rs` (peticiones y el cliente de la cuenta), `vault.rs` (criptografía de la bóveda) y `link.rs` (añadir un dispositivo) en el núcleo Rust; estos archivos ya no existen en `core/src`. Lo único que queda del lado del cliente son los vectores de prueba y su generador (sección 10).

## 1. Reglas

1. **La cuenta nunca da acceso a ningún servidor.** Un servidor solo se sigue añadiendo con un código de Keel (leído como código QR por un móvil, o pegado en un ordenador, sección 1.1 del contrato) y un administrador que aprueba el código de 6 dígitos en Keel (`vigil-pairing.md` en [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), en inglés), o delegado a un ordenador por un móvil que tiene allí el rol de Administrador. Cada dispositivo mantiene su propia clave Ed25519 de Keel. Las claves de Keel nunca se sincronizan ni se envían a xdc-api.
2. **Conocimiento cero.** xdc-api guarda la lista de servidores solo como texto cifrado con una clave de bóveda que nunca ve.
3. **Ningún bearer token de larga duración.** Después del inicio de sesión, cada petición a la cuenta va firmada por la propia clave de cuenta del dispositivo.
4. **Perder todos los dispositivos hace perder la bóveda.** La recuperación sin ningún dispositivo crea una bóveda nueva y vacía. La app lo dice antes de hacerlo.

Lo que xdc-api puede ver: que existe una cuenta para una cuenta de Google o de X Delta Core (guardada solo como un HMAC del proveedor y del sujeto), las claves públicas, nombres y plataformas de los dispositivos, cuándo se vieron por última vez, el tamaño y la versión del texto cifrado de la bóveda, y el tamaño y la hora de los mensajes del buzón. No puede ver nombres, URL ni claves de servidores, ni nada de lo que hay dentro de la bóveda o de una entrega.

Lo que puede hacer un xdc-api malicioso o comprometido: negarse a dar servicio, borrar la bóveda o repetir una bóveda antigua (la app rechaza una versión o una época inferior a la más alta que ha visto desde que inició sesión). No puede leer la bóveda, añadir su propio dispositivo sin que una persona compare 6 dígitos en dos pantallas, ni dar a ningún dispositivo acceso a un servidor.

## 2. Claves en cada dispositivo

| Clave | Algoritmo | Para qué sirve | Almacenamiento |
|---|---|---|---|
| Clave de dispositivo de Keel | Ed25519 | Firma las peticiones a Keel (contrato de emparejamiento). Sin cambios. | Almacén de claves de la plataforma |
| Clave de cuenta | Ed25519 | Firma cada petición a la cuenta. Separada de la clave de Keel, para que xdc-api no pueda relacionar un dispositivo con sus servidores Keel. | Almacén de claves de la plataforma |
| Clave de caja | X25519 | Recibe la clave de bóveda. | Almacén de claves de la plataforma |
| Clave de bóveda | 32 bytes aleatorios | Cifra la lista de servidores. La misma en todos los dispositivos de confianza. | Almacén de claves de la plataforma |

Todas las semillas se generan en el núcleo Rust a partir del CSPRNG del sistema operativo y se pasan a Dart para que `flutter_secure_storage` las selle (Keychain, Android Keystore, DPAPI). La semilla del dispositivo de Keel solo se desella durante una llamada. Las claves de la cuenta y la clave de bóveda se quedan en la memoria de la app mientras el usuario tiene la sesión iniciada, y se descartan al cerrar sesión.

## 3. Inicio de sesión

Dos proveedores: **Google** (navegador del sistema, sección 3.1) y la **cuenta X Delta Core** (`xdc`, correo electrónico y contraseña, sección 3.2). `GET /auth/providers` enumera los que están configurados.

### 3.1 Google (navegador del sistema, PKCE)

La app nunca ve una contraseña ni un token de Google. Usa Google a través de xdc-api en el **navegador del sistema** con un par PKCE propio de la app, como en RFC 8252:

1. La app crea `verifier` (32 bytes aleatorios, base64url) y `challenge = base64url(SHA-256(verifier))`. Inicia un listener loopback de un solo uso en `http://127.0.0.1:<random port>/vigil-account` (RFC 8252, sección 7.3).
2. Abre `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` en el navegador del sistema.
3. xdc-api ejecuta el propio flujo OAuth de Google (su propio state, cookie de vinculación, PKCE y nonce, scope `openid`) con el cliente **Vigil** dedicado `VIGIL_GOOGLE_CLIENT_ID`. URI de redirección: `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. Si todo va bien, xdc-api encuentra o crea la cuenta para `(provider, sub)` y redirige a `<return>?code=<64 hex>` (o `?error=sign_in_failed`). El código es válido durante 60 segundos y una sola vez.
5. La app llama a `POST /api/vigil/auth/exchange`, **firmado con su nueva clave de cuenta** (sección 4, `X-Vigil-Device` = la clave pública de la cuenta), con el cuerpo:

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

xdc-api comprueba el código, `SHA-256(verifier)` con el challenge guardado, que `sign_key` es igual a la cabecera y verifica la firma, y que las dos claves son válidas (punto Ed25519 que no es de orden pequeño, clave X25519 que no es toda ceros). Responde:

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- El **primer** dispositivo de una cuenta, o el primero después de que se quitaran todos los dispositivos de confianza, es `trusted` y crea una bóveda nueva (sección 6). Si existía una bóveda antigua sin ningún dispositivo de confianza, xdc-api la borra primero.
- Cualquier otro dispositivo queda `pending` hasta que un dispositivo de confianza lo apruebe (sección 7).

Valores de `return` aceptados: `http://127.0.0.1:<1024..65535>/vigil-account` y `vigil://account`.

### 3.2 Cuenta X Delta Core (correo electrónico y contraseña)

`POST /api/vigil/auth/password`, firmado como `/auth/exchange`, cuerpo `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. xdc-api ejecuta las propias comprobaciones de inicio de sesión del sitio (hash de la contraseña, límites por IP y por correo electrónico, cuentas desactivadas, y el código de 6 dígitos cuando la cuenta tiene verificación en dos pasos) y responde como `/auth/exchange`. Errores: `401 invalid_credentials` (el mismo para un correo electrónico desconocido, una contraseña incorrecta o una cuenta desactivada), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. La contraseña solo va a xdc-api por TLS y ni la app ni el módulo la guardan ni la registran.

Las cuentas son distintas por proveedor: una cuenta de Google y una cuenta X Delta Core son dos cuentas Vigil, aunque tengan el mismo correo electrónico. El módulo Vigil no guarda ningún correo electrónico ni nombre para la cuenta, solo un HMAC de `(provider, subject)`.

## 4. Peticiones firmadas a la cuenta

Cada petición después del inicio de sesión lleva:

| Cabecera | Valor |
|---|---|
| `X-Vigil-Device` | id del dispositivo de la cuenta (`ad_…`); para `/auth/exchange`, la clave pública de la cuenta |
| `X-Vigil-Time` | Segundos Unix |
| `X-Vigil-Nonce` | 16 bytes aleatorios, base64url |
| `X-Vigil-Signature` | Firma Ed25519, base64url |

Mensaje firmado (el formato de las peticiones a Keel con su propia etiqueta, para que una firma de uno nunca se pueda usar en el otro):

```
"XDC-VIGIL-ACCOUNT-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

xdc-api rechaza la petición (`401 invalid_signature`) si el reloj difiere en más de 60 segundos, si ese dispositivo usó el nonce en los últimos 10 minutos, si el dispositivo es desconocido o si la firma falla. Las firmas se comprueban con verificación estricta. base64url va siempre sin relleno.

## 5. Endpoints

Los errores son `{"error": "<code>", "reference": "<request id>"}`. Los cuerpos son JSON salvo que se indique otra cosa. Los cuerpos de las peticiones están limitados a 256 KiB (buzón: 64 KiB).

| Método y ruta | Quién | Qué hace |
|---|---|---|
| `GET /auth/providers` | cualquiera | `{"providers": ["google", "xdc"]}` (solo los configurados). |
| `GET /auth/{p}/start` | cualquiera | Sección 3. |
| `GET /auth/{p}/callback` | proveedor | Sección 3. |
| `POST /auth/exchange` | dispositivo nuevo | Sección 3.1. |
| `POST /auth/password` | dispositivo nuevo | Sección 3.2. |
| `GET /account` | cualquier dispositivo | Este dispositivo, todos los dispositivos (`id, name, platform, state, sign_key, box_key, created, last_seen`) y `vault: {version, epoch, updated}`. |
| `POST /account/reset` | cualquier dispositivo | Cuerpo `{"confirm": "reset"}`. Recuperación: borra la bóveda, todos los demás dispositivos, las vinculaciones y los buzones; este dispositivo pasa a ser el único de confianza, con una época nueva. |
| `DELETE /account` | de confianza | Borra la cuenta y todo lo que contiene. |
| `DELETE /devices/self` | cualquier dispositivo | Este dispositivo sale de la cuenta. |
| `DELETE /devices/{id}` | de confianza | Revoca otro dispositivo y rota la clave de bóveda (sección 6.3). |
| `GET /vault` | de confianza | `{"version", "epoch", "blob", "wrap"}`: el texto cifrado y el registro de envoltura de este dispositivo para la época actual (o `null`). |
| `PUT /vault` | de confianza | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. Si no, `409 version_conflict`: la app vuelve a leer, combina y lo intenta de nuevo. |
| `POST /link` | pendiente | Sección 7. |
| `GET /link` | pendiente | Sección 7. |
| `POST /link/reveal` | pendiente | Sección 7. |
| `GET /links` | de confianza | Solicitudes de vinculación abiertas. |
| `POST /links/{id}/answer` | de confianza | Sección 7. |
| `GET /links/{id}` | de confianza | Sección 7. |
| `POST /links/{id}/approve` | de confianza | Sección 7. |
| `POST /links/{id}/reject` | de confianza | Sección 7. |
| `POST /mailbox/{device}` | de confianza | Sección 8. |
| `GET /mailbox` | de confianza | Sección 8. |

Todas las rutas están bajo `/api/vigil`. Un dispositivo `pending` recibe `403 device_pending` en todo lo marcado como de confianza.

## 6. Bóveda

### 6.1 Contenido

El texto en claro es JSON:

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` es la lista de dispositivos de confianza tal como la acordaron los propios dispositivos, dentro de la bóveda autenticada. Un dispositivo solo envuelve la clave de bóveda para claves de esta lista, así que xdc-api no puede colar una clave.
- `handoff_key` es la clave pública de dispositivo de **Keel** del dispositivo, que solo se usa para encontrar el buzón de un ordenador a partir de su código QR de entrega (sección 8). Cada dispositivo escribe su propia entrada en cuanto es de confianza. Nunca se envía a xdc-api en claro.
- `servers[].devices` enumera los dispositivos de la cuenta que tienen su propio emparejamiento con Keel para ese servidor, y `admins` aquellos cuyo emparejamiento es de Administrador (solo ellos pueden delegarlo a un ordenador). Un servidor desaparece de la bóveda cuando ya no lo tiene ningún dispositivo. Los demás dispositivos lo muestran en **En otros dispositivos**, sin acceso: un móvil lo empareja leyendo el código QR de Keel; un ordenador lo recibe de un móvil que es Administrador en él (sección 8.2), o lo empareja con un código de Keel (sección 1.1 del contrato).
- Nunca se escribe en la bóveda ninguna clave de dispositivo de Keel, id de dispositivo en Keel, rol ni firma.

### 6.2 Cifrado

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Incluir la versión en el AAD significa que xdc-api no puede presentar un blob antiguo como una versión más reciente; la app también recuerda la versión más alta que ha aceptado y rechaza cualquier cosa inferior. Los blobs tienen como máximo 128 KiB.

La clave de bóveda se envuelve para la clave de caja de cada dispositivo de confianza:

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Cada registro de envoltura va firmado por el dispositivo de confianza que lo hizo, y xdc-api y el destinatario comprueban esa firma:

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

El destinatario solo acepta una envoltura de un dispositivo que está en su propia lista de dispositivos de la bóveda (o, al unirse, del dispositivo que lo aprueba y con el que comparó los códigos).

### 6.3 Rotación

Revocar un dispositivo (`DELETE /devices/{id}`) lleva una nueva clave de bóveda en la misma petición: cuerpo `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` con una envoltura para cada dispositivo de confianza que queda. xdc-api lo aplica en una sola transacción y lo rechaza (`409`) salvo que las envolturas cubran exactamente los dispositivos de confianza que quedan. El dispositivo revocado conocía la clave antigua, así que todo lo que se escribe después va con la nueva. Un dispositivo que cierra su propia sesión (`DELETE /devices/self`) no provoca rotación; la provoca la siguiente revocación.

## 7. Añadir un dispositivo

Un dispositivo nuevo inicia sesión y queda `pending`. Un dispositivo de confianza tiene que aprobarlo, después de que el usuario compruebe que las dos pantallas muestran los mismos 6 dígitos. El intercambio es una comparación numérica de compromiso y revelación (commit-then-reveal), así que xdc-api en medio no puede elegir claves que produzcan un código coincidente (tendría que adivinarlo, 1 entre un millón por intento):

1. El **dispositivo nuevo** elige `r_new` (16 bytes aleatorios) y envía `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Respuesta: `{"link": "al_<24 hex>", "expires"}` (10 minutos).
2. El **dispositivo de confianza** enumera `GET /links`, el usuario abre la solicitud, el dispositivo elige `r_old` (16 bytes) y envía `POST /links/{id}/answer {"rand": r_old}`.
3. El **dispositivo nuevo** consulta `GET /link` hasta recibir el dispositivo que aprueba (`id, sign_key, box_key, name, platform`) y `rand`, y después envía `POST /link/reveal {"reveal": r_new}`. xdc-api lo comprueba con el compromiso.
4. **Los dos** calculan y muestran

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   El dispositivo de confianza comprueba por sí mismo la revelación con el compromiso antes de mostrar nada.
5. Si los códigos coinciden, el usuario toca **Aprobar** en el dispositivo de confianza. Este añade el dispositivo nuevo a la lista de dispositivos de la bóveda, escribe la bóveda y una envoltura firmada para la nueva clave de caja: `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. El dispositivo pasa a `trusted`. **Rechazar** borra la solicitud. El dispositivo nuevo la muestra como rechazada o caducada y ofrece cerrar sesión o empezar de cero (sección 1, regla 4); volver a abrir la pantalla de la cuenta inicia una solicitud nueva.
6. El dispositivo nuevo lee `GET /vault`, comprueba que la envoltura está firmada por el dispositivo que aprueba con el que comparó los códigos, y desenvuelve la clave de bóveda.

## 8. Buzón de entrega

La sección 6.1 del contrato `vigil-pairing.md` no cambia: el ordenador muestra su código QR `vigil://delegate`, el móvil delega en Keel y sella el paquete con el secreto `s` de ese código QR. El buzón solo cambia cómo viajan los bytes sellados cuando los dos dispositivos son de confianza en la misma cuenta:

1. El móvil busca en su bóveda un dispositivo cuyo `handoff_key` sea igual a la `k` del código QR. Si lo hay, envía los bytes sellados (exactamente lo que enviaría con POST a `http://<h>/vigil/handoff`) con `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Si no, usa la red local como antes. Si el buzón falla, vuelve a la red local.
2. El ordenador, mientras su código QR está en pantalla, consulta `GET /mailbox` cada 3 segundos. xdc-api devuelve `{"messages": [{"id", "from", "created", "body"}]}` y los **borra** en la misma transacción. El ordenador abre cada cuerpo con el secreto que solo conocen él y el móvil, comprueba cada `keel_sig` exactamente como en la red local, y después fija la clave y hace su primera petición firmada a Keel.

### 8.2 Entrega automática a un ordenador de la cuenta

Cuando el usuario inicia sesión en un ordenador con la misma cuenta y lo aprueba en el móvil (sección 7, 6 dígitos en las dos pantallas), el móvil le entrega sus servidores sin código QR y sin red compartida:

1. El ordenador, en cuanto es de confianza, escribe su propia entrada en la bóveda con `handoff_key` = su clave pública de dispositivo de Keel.
2. El móvil, mientras la app está abierta (después de cada sincronización, al menos una vez por minuto), mira cada ordenador de la bóveda que tiene un `handoff_key`. Para cada servidor en el que el móvil tiene un emparejamiento de **Administrador** y el ordenador todavía no está en `servers[].devices`, llama a `POST /api/vigil/v1/devices` de Keel con esa clave, ese nombre y esa plataforma (contrato 6.1, paso 2). Keel decide, como siempre; una delegación no se repite durante 15 minutos mientras el ordenador no la haya recogido.
3. En este flujo no hay secreto de código QR, así que el móvil sella el paquete (el mismo `{"v":1,"servers":[...]}` con `keel_sig`) con la **clave de caja** del ordenador, que conoce por la bóveda autenticada:

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. El móvil lo envía al buzón del ordenador. El ordenador consulta su buzón cada 10 segundos mientras la app está abierta, abre el paquete con su clave de caja y comprueba cada `keel_sig` exactamente como dice el contrato 6.1, paso 4, y después fija la clave y hace su primera petición firmada a Keel.

Los servidores en los que el móvil es solo **Operador** no se pueden delegar (Keel lo rechaza): el móvil los enumera como tales, y el ordenador los muestra como «abrir no telemóvel para autorizar» (abrir en el móvil para autorizar); el ordenador también puede emparejarlos por sí mismo con un código de Keel (sección 1.1 del contrato, «Adicionar com código»). El móvil muestra una lista de todas las entregas y su estado. Un servidor emparejado más tarde en el móvil se entrega de la misma forma en la siguiente sincronización.

Límites: los mensajes caducan a los **10 minutos**; cuerpo de como máximo **64 KiB**; como máximo 16 mensajes en espera por buzón; un remitente puede enviar 30 mensajes por hora; `GET /mailbox` 120 veces por minuto por dispositivo. xdc-api solo ve texto cifrado que no puede abrir (nunca ve `s`).

## 9. Límites contra el abuso y registro

- Por IP: inicio y callback del inicio de sesión, 30 cada 15 minutos; intercambio, 20 cada 15 minutos; peticiones firmadas, 600 por minuto.
- Por cuenta: como máximo 20 dispositivos, 3 pendientes a la vez (los dispositivos pendientes caducan a las 24 horas), una vinculación abierta por dispositivo pendiente.
- En la app: una bóveda contiene como máximo 20 dispositivos y 256 servidores; un `409 version_conflict` se reintenta 3 veces; correo electrónico de hasta 254 caracteres y contraseña de hasta 1024.
- Tiempos de la app: el dispositivo nuevo y el que aprueba consultan la vinculación cada 2 segundos; la pantalla de la cuenta actualiza las solicitudes abiertas cada 10 segundos; un móvil sincroniza al arrancar, después de cualquier cambio y cada minuto; un ordenador sincroniza al arrancar y después de los cambios, y consulta su buzón cada 10 segundos (cada 3 segundos mientras su código QR de entrega está en pantalla). Todavía no hay notificaciones push.
- Registro de auditoría (`vigil_audit`): inicio de sesión, dispositivo añadido, aprobado, rechazado, revocado, sesión cerrada, bóveda escrita, rotación, restablecimiento, cuenta borrada, mensaje enviado al buzón. Cada fila tiene la cuenta, el dispositivo, el evento, la hora y un HMAC de la dirección IP. Nunca se registran textos cifrados, claves, envolturas, nonces, códigos ni firmas.

## 10. Vectores de prueba

`core/tests/vectors/account-v1.json` lo genera `tools/gen_account_vectors.py` (Python + `cryptography`). El núcleo Rust reproduce cada valor; xdc-api mantiene una copia idéntica (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) y reproduce los que verifica: el mensaje y la firma de la petición, el challenge PKCE, el compromiso de la vinculación, y el mensaje y la firma de la firma de envoltura.

## 11. Configuración

Servidor: `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET`; para la cuenta X Delta Core, `XDC_SITE_ENABLED=true` y `ConnectionStrings__Default`. Migraciones: `dotnet Xdc.Api.dll migrate vigil`.

App: ninguna. La app 0.2.0 no se conecta al servidor de la cuenta. En el diseño anterior la app usaba `https://api.xdeltacore.com` (sustituible con `--dart-define=VIGIL_ACCOUNT_URL=...` en tiempo de compilación, solo en las compilaciones de depuración).

## 12. Fuera de v1

Además de que la app ya no incluye la cuenta, el diseño dejó fuera:

- iOS usa por ahora el mismo inicio de sesión por loopback; ASWebAuthenticationSession con `vigil://account` está previsto y el backend ya lo acepta.
- Notificaciones push para las solicitudes de vinculación y los mensajes del buzón (la app consulta periódicamente mientras está abierta).
- Vincular un inicio de sesión de Google y uno de X Delta Core a una misma cuenta Vigil.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
