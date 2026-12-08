<p align="right">
<a href="../architecture.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/architecture.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/architecture.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/architecture.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/architecture.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-architecture-es.svg" width="100%" alt="XDC Vigil · Arquitectura — cómo está construido. Interfaz Flutter, un núcleo Rust compartido, capas nativas y el modelo de amenazas."/>

# Vigil · Arquitectura

Este documento describe cómo está construido Vigil y por qué. Lo que Vigil tiene que hacer está en los [requisitos de producto](prd.md); el lenguaje visual está en el [design system](design-system.md). El contrato de comunicación con [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) es [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (protocolo v1, en inglés) y es el que manda: donde este documento y el contrato difieren, gana el contrato.

<a name="overview"></a>
## Visión general

<img src="../assets/v1/arch-overview-es.svg" width="100%" alt="Arquitectura de Vigil: en cada dispositivo, capas nativas alojan una interfaz Flutter que llama a un núcleo Rust compartido (criptografía, emparejamiento, peticiones firmadas, entrega) a través de flutter_rust_bridge, con las claves selladas por el almacén de claves de la plataforma; en el servidor, el módulo Vigil de XDC Keel responde a las peticiones firmadas."/>

Tres capas en cada dispositivo:

1. **Una interfaz Flutter (Dart)** dibuja cada pantalla una sola vez para todas las plataformas. Hoy (0.1.0) tiene la lista de servidores con anillos y fotos de las máquinas, la página del servidor, el lector de QR y el asistente de emparejamiento, las dos pantallas de entrega al ordenador (el código QR del ordenador y el paso de delegación del móvil), la pantalla **Adicionar com código** del ordenador, la pantalla opcional de la **cuenta Vigil** (inicio de sesión, aprobación de dispositivos, entregas a los ordenadores) y el aviso de actualización. El cajón de la flota, la ventana de análisis y las pestañas del móvil están previstos.
2. **Un núcleo Rust compartido, `vigil-core`,** contiene todo lo que decide si Vigil confía en un servidor o en una actualización: la lectura del QR, la transcripción y el código del emparejamiento, la verificación de la firma de Keel, las claves del dispositivo, las peticiones firmadas, la entrega al ordenador, la cuenta Vigil (peticiones firmadas a la cuenta, la bóveda cifrada, la vinculación de dispositivos con 6 dígitos), la verificación de las actualizaciones y el cliente HTTP. La interfaz lo llama a través de **flutter_rust_bridge**. La interfaz nunca toma una decisión de confianza.
3. **Capas nativas finas** hacen lo que Flutter no puede: el panel del notch de macOS (Swift, `NSPanel`) y el icono del área de notificación de Windows. Las dos existen en `native/` pero todavía no están conectadas a los runners de la app (consulta `native/README.md`). Al almacén de claves se llega a través del plugin `flutter_secure_storage`; la petición de biometría está prevista.

En el servidor, el **módulo Vigil de XDC Keel** responde al emparejamiento y a la API de dispositivos bajo `/api/vigil/`, mantiene la lista de dispositivos y sus roles, comprueba cada firma y escribe el registro de auditoría. En el protocolo v1, el dispositivo habla directamente con la URL del panel, por HTTPS (o HTTP sin cifrar para un panel en una red privada, consulta Transporte); todavía no hay relay ni push.

<a name="repository-layout"></a>
## Estructura del repositorio

| Ruta | Qué es |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Módulos: `qr` (lectura estricta de `vigil://pair`), `pairing` (transcripción, código de 6 dígitos, solicitud y estado), `keys` (claves Ed25519 del dispositivo y de Keel), `signing` (mensaje de la petición firmada), `nonce` (nonces de un solo uso), `time` (reloj y desviación), `client` (cliente de Keel sobre un trait `Transport`), `handoff` (entrega por delegación al ordenador), `account` (cliente de la cuenta Vigil y peticiones firmadas a la cuenta), `vault` (cifrado de la bóveda y envolturas de la clave), `link` (añadir un dispositivo: compromiso y código de 6 dígitos), `update` (manifiesto de actualización firmado), `model` (tipos de la API, incluido `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, que comprueba el núcleo con `vectors/vigil-v1.json`, los vectores de verificación cruzada compartidos con Keel. Los tests unitarios están junto al código en `core/src` |
| `app/` | La app Flutter (Dart); `app/lib/account/` es la cuenta Vigil (inicio de sesión, sincronización, entrega automática); `app/lib/update/` es el actualizador; `app/assets/servers/` contiene las fotos de las máquinas y sus créditos |
| `app/rust/` | `vigil_bridge`, el crate de flutter_rust_bridge: envoltorios finos, todas las comprobaciones se quedan en `vigil-core` |
| `app/rust_builder/` | Cargokit, generado por flutter_rust_bridge 2.11.1: compila el crate de Rust dentro de la compilación Flutter de cada plataforma |
| `native/` | Código de plataforma fuera de Flutter: el panel del notch de macOS y el icono del área de notificación de Windows |
| `tools/` | `vigil_ref.py`, una implementación de referencia independiente del protocolo en Python; `gen_vectors.py`, `gen_update_vector.py` y `gen_account_vectors.py`, que producen los vectores de verificación cruzada; `server_photos.py`, que prepara las fotos de las máquinas |
| `scripts/` | `sign.py` (firmas de los archivos), `release.py` (clave de publicación, manifiesto de actualización) y los scripts de codegen |
| `.github/` | `workflows/`: núcleo Rust, app Flutter (tests y compilaciones de depuración para Windows, Android, iOS y macOS), firmas de los archivos y vectores de verificación cruzada, y el workflow de publicación |

<a name="why-flutter-and-a-rust-core"></a>
### Por qué Flutter y un núcleo Rust

- **Una sola interfaz** para macOS, Windows, Android e iOS mantiene las cuatro apps idénticas en comportamiento y aspecto, algo importante para un producto cuya promesa principal es "la misma vista en todas partes".
- **Un solo núcleo de seguridad.** La lógica de confianza se escribe una vez, en un lenguaje con seguridad de memoria y sin `unsafe`, se prueba una vez y se verifica de forma cruzada con una implementación independiente. Cuatro implementaciones separadas del protocolo de emparejamiento serían cuatro oportunidades de equivocarse.
- **Nativo donde importa.** La franja del notch tiene que quedar exactamente sobre el alojamiento de la cámara, por encima de la barra de menús, y costar casi nada en reposo. Eso necesita AppKit, así que es nativa.

<a name="desktop-shells"></a>
## Capas del ordenador

Las dos capas están escritas pero todavía no están conectadas a los runners de Flutter, así que no se ejecutan en las compilaciones de hoy (`native/README.md` enumera los pasos).

<a name="macos-the-notch-panel"></a>
### macOS: el panel del notch

Hoy (`native/macos/NotchPanel.swift`):

- Un `NSPanel` sin bordes y que no se activa, un nivel por encima del menú principal, en todos los Spaces, que nunca quita el foco a la app que está delante.
- Colocado a partir de la geometría del notch de la pantalla (`NSScreen.auxiliaryTopLeftArea` y `auxiliaryTopRightArea`) para que la franja negra prolongue el notch físico hacia los dos lados. En pantallas sin notch se convierte en una cápsula negra de 260 por 32 px, centrada cerca de la parte superior.
- Alimentado por la app Flutter en el canal `xdc.vigil/notch` (`update` con un nombre, un estado y un tipo de máquina por máquina, `hide`, `show`), con un máximo de 16 máquinas. Cada máquina es una pequeña foto redonda de su tipo con un anillo del color de su estado, y muestra su nombre como tooltip. Un clic envía `open` de vuelta a Flutter.
- Un símbolo crítico late, salvo que esté activado *Reducir movimiento* en el sistema.

Previsto: la leyenda al pasar el ratón, el clic derecho para Ajustes, el elemento de la barra de menús, y detener toda animación cuando no hay nada crítico para que el coste en reposo siga siendo casi nulo.

<a name="windows-tray-icon"></a>
### Windows: icono del área de notificación

Hoy (`native/windows/vigil_tray.cpp`): un icono en el área de notificación cuyo tooltip fija la app Flutter en el canal `xdc.vigil/tray`; cuando empieza una alerta, muestra una notificación genérica del sistema sin nombre de servidor ni detalles; hacer clic en el icono trae al frente la ventana principal y envía `open` a Flutter.

Previsto: la cápsula siempre visible en la parte superior de la pantalla con los mismos símbolos, leyenda y cajón, un panel desplegable, el atajo global `Ctrl+Alt+V` y confirmaciones a través de Windows Hello.

<a name="android-and-ios"></a>
### Android e iOS

La app Flutter es toda la app; iOS necesita la versión 15.5 o posterior (la exige el lector de QR). En Android, `FLAG_SECURE` se aplica a toda la ventana de la app, así que ninguna pantalla se puede capturar ni mostrar en el selector de apps. Previsto: la petición de biometría (`BiometricPrompt`, LocalAuthentication) y widgets de solo lectura en la pantalla de inicio.

<a name="pairing-and-delegation"></a>
## Emparejamiento y delegación

```
 Keel (server)                                   Phone (vigil-core)
 ─────────────                                   ──────────────────
 admin: password + 2FA, role
 POST /api/vigil/pair/offer
 QR  vigil://pair?v=1&u&t&k    ───────────────►  parse QR strictly, pin k (Keel key)
                                                 generate Ed25519 device key
                               ◄───────────────  POST {u}/api/vigil/pair/claim
                                                 {v, token, device_key, name, platform, nonce}
 mark token used
 transcript = SHA-256("XDC-VIGIL-PAIR-v1" ‖ t ‖ k ‖ device_key ‖ nonce)
 sas = first 4 bytes mod 1 000 000
 {request, sas, keel_sig}      ───────────────►  recompute transcript and sas
                                                 verify keel_sig with k (strict), else abort
 admin compares sas, Approve                     show sas
                               ◄───────────────  POST pair/status (signed), every 2 s, up to 5 min
 {state: approved, device, server, role} ─────►  store binding: u, k, device id, role
```

Detalles que el núcleo impone (también enumerados en las notas de interoperabilidad compartidas con Keel):

- base64url va sin relleno en los dos sentidos; el relleno y cualquier otra entrada no canónica se rechazan.
- La transcripción usa los bytes en bruto decodificados (16 + 32 + 32 + 16), con la etiqueta ASCII y sin separador.
- El `sas` de Keel tiene que ser igual al recalculado (comparación en tiempo constante) y `keel_sig` se comprueba con verificación Ed25519 estricta; las claves débiles se rechazan.
- El lector de QR acepta cada parámetro exactamente una vez, nada desconocido, longitudes exactas y una URL del panel sin credenciales, query ni fragmento. La URL tiene que ser `https`, salvo en una red privada: se acepta `http` sin cifrar para direcciones IP privadas (RFC 1918, link-local, `100.64.0.0/10`, `fc00::/7`) y para nombres `.local`, `.lan`, `.internal` y `.home.arpa`, y la app muestra un aviso. Loopback solo se acepta en compilaciones de depuración.
- Cada petición posterior va a la `u` del código QR. La `server.url` devuelta en la aprobación se guarda solo para mostrarla.
- El `role` aprobado tiene que ser `operator` o `admin`; cualquier otra cosa se rechaza.

**Delegación al ordenador.** El ordenador muestra `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<LAN host:port>&s=<secret>` (`n` y `h` codificados en base64url). El móvil lo lee y llama a `POST /api/vigil/v1/devices` en cada servidor elegido (rol de administrador). Después envía un paquete sellado al ordenador por la red local: ChaCha20-Poly1305 con una clave derivada por HKDF-SHA256 del secreto `s` (info `XDC-VIGIL-HANDOFF-v1` seguida de la clave del ordenador) y la clave del ordenador como datos asociados. Solo quien vio la pantalla del ordenador conoce `s`, así que la red no puede leer ni falsificar el paquete. Cada servidor del paquete lleva `keel_sig`, la firma Ed25519 de Keel sobre `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. El móvil la comprueba con su propia clave fijada antes de enviar, y el ordenador la vuelve a comprobar al abrirlo, así que ni la red ni una app del móvil manipulada pueden apuntar el ordenador a otro servidor. El ordenador escucha como máximo 5 minutos, guarda las vinculaciones y después hace su primera petición firmada (`GET /api/vigil/v1/summary`) a cada servidor; una respuesta confirma que Keel aceptó su clave. Keel acepta como máximo 5 ordenadores por móvil. Esta es la sección 6.1 del contrato de emparejamiento. Cuando el móvil y el ordenador están en la misma cuenta Vigil, los mismos bytes sellados viajan por el buzón de la cuenta en lugar de la red local, y el móvil vuelve a la red local si el buzón falla (siguiente sección).

**Ordenador con un código («Adicionar com código», sección 1.1 del contrato).** Para un ordenador sin móvil, el administrador crea en Keel una oferta para ordenador: válida durante 300 segundos, de un solo uso, sin imagen QR, solo el mismo texto `vigil://pair?v=1&u&t&k`. La app del ordenador (macOS, Windows, Linux) acepta solo ese texto, lo lee con el mismo lector estricto, fija `k` y hace la solicitud con la plataforma `windows`, `macos` o `linux`; Keel rechaza una plataforma de ordenador en una oferta para móvil y al revés. La transcripción, `keel_sig`, el código de 6 dígitos y la aprobación son los mismos que para un móvil. La app borra el código pegado después de la solicitud. Un ordenador emparejado así no puede delegar (`POST /api/vigil/v1/devices` sigue siendo solo para el móvil).

<a name="vigil-account"></a>
## Cuenta Vigil

La cuenta opcional se describe por completo en [account.md](account.md). En resumen:

- **Servidor:** el módulo `vigil` de xdc-api en `https://api.xdeltacore.com/api/vigil` (una compilación de depuración puede apuntar a otro sitio con `--dart-define=VIGIL_ACCOUNT_URL=...`; HTTP sin cifrar solo hacia loopback).
- **Inicio de sesión:** Google en el navegador del sistema con PKCE y una redirección loopback de un solo uso, o la cuenta X Delta Core (correo electrónico, contraseña, código de verificación en dos pasos cuando está activado). Ningún otro proveedor.
- **Claves:** cada dispositivo añade una clave de cuenta Ed25519 y una clave de caja X25519, separadas de su clave de Keel, para que el servidor de la cuenta no pueda relacionar un dispositivo con sus servidores Keel. Cada petición a la cuenta va firmada (`XDC-VIGIL-ACCOUNT-v1`), sin bearer token.
- **Bóveda:** la lista de servidores (id, nombre, URL, clave de Keel, tipo de máquina, qué dispositivos de la cuenta lo tienen y en cuáles es Administrador) se cifra con ChaCha20-Poly1305 con una clave de bóveda que solo tienen los dispositivos, envuelta para cada dispositivo de confianza y firmada por el dispositivo que la envolvió. La app rechaza una versión o una época inferior a la más alta que ha visto. Las claves de dispositivo de Keel, los ids de dispositivo y los roles nunca están en la bóveda.
- **Añadir un dispositivo:** compromiso y revelación (commit-then-reveal); las dos pantallas muestran un código de 6 dígitos; el usuario aprueba en un dispositivo de confianza.
- **Entrega automática:** un móvil, después de cada sincronización (al menos cada minuto mientras está abierto), delega cada servidor en el que es Administrador a cada ordenador de la cuenta que todavía no lo tiene, y sella el paquete con la clave de caja de ese ordenador a través del buzón de la cuenta. El ordenador comprueba cada `keel_sig` como en el contrato 6.1. Los servidores en los que el móvil es solo Operador aparecen en el ordenador como «abrir no telemóvel para autorizar».

<a name="signed-requests"></a>
## Peticiones firmadas

<img src="../assets/v1/arch-request-es.svg" width="100%" alt="Petición firmada: el mensaje XDC-VIGIL-REQ-v1, método, ruta, hora, nonce y el SHA-256 del cuerpo, firmado con la clave Ed25519 del dispositivo y enviado en cuatro cabeceras X-Vigil."/>

Cada llamada bajo `/api/vigil/v1/` (y `pair/status`) lleva cuatro cabeceras:

| Cabecera | Valor |
|---|---|
| `X-Vigil-Device` | Id del dispositivo (para `pair/status`: la clave pública del dispositivo, base64url) |
| `X-Vigil-Time` | Segundos Unix, en decimal |
| `X-Vigil-Nonce` | 16 bytes aleatorios, base64url, nunca reutilizado |
| `X-Vigil-Signature` | Firma Ed25519, base64url |

El mensaje firmado es:

```
"XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

- `PATH` es la ruta realmente pedida, incluido cualquier prefijo de la URL del panel del código QR, más `?query` cuando existe. Un cuerpo vacío se resume como el SHA-256 de cero bytes.
- Keel rechaza una petición cuyo reloj difiere en más de **60 s**, cuyo nonce se vio en los últimos **10 minutos**, que viene de un dispositivo revocado o que tiene una firma no válida, y registra el fallo.
- **Reloj.** El núcleo guarda una desviación aprendida de la cabecera `Date` del servidor, que solo se aplica cuando el reloj local está claramente mal (más de 20 s) y nunca en más de un día. Una `Date` falsificada solo puede hacer que fallen las propias peticiones del dispositivo; no puede hacer que Keel acepte nada.
- **Los nonces** vienen del generador aleatorio del sistema operativo, y una protección por proceso se niega a emitir el mismo nonce dos veces, así que un generador defectuoso falla de forma cerrada en lugar de producir peticiones que se puedan repetir.

<a name="transport"></a>
### Transporte

HTTPS, con HTTP sin cifrar solo para los paneles en red privada descritos arriba (loopback solo en compilaciones de depuración). Los certificados los valida rustls con su conjunto de raíces WebPKI (Mozilla) incluido, no con el almacén del sistema operativo. **No se siguen redirecciones**, respuestas limitadas a 1 MiB. Sin la feature `net`, el núcleo se compila como lógica pura y los tests se ejecutan sobre un transporte simulado.

<a name="device-api-used-v1"></a>
### API de dispositivos usada (v1)

| Llamada | Rol | Se usa para |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Anillos, símbolos del notch, página del servidor |
| `GET /api/vigil/v1/alerts` | operator | Lista de alertas y colores del notch |
| `POST /api/vigil/v1/dashboard` | operator | **Abrir Keel**: enlace de inicio de sesión de un solo uso, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | Estado y dirección del túnel |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Túnel temporal de acceso a Keel, `{"minutes": 5..120}` (Vigil pide 15) |
| `POST /api/vigil/v1/devices` | admin | Delegar un ordenador |
| `DELETE /api/vigil/v1/devices/self` | cualquiera | Desemparejar |

<a name="keys-and-keystores"></a>
## Claves y almacenes de claves

Cada dispositivo tiene una clave de identidad Ed25519. El protocolo v1 exige Ed25519, y no todos los almacenes de claves de hardware pueden guardar directamente una clave Ed25519 (el Secure Enclave solo firma con P-256; Android Keystore solo admite Ed25519 en dispositivos recientes). Por eso:

- La **semilla Ed25519 de 32 bytes la genera `vigil-core`** a partir del generador aleatorio del sistema operativo.
- La **sella el almacén de claves de la plataforma** y solo se guarda en esa forma sellada (el `SecureStore` de la app, sobre `flutter_secure_storage`).
- Se lee justo antes de una llamada al núcleo, se usa allí para firmar y **el núcleo la pone a cero cuando la llamada termina**. Nunca se registra, se envía ni se escribe en claro.

| Plataforma | Hoy (0.1.0) | Objetivo antes de la publicación |
|---|---|---|
| macOS, iOS | Elemento del Keychain, *solo este dispositivo*: nunca se sincroniza con iCloud, nunca se restaura en otro dispositivo | Además, protegido por un control de acceso respaldado por el Secure Enclave (biometría o código del dispositivo) |
| Android | Cifrado con una clave AES de Android Keystore (preferencias compartidas cifradas de `flutter_secure_storage`; respaldado por hardware donde el dispositivo lo ofrece) | Además, exige autenticación del usuario en la clave del Keystore, y pide StrongBox donde está disponible |
| Windows | DPAPI, vinculado al usuario con sesión iniciada | Además, detrás de Windows Hello |

"La clave privada nunca sale del dispositivo" se cumple estrictamente: la semilla solo existe en claro en la memoria, brevemente, en el dispositivo. "Nunca se exporta del hardware" se cumple para la clave de sellado, no para la propia semilla Ed25519. La semilla pasa por la capa Dart en su camino del almacén de claves al núcleo; mantenerla solo dentro del código nativo y de Rust es un paso de refuerzo que hay que dar antes de la publicación. Si el protocolo v2 admite claves de dispositivo P-256, el Secure Enclave y StrongBox podrán guardar directamente la clave de firma.

La propia clave de identidad de Keel (Ed25519) se fija a partir del código QR y se guarda junto a la vinculación del servidor.

<a name="data-on-the-device"></a>
## Datos en el dispositivo

| Se guarda hoy (cifrado en reposo) | Nunca se guarda |
|---|---|
| Vinculaciones de servidores: URL del panel, clave de Keel fijada, id del dispositivo, rol, nombre del servidor, el hardware de la máquina tal como lo informa Keel (`kind`, fabricante, modelo, proveedor) | Contraseñas y códigos 2FA |
| Con una cuenta Vigil: las claves de la cuenta (semilla de firma Ed25519, secreto de caja X25519), la identidad de la cuenta y la bóveda (clave de bóveda, contenido, versión, época), cada una sellada por el almacén de claves | La contraseña de Google o cualquier token de Google |
| La semilla sellada del dispositivo y la clave pública del dispositivo | Cookies de sesión de Keel o enlaces al panel después de usarlos |
| | Contenido de archivos, variables de entorno, credenciales de bases de datos |

Las fotos de las máquinas forman parte de la app (una por `kind`); no se hace ni se guarda ninguna foto de las máquinas del usuario. Previsto, y cifrado en el dispositivo de la misma forma: preferencias, una caché de métricas recientes para mostrar algo sin red, y el historial de la flota para la ventana de análisis. Sin una cuenta Vigil, no se envía nada a X Delta Core. Con una, el servidor de cuentas de X Delta Core recibe solo lo que enumera [account.md](account.md): claves públicas, nombres y plataformas de los dispositivos, la bóveda cifrada y mensajes cifrados del buzón, nunca nombres, direcciones ni claves de servidores en claro.

<a name="threat-model"></a>
## Modelo de amenazas

**Activos:** la clave del dispositivo (puede actuar sobre servidores), las vinculaciones de servidores, las métricas y el historial de accesos, y sobre todo los propios servidores.

**Anclas de confianza:** una persona con sesión iniciada en Keel como administrador, el código que se muestra en Keel (código QR o texto pegado), la clave de identidad de Keel, el almacén de claves del dispositivo y la clave de publicación de X Delta Core para las actualizaciones. El servidor de la cuenta Vigil **no** es un ancla de confianza para el acceso a los servidores.

| Amenaza | Mitigación |
|---|---|
| Alguien añade un servidor que no controla, o añade un dispositivo al servidor de otra persona | Solo leyendo el propio código QR de Keel; contraseña y 2FA en Keel; aprobación humana después de comparar un código de 6 dígitos; ningún camino manual |
| Un código QR fotografiado o filtrado se usa más tarde | Un solo uso, válido 120 s; el token se marca como usado en la primera solicitud pase lo que pase después; una solicitud no aprobada caduca a los 5 min |
| Intermediario durante el emparejamiento (Wi-Fi falsa, proxy que intercepta TLS) | La clave de Keel se fija a partir del código QR antes de cualquier tráfico; la respuesta a la solicitud tiene que estar firmada por esa clave sobre la transcripción; el código de 6 dígitos une las dos pantallas al mismo intercambio |
| Repetición de una petición capturada | Nonce de un solo uso, ventana de tiempo de 60 s, firma sobre método, ruta, hora, nonce y cuerpo |
| Un bearer token robado | No hay ninguno: cada petición la firma una clave que se queda en el dispositivo |
| Dispositivo perdido o robado | Clave sellada por el almacén de claves; revocación en Keel, efectiva al instante; revocar un móvil revoca los ordenadores que delegó. Previsto: bloqueo de la app con biometría o PIN |
| Una app o un proceso malicioso que lee la clave | Semilla sellada por el almacén de claves y presente en claro solo durante una llamada de firma; núcleo Rust sin `unsafe`; puesta a cero |
| Paquete de delegación leído o falsificado en la red local | AEAD con una clave derivada de un secreto que solo se muestra en la pantalla del ordenador, vinculada a la clave del ordenador |
| Un código de ordenador pegado que se filtra (chat, correo electrónico, captura de pantalla) | Un solo uso, válido 5 minutos; nadie entra sin que el administrador apruebe el código de 6 dígitos en Keel; la app lo borra después de la solicitud |
| Un servidor de cuentas comprometido o malicioso | Solo ve texto cifrado y claves públicas; no puede leer la bóveda, añadir su propio dispositivo sin que una persona compare 6 dígitos en dos pantallas (commit-then-reveal), repetir una bóveda más antigua (versión y época comprobadas) ni dar a ningún dispositivo acceso a un servidor. Puede negarse a dar servicio o borrar la bóveda |
| Alguien inicia sesión en la cuenta Vigil del usuario | Su dispositivo queda pendiente y no ve nada hasta que un dispositivo de confianza lo aprueba después de comparar el código de 6 dígitos; incluso entonces no tiene acceso a ningún servidor sin Keel |
| Entrega por el buzón de la cuenta leída o falsificada | Sellada con la clave de caja del ordenador, que el móvil toma de la bóveda autenticada; cada `keel_sig` se comprueba al abrirla; los mensajes se borran al leerse y caducan a los 10 minutos |
| Una app manipulada o recompilada | Archivos de código firmados (`XDC-SIG`, comprobado en la CI); compilaciones de publicación de Android firmadas con una única clave fija. El workflow de publicación también puede firmar los archivos de Windows (Authenticode) y firmar y notarizar la app de macOS (Developer ID) cuando se añadan esos certificados; el primer prototipo sale sin ellos |
| Una actualización maliciosa o repetida (descarga, mirror o red comprometidos) | Manifiesto firmado con la clave de publicación fijada en la app, con una etiqueta de dominio propia; solo una versión estrictamente más reciente; descargas solo desde las URL de las versiones de GitHub de este repositorio; tamaño y SHA-256 de cada archivo comprobados con el manifiesto firmado, otra vez justo antes de instalar; el instalador de Android comprueba además la clave de firma del APK |
| Una acción ejecutada por error | La ejecuta Keel y queda en su registro de auditoría; solo un dispositivo administrador puede abrir un túnel. Previsto: confirmación en el dispositivo (biometría; 2FA para las acciones críticas). Hoy un túnel se abre sin confirmación en el dispositivo |

**Fuera del alcance de v1, con un plan:**
- *Autenticidad de las respuestas más allá de TLS.* v1 solo firma las peticiones; las respuestas (resumen, enlace al panel, dirección del túnel) dependen de TLS y de sus certificados raíz, y un panel con HTTP sin cifrar en una red privada ni siquiera tiene eso. Una autoridad de certificación comprometida podría falsificar una respuesta, aunque no actuar como el dispositivo. Propuesto para v2: Keel firma las respuestas con su clave de identidad.
- *Paneles autofirmados.* Solo con la confianza de la plataforma, no se puede llegar a un panel con un certificado autofirmado. Opción para v2: un hash de la clave TLS en el código QR.
- *Un dispositivo totalmente comprometido.* Un malware con los privilegios del usuario en el momento de una llamada de firma puede actuar como ese dispositivo hasta que se revoque. La autenticación del usuario en el almacén de claves y las sesiones cortas limitan esa ventana.

<a name="code-integrity-updates-and-releases"></a>
## Integridad del código, actualizaciones y versiones

- **Firmas de los archivos.** Cada archivo de código lleva en su cabecera una línea `XDC-SIG` que identifica a X Delta Core como autor, el mismo esquema que usa XDC Keel. `python scripts/sign.py` la añade o la corrige; `python scripts/sign.py --check` falla si a algún archivo le falta, y se ejecuta en la CI en cada pull request. Un pull request con un archivo sin firmar no pasa.
- **Vectores de verificación cruzada.** La CI ejecuta los tests del núcleo, `python tools/gen_vectors.py --check` y `python tools/gen_update_vector.py --check`, para que los vectores incluidos en el repositorio coincidan siempre con la implementación de referencia y con `scripts/release.py`, y Keel puede cargar el mismo archivo en sus propios tests. El workflow de Flutter ejecuta `flutter analyze`, los tests de la app y compilaciones de depuración para Windows, Android, iOS (sin firmar) y macOS.
- **Revisión.** Solo el autor fusiona en `main`; cada pull request espera la revisión del autor.
- **Versiones.** Subir una etiqueta `vX.Y.Z` (igual a la versión de `app/pubspec.yaml` y `app/lib/version.dart`) ejecuta el workflow de publicación: compila los archivos de primera instalación (`Vigil-Setup-x64.exe`, un instalador Inno Setup por usuario; `Vigil-macOS.dmg`; `vigil-android.apk`) y los archivos de actualización (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), firma el manifiesto de actualización con la clave de publicación, comprueba esa firma con una clave fijada en la app y publica la GitHub Release. Los nombres de archivo son estables, así que `releases/latest/download/<nombre>` siempre apunta a la versión más reciente; XDC Keel enlaza a ellos. Se niega a empezar mientras no haya ninguna clave de publicación fijada. La firma de código de Windows y macOS (y la notarización de macOS) solo se ejecuta cuando sus certificados están configurados como secretos; hasta entonces, SmartScreen de Windows y Gatekeeper de macOS avisan la primera vez que se abren. La propia clave de publicación se describe en [SECURITY.md](SECURITY.md#release-key).

<a name="updates"></a>
### Actualizaciones

Cada GitHub Release lleva `vigil-update.json` (id de la app, versión y, para cada archivo de plataforma, su nombre de archivo, tamaño y SHA-256, además de un enlace opcional a la App Store o a TestFlight) y `vigil-update.json.sig`, una firma Ed25519 sobre `XDC-VIGIL-UPDATE-v1\n` seguida de los bytes del manifiesto. El núcleo (`core/src/update.rs`) solo acepta una actualización si, en este orden:

1. la firma se verifica con una clave de publicación fijada en `RELEASE_KEYS` (mientras esa lista esté vacía, se rechaza cualquier actualización);
2. el manifiesto nombra esta app y una versión estrictamente más reciente que la que se está ejecutando (sin vuelta atrás);
3. incluye un archivo para esta plataforma;
4. el archivo descargado, obtenido solo desde la URL de descarga de las versiones de este repositorio y nunca más grande de lo anunciado, tiene exactamente el tamaño y el SHA-256 del manifiesto.

El manifiesto y la firma se vuelven a comprobar a partir de los bytes en bruto justo antes de instalar.

La app comprueba una vez al arrancar, sin molestar, y muestra un aviso cuando hay una versión más reciente; instalar es decisión del usuario. Después:

| Plataforma | Cómo se instala la actualización |
|---|---|
| Windows, Linux | Un pequeño script espera a que Vigil se cierre, guarda la carpeta actual como `<folder>.previous`, coloca la nueva versión y la inicia. Si la nueva versión no escribe su marca de arranque en 60 s, el script vuelve a poner la versión anterior. El usuario también puede volver a la versión anterior a mano |
| macOS | Igual que en Windows para una compilación fuera del App Sandbox. Las compilaciones de publicación de hoy usan el App Sandbox, que no puede sustituir su propio bundle, así que Vigil abre en su lugar la página de la versión |
| Android | El APK verificado va al instalador del sistema, que pregunta al usuario y comprueba que el APK está firmado con la misma clave que la app instalada |
| iOS | No se descarga nada: Vigil enlaza a la página de la App Store o de TestFlight del manifiesto firmado, o a la página de la versión |

<a name="open-questions-with-keel"></a>
## Preguntas abiertas con Keel

Los puntos acordados están en el contrato; estos necesitan una decisión en los dos repositorios.

| # | Tema | Vigil hoy |
|---|---|---|
| A | **Camino de vuelta de la delegación al ordenador** | Resuelto: sección 6.1 del contrato. Keel firma cada delegación (`keel_sig`) y la entrega es el paquete sellado local descrito arriba |
| B | **Autenticidad de las respuestas después del emparejamiento** | Peticiones firmadas, respuestas de confianza por TLS. Propuesta para v2: `X-Keel-Signature` sobre una etiqueta, el nonce de la petición y el hash del cuerpo |
| C | **Paneles autofirmados** | No accesibles. Opción para v2: hash de la clave TLS en el código QR |
| D | **Ed25519 y almacenes de claves de hardware** | Semilla sellada por el almacén de claves (sección anterior) |
| E | **Nombres de los campos de `summary` y `alerts`** | No están en el contrato; Vigil los lee de forma tolerante hasta que Keel publique los formatos |
| F | **Prefijo de la ruta** | La ruta firmada incluye cualquier prefijo de la URL del panel; un proxy delante de Keel que quite el prefijo rompería las firmas |

<a name="planned-for-protocol-v2"></a>
## Previsto para el protocolo v2

Un relay de conocimiento cero (Noise sobre QUIC) para servidores sin dirección pública, notificaciones push cifradas de extremo a extremo a través del relay, acciones rápidas más allá de la API de v1 (reiniciar un servicio o un contenedor, logs, copia de seguridad ahora, renovar HTTPS, modo de mantenimiento, terminal, reinicio), túneles a otros destinos permitidos, un rol de solo lectura y respuestas firmadas. Cada una entra en Vigil y Keel a la vez, con una nueva versión del protocolo.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
