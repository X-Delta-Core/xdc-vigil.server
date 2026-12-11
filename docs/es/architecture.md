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

1. **Una interfaz Flutter (Dart)** dibuja cada pantalla una sola vez para todas las plataformas. Hoy (0.2.0) tiene, en el móvil, tres pestañas (Frota, Alertas, Definições) con la lista de servidores, los anillos y las fotos de las máquinas, la página del servidor, el lector de QR y el asistente de emparejamiento, **Computadores** (el enlace con los ordenadores del usuario), el bloqueo de la app y el aviso de actualización. El ordenador tiene la pantalla **Adicionar com código** y la página **Ligar telemóvel**, y dibuja la franja del notch, la leyenda al pasar el ratón y el cajón de la flota, con la página del servidor, Análise, Definições y el emparejamiento dentro. No hay cuenta en línea en la app.
2. **Un núcleo Rust compartido, `vigil-core`,** contiene todo lo que decide si Vigil confía en un servidor o en una actualización: la lectura del QR, la transcripción y el código del emparejamiento, la verificación de la firma de Keel, las claves del dispositivo, las peticiones firmadas, la entrega entre móvil y ordenador y los mensajes del enlace, la verificación de las actualizaciones y el cliente HTTP. La interfaz lo llama a través de **flutter_rust_bridge**. La interfaz nunca toma una decisión de confianza.
3. **Capas nativas finas** hacen lo que Flutter no puede: que la única ventana de la app en el ordenador se comporte como la franja del notch (sin bordes, siempre visible, dejando pasar los clics fuera de lo que se dibuja), los iconos del área de notificación y de la barra de menús, el atajo global y el inicio con el sistema. En Windows son `native/windows/`, conectado al runner; en macOS, `app/macos/Runner/MainFlutterWindow.swift`. Al almacén de claves se llega a través del plugin `flutter_secure_storage`; la petición de biometría del bloqueo de la app del móvil pasa por el plugin `local_auth` (confirmar cada acción con biometría está previsto).

En el servidor, el **módulo Vigil de XDC Keel** responde al emparejamiento y a la API de dispositivos bajo `/api/vigil/`, mantiene la lista de dispositivos y sus roles, comprueba cada firma y escribe el registro de auditoría. En el protocolo v1, el dispositivo habla directamente con la URL del panel, **solo a través de una red privada** (consulta Red privada); todavía no hay relay ni push.

<a name="repository-layout"></a>
## Estructura del repositorio

| Ruta | Qué es |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Módulos: `qr` (lectura estricta de `vigil://pair`), `pairing` (transcripción, código de 6 dígitos, solicitud y estado), `keys` (claves Ed25519 del dispositivo y de Keel), `signing` (mensaje de la petición firmada), `nonce` (nonces de un solo uso), `time` (reloj y desviación), `client` (cliente de Keel sobre un trait `Transport`), `handoff` (entrega entre móvil y ordenador y mensajes del enlace), `update` (manifiesto de actualización firmado), `model` (tipos de la API, incluido `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, que comprueba el núcleo con `vectors/vigil-v1.json` y `update-v1.json`, los vectores de verificación cruzada compartidos con Keel. `vectors/account-v1.json` es un resto de la cuenta eliminada. Los tests unitarios están junto al código en `core/src` |
| `app/` | La app Flutter (Dart); `app/lib/sync/device_link.dart` es el enlace entre móvil y ordenador; `app/lib/widgets/device_lock.dart` es el bloqueo de la app (móviles); `app/lib/update/` es el actualizador; `app/assets/servers/` contiene las fotos de las máquinas y sus créditos |
| `app/rust/` | `vigil_bridge`, el crate de flutter_rust_bridge: envoltorios finos, todas las comprobaciones se quedan en `vigil-core` |
| `app/rust_builder/` | Cargokit, generado por flutter_rust_bridge 2.11.1: compila el crate de Rust dentro de la compilación Flutter de cada plataforma |
| `app/lib/desktop/` | La superficie del ordenador en Flutter: la franja, la leyenda al pasar el ratón, el cajón de la flota, la página del servidor y los paneles |
| `native/` | Windows: la ventana del notch y el icono del área de notificación (`native/windows/`, compilado dentro de `app/windows/runner`). `native/macos/NotchPanel.swift` es un prototipo anterior que se conserva como referencia; la ventana de macOS es `app/macos/Runner/MainFlutterWindow.swift` |
| `tools/` | `vigil_ref.py`, una implementación de referencia independiente del protocolo en Python; `gen_vectors.py` y `gen_update_vector.py`, que producen los vectores de verificación cruzada (`gen_account_vectors.py` es un resto de la cuenta eliminada); `server_photos.py`, que prepara las fotos de las máquinas; `app_icons.py`, que genera los iconos de la app |
| `scripts/` | `sign.py` (firmas de los archivos), `release.py` (clave de publicación, manifiesto de actualización) y los scripts de codegen |
| `.github/` | `workflows/`: núcleo Rust, app Flutter (tests y compilaciones de depuración para Windows, Android, iOS y macOS), firmas de los archivos y vectores de verificación cruzada, y el workflow de publicación (una etiqueta `vX.Y.Z` publica la versión firmada; cada push a `main` que toque `app/`, `core/` o los workflows publica una versión prototipo automática) |

<a name="why-flutter-and-a-rust-core"></a>
### Por qué Flutter y un núcleo Rust

- **Una sola interfaz** para macOS, Windows, Android e iOS mantiene las cuatro apps idénticas en comportamiento y aspecto, algo importante para un producto cuya promesa principal es "la misma vista en todas partes".
- **Un solo núcleo de seguridad.** La lógica de confianza se escribe una vez, en un lenguaje con seguridad de memoria y sin `unsafe`, se prueba una vez y se verifica de forma cruzada con una implementación independiente. Cuatro implementaciones separadas del protocolo de emparejamiento serían cuatro oportunidades de equivocarse.
- **Nativo donde importa.** La franja tiene que quedar exactamente sobre el alojamiento de la cámara, por encima de la barra de menús, dejar pasar los clics en todo lo demás y tener un atajo global. El dibujo es Flutter; el comportamiento de la ventana es AppKit en macOS y Win32 en Windows.

<a name="desktop-shells"></a>
## Capas del ordenador

En el ordenador, Vigil **no tiene una ventana normal**. La única ventana de la app es la franja del notch en la parte superior central de la pantalla, siempre visible: sobre el notch de la cámara en los Mac que lo tienen, una cápsula flotante en Windows y en los Mac sin notch. Flutter dibuja la franja, la leyenda, el cajón, la página del servidor y los paneles (`app/lib/desktop/`); el código de plataforma hace que la ventana se comporte así. El emparejamiento, el enlace con el móvil, los ajustes y el análisis se abren todos dentro del cajón. No hay compilación para Linux en el ordenador (el actualizador tiene un camino de código para Linux, pero no se ofrece ninguna).

<a name="windows"></a>
### Windows

- **Ventana** (`native/windows/vigil_notch_window.*`, creada por `app/windows/runner`): una ventana de herramienta `WS_POPUP` sin bordes, `WS_EX_TOPMOST`, sin botón en la barra de tareas, en la parte superior central de la pantalla principal. Flutter envía las formas que dibuja por `xdc.vigil/window`; la región de la ventana se fija en su unión, así que solo la cápsula, la leyenda o el cajón se ven y reciben clics, y cualquier otro clic llega a las apps de debajo. Las esquinas se suavizan con la transparencia de DWM.
- **Atajo:** `RegisterHotKey` para Ctrl+Alt+V; abre el cajón con el cursor en el campo de búsqueda.
- **Iniciar con Windows:** opcional desde Definições, desactivado por defecto; un valor en la clave `Run` del usuario (HKCU). El instalador nunca lo activa.
- **Icono del área de notificación** (`native/windows/vigil_tray.*`): un clic abre el cajón; el menú del clic derecho tiene Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições y Sair do Vigil. El tooltip es la frase de la flota; cuando empieza una alerta crítica, una notificación genérica ("Alerta num servidor") sin nombre de servidor ni detalles.
- **Estado:** compilado, funcionando y probado en Windows (la CI compila en `windows-2022`). El instalador es `Vigil-Setup-x64.exe`, el instalador propio de Vigil, por usuario, sin permisos de administrador.

<a name="macos"></a>
### macOS

- **Ventana** (`app/macos/Runner/MainFlutterWindow.swift`): la propia ventana de Flutter, sin bordes y transparente, un nivel por encima de la barra de estado, en todos los Spaces y en los espacios a pantalla completa, sin icono en el Dock (`LSUIElement`). Mide el notch físico (`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` y el margen seguro superior), y Flutter dibuja la franja a su alrededor; sin notch, dibuja la cápsula. Los clics fuera de las formas dibujadas pasan a través (`ignoresMouseEvents` sigue al puntero).
- **Atajo:** ⌃⌥V a través de `RegisterEventHotKey` de Carbon.
- **Inicio al iniciar sesión:** "Abrir o Vigil ao iniciar sessão", opcional, a través de `SMAppService` (macOS 13 o posterior).
- **Elemento de la barra de menús:** la marca de Vigil; su menú tiene los mismos elementos que el del área de notificación de Windows.
- **Estado:** escrito; la CI lo compila en runners de macOS de GitHub (y el workflow de publicación produce el DMG), pero nunca se ha ejecutado ni probado en un Mac real. `native/macos/NotchPanel.swift` es el prototipo independiente anterior, que ya no se usa.

<a name="android-and-ios"></a>
### Android e iOS

La app Flutter es toda la app. Android es una app, con APK de depuración y de publicación compilados; todavía falta una prueba en un móvil Android físico. iOS llegará más tarde: se compila sin firmar en la CI, todavía sin distribución, y necesita la versión 15.5 o posterior (la exige el lector de QR). En Android, `FLAG_SECURE` se aplica a toda la ventana de la app, así que ninguna pantalla se puede capturar ni mostrar en el selector de apps, y las copias de seguridad están desactivadas. El bloqueo de la app del móvil (PIN y biometría opcional a través de `local_auth`, que se bloquea cuando la app pasa a segundo plano) está implementado en `app/lib/widgets/device_lock.dart`. Previsto: la confirmación biométrica de cada acción y widgets de solo lectura en la pantalla de inicio.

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

**Delegación al ordenador (el enlace directo entre móvil y ordenador).** No hay cuenta ni relay: el ordenador escucha de forma permanente en el puerto TCP 47390 (en los nueve siguientes si está ocupado) mientras Vigil está en marcha, y muestra una vez `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<lista de host:puerto de Tailscale>&s=<secret>` (`n` y `h` codificados en base64url; los códigos nuevos anuncian direcciones de Tailscale, los antiguos conservan las direcciones que anunciaron). El móvil lo lee una vez y lo guarda en el almacén de claves del sistema. Siempre que tiene un emparejamiento de Administrador que le falta al ordenador y el ordenador es alcanzable, llama a `POST /api/vigil/v1/devices` en ese servidor (rol de administrador) y guarda la concesión firmada de Keel hasta entregarla. Después envía un paquete sellado al ordenador: ChaCha20-Poly1305 con una clave derivada por HKDF-SHA256 del secreto `s` (info `XDC-VIGIL-HANDOFF-v1` seguida de la clave del ordenador) y la clave del ordenador como datos asociados. Solo quien vio la pantalla del ordenador conoce `s`, así que la red no puede leer ni falsificar el paquete. Cada servidor del paquete lleva `keel_sig`, la firma Ed25519 de Keel sobre `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. El móvil la comprueba con su propia clave fijada antes de enviar, y el ordenador la vuelve a comprobar al abrirlo, así que ni la red ni una app del móvil manipulada pueden apuntar el ordenador a otro servidor. El ordenador guarda las vinculaciones y después hace su primera petición firmada (`GET /api/vigil/v1/summary`) a cada servidor; una respuesta confirma que Keel aceptó su clave. Keel acepta como máximo 5 ordenadores por móvil, y los emparejamientos de Operador no se pueden compartir. Esta es la sección 6.1 del contrato de emparejamiento. La sincronización se ejecuta después de cada emparejamiento, cuando la app vuelve al primer plano y cada 2 minutos mientras está abierta. Cada sincronización lleva también *mensajes del enlace* sellados (`XDC-VIGIL-LINK-MSG-v1`, con otra clave y otra dirección distintas de las del paquete, de 16 KiB como máximo): el móvil indica los servidores quitados en el móvil, que el ordenador revoca en Keel y olvida (solo los servidores que vinieron de un móvil), y el ordenador responde con la lista que tiene, de modo que el móvil muestra lo que realmente hay («Removido no computador»). En Windows la página del enlace ofrece **Permitir na firewall**: una petición de administrador añade una regla de entrada para `vigil.exe`, TCP 47390-47399, solo desde orígenes privados y de Tailscale. El móvil y el ordenador deben alcanzarse en la misma red Tailscale.

**Ordenador con un código («Adicionar com código», sección 1.1 del contrato).** Para un ordenador sin móvil, el administrador crea en Keel una oferta para ordenador: válida durante 300 segundos, de un solo uso, sin imagen QR, solo el mismo texto `vigil://pair?v=1&u&t&k`. La app del ordenador (macOS, Windows, Linux) acepta solo ese texto, lo lee con el mismo lector estricto, fija `k` y hace la solicitud con la plataforma `windows`, `macos` o `linux`; Keel rechaza una plataforma de ordenador en una oferta para móvil y al revés. La transcripción, `keel_sig`, el código de 6 dígitos y la aprobación son los mismos que para un móvil. La app borra el código pegado después de la solicitud. Un ordenador emparejado así no puede delegar (`POST /api/vigil/v1/devices` sigue siendo solo para el móvil).

<a name="vigil-account"></a>
## Cuenta Vigil

**Estado: no está en la app.** La cuenta opcional se quitó de la app y del núcleo Rust en la 0.2.0 (la sustituyó el enlace directo entre móvil y ordenador descrito arriba): nada en la 0.2.0 inicia sesión, sincroniza ni llama al servidor de la cuenta, y el núcleo ya no tiene los módulos `account`, `vault` y `link`. Lo que queda es el módulo del lado del servidor en xdc-api y la especificación en [account.md](account.md), conservados por si algún día vuelve. El resto de esta sección describe ese diseño, no la app.

La cuenta se describe por completo en [account.md](account.md). En resumen:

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

<a name="private-network"></a>
### Red privada

Sección 1.2 del contrato: Vigil y Keel solo hablan a través de una red privada que comparten el servidor, el móvil y el ordenador. Se recomienda Tailscale; NetBird, ZeroTier, la red local u otra VPN (WireGuard, Headscale) también sirven.

- **Keel** la configura en **Ajustes → Vigil → Rede privada da aplicação**. Con Tailscale, instala Tailscale con el script oficial, se une a la tailnet con una clave de autenticación (pasada a través de un archivo que solo puede leer su propietario, nunca en la línea de comandos) y activa HTTPS dentro de la tailnet (Tailscale Serve); el instalador del servidor hace lo mismo cuando recibe una clave.
- **La dirección del código** (`u`) es siempre la dirección privada del servidor: `https://<host>.<tailnet>.ts.net` con Tailscale Serve, si no `http://<100.x>:8095` o una IP privada. Keel se niega a crear una oferta mientras la red privada no está lista, y rechaza un `u` fuera de los rangos privados.
- **Keel lo hace cumplir:** cada ruta de dispositivo de Vigil (`/api/vigil/pair/claim`, `/pair/status`, `/v1/*`, `/open/*`) responde `403` con `"private_network_required": true` salvo que la dirección del cliente esté dentro de `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10` o `fc00::/7` para la red elegida. Una petición bien firmada desde internet pública se sigue rechazando.
- **La app** clasifica cada dirección de panel (`core/src/qr.rs`, `network_kind`): Tailscale (`*.ts.net`, `100.64.0.0/10`, `fd7a:115c:a1e0::/48`), otra red privada o pública. Antes de leer o pegar un código, muestra una breve lista de comprobación. Cuando no se puede llegar a un servidor en una red privada, la lista de servidores y la página del servidor dicen «Fora da rede privada» y ofrecen abrir Tailscale, o su página de descarga cuando no está instalado. La app no rechaza por sí misma una dirección `https`; la regla de la red privada la hace cumplir Keel.
- **Abrir Keel** (0.2.0, necesita Keel 0.9.2 o posterior) abre el panel solo a través del túnel propio del servidor, nunca en la dirección privada: el núcleo lee primero `GET /v1/tunnel` y se niega antes de pedir un enlace; un dispositivo administrador abre el túnel de 15 minutos (`POST` responde `starting`, consultado cada 2 s hasta 90 s) y después abre el enlace de un solo uso en el navegador del sistema. Un dispositivo operador no puede abrir túneles y se le dice. El inicio de sesión y la verificación en dos pasos de Keel siguen aplicándose.
- **Verificación.** Vigil comprueba la conexión privada por separado de la telemetría y oculta los datos de un servidor cuando la comprobación falla.

<a name="transport"></a>
### Transporte

A través de la red privada: HTTPS donde está disponible (Tailscale Serve), HTTP sin cifrar solo para las direcciones de red privada descritas arriba (loopback solo en compilaciones de depuración). Los certificados los valida rustls con su conjunto de raíces WebPKI (Mozilla) incluido, no con el almacén del sistema operativo. **No se siguen redirecciones**, respuestas limitadas a 1 MiB. Sin la feature `net`, el núcleo se compila como lógica pura y los tests se ejecutan sobre un transporte simulado.

<a name="device-api-used-v1"></a>
### API de dispositivos usada (v1)

| Llamada | Rol | Se usa para |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Anillos, símbolos del notch, página del servidor |
| `GET /api/vigil/v1/alerts` | operator | Lista de alertas y colores del notch |
| `POST /api/vigil/v1/dashboard` | operator | **Abrir Keel**: enlace de inicio de sesión de un solo uso, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | Estado y dirección del túnel |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Túnel temporal de acceso a Keel, `{"minutes": 5..120}` (Vigil pide 15) |
| `POST /api/vigil/v1/devices` | admin | Delegar un ordenador (el enlace entre móvil y ordenador) |
| `DELETE /api/vigil/v1/devices/self` | cualquiera | Desemparejar |

<a name="keys-and-keystores"></a>
## Claves y almacenes de claves

Cada dispositivo tiene una clave de identidad Ed25519. El protocolo v1 exige Ed25519, y no todos los almacenes de claves de hardware pueden guardar directamente una clave Ed25519 (el Secure Enclave solo firma con P-256; Android Keystore solo admite Ed25519 en dispositivos recientes). Por eso:

- La **semilla Ed25519 de 32 bytes la genera `vigil-core`** a partir del generador aleatorio del sistema operativo.
- La **sella el almacén de claves de la plataforma** y solo se guarda en esa forma sellada (el `SecureStore` de la app, sobre `flutter_secure_storage`).
- Se lee justo antes de una llamada al núcleo, se usa allí para firmar y **el núcleo la pone a cero cuando la llamada termina**. Nunca se registra, se envía ni se escribe en claro.

| Plataforma | Hoy (0.2.0) | Objetivo antes de la 1.0 |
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
| La semilla sellada del dispositivo y la clave pública del dispositivo | Cookies de sesión de Keel o enlaces al panel después de usarlos |
| Los ordenadores enlazados desde un móvil (su clave, direcciones de Tailscale y secreto), y en un ordenador los servidores recibidos de un móvil | Cualquier credencial de Google o de una cuenta (no hay cuenta en la app) |
| | Contenido de archivos, variables de entorno, credenciales de bases de datos |

Las fotos de las máquinas forman parte de la app (una por `kind`); no se hace ni se guarda ninguna foto de las máquinas del usuario. Previsto, y cifrado en el dispositivo de la misma forma: preferencias, una caché de métricas recientes para mostrar algo sin red, y el historial de la flota para la ventana de análisis. No se envía nada a X Delta Core: la app no tiene cuenta ni relay, y los datos de los servidores van solo entre los dispositivos del usuario y sus servidores. (El diseño de la cuenta en [account.md](account.md) enviaría solo las claves públicas, los nombres y las plataformas de los dispositivos, la bóveda cifrada y los mensajes cifrados del buzón.)

<a name="threat-model"></a>
## Modelo de amenazas

**Activos:** la clave del dispositivo (puede actuar sobre servidores), las vinculaciones de servidores, las métricas y el historial de accesos, y sobre todo los propios servidores.

**Red:** Keel solo responde a Vigil a través de la red privada, así que un atacante en internet pública no puede llegar a la API de dispositivos en absoluto, ni siquiera con una clave de dispositivo robada.

**Anclas de confianza:** una persona con sesión iniciada en Keel como administrador, el código que se muestra en Keel (código QR o texto pegado), la clave de identidad de Keel, el almacén de claves del dispositivo y la clave de publicación de X Delta Core para las actualizaciones. El servidor de la cuenta Vigil **no** es un ancla de confianza para el acceso a los servidores.

| Amenaza | Mitigación |
|---|---|
| Alguien añade un servidor que no controla, o añade un dispositivo al servidor de otra persona | Solo leyendo el propio código QR de Keel; contraseña y 2FA en Keel; aprobación humana después de comparar un código de 6 dígitos; ningún camino manual |
| Un código QR fotografiado o filtrado se usa más tarde | Un solo uso, válido 120 s; el token se marca como usado en la primera solicitud pase lo que pase después; una solicitud no aprobada caduca a los 5 min |
| Intermediario durante el emparejamiento (Wi-Fi falsa, proxy que intercepta TLS) | La clave de Keel se fija a partir del código QR antes de cualquier tráfico; la respuesta a la solicitud tiene que estar firmada por esa clave sobre la transcripción; el código de 6 dígitos une las dos pantallas al mismo intercambio |
| Repetición de una petición capturada | Nonce de un solo uso, ventana de tiempo de 60 s, firma sobre método, ruta, hora, nonce y cuerpo |
| Un bearer token robado | No hay ninguno: cada petición la firma una clave que se queda en el dispositivo |
| Dispositivo perdido o robado | Clave sellada por el almacén de claves; revocación en Keel, efectiva al instante; revocar un móvil revoca los ordenadores que delegó. En los móviles la app está tras un PIN y biometría opcional (bloqueo de la app); el ordenador no tiene bloqueo de la app |
| Una app o un proceso malicioso que lee la clave | Semilla sellada por el almacén de claves y presente en claro solo durante una llamada de firma; núcleo Rust sin `unsafe`; puesta a cero |
| Paquete de delegación leído o falsificado en la red | AEAD con una clave derivada de un secreto que solo se muestra en la pantalla del ordenador, vinculada a la clave del ordenador |
| Un atacante en internet pública (escaneo, una clave de dispositivo robada o una petición repetida) | Las rutas de Vigil de Keel solo responden a rangos de direcciones privadas (`403 private_network_required` en otro caso); el panel no abre ningún puerto para Vigil en internet; el atacante primero tendría que unirse a la tailnet o a la red del usuario |
| Un dispositivo en la red privada que no está emparejado | Sigue necesitando un código de Keel, la contraseña de Keel y la 2FA, y la aprobación del administrador; cada petición sigue firmada |
| Un código de ordenador pegado que se filtra (chat, correo electrónico, captura de pantalla) | Un solo uso, válido 5 minutos; nadie entra sin que el administrador apruebe el código de 6 dígitos en Keel; la app lo borra después de la solicitud |
| Un servidor de cuentas comprometido o malicioso (solo diseño; la app no tiene cuenta en la 0.2.0) | Solo ve texto cifrado y claves públicas; no puede leer la bóveda, añadir su propio dispositivo sin que una persona compare 6 dígitos en dos pantallas (commit-then-reveal), repetir una bóveda más antigua (versión y época comprobadas) ni dar a ningún dispositivo acceso a un servidor. Puede negarse a dar servicio o borrar la bóveda |
| Alguien inicia sesión en la cuenta Vigil del usuario (solo diseño) | Su dispositivo queda pendiente y no ve nada hasta que un dispositivo de confianza lo aprueba después de comparar el código de 6 dígitos; incluso entonces no tiene acceso a ningún servidor sin Keel |
| Alguien en la red privada envía un POST al puerto del enlace del ordenador (47390) | El paquete se sella con el secreto que solo se muestra en la pantalla del ordenador y cada `keel_sig` se comprueba al abrirlo; sin el secreto no se acepta nada. En Windows la regla del firewall cubre solo orígenes privados y de Tailscale |
| Una app manipulada o recompilada | Archivos de código firmados (`XDC-SIG`, comprobado en la CI); compilaciones de publicación de Android firmadas con una única clave fija. El workflow de publicación también puede firmar los archivos de Windows (Authenticode) y firmar y notarizar la app de macOS (Developer ID) cuando se añadan esos certificados; hoy los instaladores no están firmados con certificado de código (sin certificado ni cuenta de Apple Developer), así que SmartScreen y Gatekeeper avisan en la primera instalación |
| Una actualización maliciosa o repetida (descarga, mirror o red comprometidos) | Manifiesto firmado con la clave de publicación fijada en la app, con una etiqueta de dominio propia; solo una versión estrictamente más reciente; descargas solo desde las URL de las versiones de GitHub de este repositorio; tamaño y SHA-256 de cada archivo comprobados con el manifiesto firmado, otra vez justo antes de instalar; el instalador de Android comprueba además la clave de firma del APK |
| Una acción ejecutada por error | La ejecuta Keel y queda en su registro de auditoría; solo un dispositivo administrador puede abrir un túnel. Previsto: confirmación biométrica de cada acción (2FA para las acciones críticas). Hoy las acciones piden un diálogo de confirmación sencillo |

**Fuera del alcance de v1, con un plan:**
- *Autenticidad de las respuestas más allá de TLS.* v1 solo firma las peticiones; las respuestas (resumen, enlace al panel, dirección del túnel) dependen de TLS y de sus certificados raíz, y un panel con HTTP sin cifrar en una red privada ni siquiera tiene eso. Una autoridad de certificación comprometida podría falsificar una respuesta, aunque no actuar como el dispositivo. Propuesto para v2: Keel firma las respuestas con su clave de identidad.
- *Paneles autofirmados.* Solo con la confianza de la plataforma, no se puede llegar a un panel con un certificado autofirmado. Opción para v2: un hash de la clave TLS en el código QR.
- *Un dispositivo totalmente comprometido.* Un malware con los privilegios del usuario en el momento de una llamada de firma puede actuar como ese dispositivo hasta que se revoque. La autenticación del usuario en el almacén de claves y las sesiones cortas limitan esa ventana.

<a name="code-integrity-updates-and-releases"></a>
## Integridad del código, actualizaciones y versiones

- **Firmas de los archivos.** Cada archivo de código lleva en su cabecera una línea `XDC-SIG` que identifica a X Delta Core como autor, el mismo esquema que usa XDC Keel. `python scripts/sign.py` la añade o la corrige; `python scripts/sign.py --check` falla si a algún archivo le falta, y se ejecuta en la CI en cada pull request. Un pull request con un archivo sin firmar no pasa.
- **Vectores de verificación cruzada.** La CI ejecuta los tests del núcleo, `python tools/gen_vectors.py --check` y `python tools/gen_update_vector.py --check`, para que los vectores incluidos en el repositorio coincidan siempre con la implementación de referencia y con `scripts/release.py`, y Keel puede cargar el mismo archivo en sus propios tests. El workflow de Flutter ejecuta `flutter analyze`, los tests de la app y compilaciones de depuración para Windows, Android, iOS (sin firmar) y macOS.
- **Revisión.** Solo el autor fusiona en `main`; cada pull request espera la revisión del autor.
- **Versiones.** Subir una etiqueta `vX.Y.Z` (igual a la versión de `app/pubspec.yaml` y `app/lib/version.dart`) ejecuta el workflow de publicación: compila los archivos de primera instalación (`Vigil-Setup-x64.exe`, un instalador Inno Setup por usuario; `Vigil-macOS.dmg`; `vigil-android.apk`) y los archivos de actualización (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), firma el manifiesto de actualización con la clave de publicación, comprueba esa firma con una clave fijada en la app y publica la GitHub Release. Los nombres de archivo son estables, así que `releases/latest/download/<nombre>` siempre apunta a la versión más reciente; XDC Keel enlaza a ellos. Se niega a empezar mientras no haya ninguna clave de publicación fijada; hay una fijada desde el 2026-12-08 (`RELEASE_KEYS` en `core/src/update.rs`). La firma de código de Windows y macOS (y la notarización de macOS) solo se ejecuta cuando sus certificados están configurados como secretos; hasta entonces, SmartScreen de Windows y Gatekeeper de macOS avisan la primera vez que se abren. Cada push a `main` que toque `app/`, `core/` o los workflows publica además una versión **prototipo** automática, `v<versión>-proto.<número de ejecución>`, con instaladores sin firmar para Windows, macOS y Android; se conservan las cinco más recientes. Las etiquetas que existen son `v0.1.5` y `v0.2.0` (además de las etiquetas de prototipo); la página de GitHub Releases enumera lo que realmente está disponible. La propia clave de publicación se describe en [SECURITY.md](SECURITY.md#release-key).

<a name="updates"></a>
### Actualizaciones

Cada GitHub Release lleva `vigil-update.json` (id de la app, versión y, para cada archivo de plataforma, su nombre de archivo, tamaño y SHA-256, además de un enlace opcional a la App Store o a TestFlight) y `vigil-update.json.sig`, una firma Ed25519 sobre `XDC-VIGIL-UPDATE-v1\n` seguida de los bytes del manifiesto. El núcleo (`core/src/update.rs`) solo acepta una actualización si, en este orden:

1. la firma se verifica con una clave de publicación fijada en `RELEASE_KEYS` (mientras esa lista esté vacía, se rechaza cualquier actualización);
2. el manifiesto nombra esta app y una versión estrictamente más reciente que la que se está ejecutando (sin vuelta atrás);
3. incluye un archivo para esta plataforma;
4. el archivo descargado, obtenido solo desde la URL de descarga de las versiones de este repositorio y nunca más grande de lo anunciado, tiene exactamente el tamaño y el SHA-256 del manifiesto.

El manifiesto y la firma se vuelven a comprobar a partir de los bytes en bruto justo antes de instalar.

La app comprueba al arrancar, sin molestar, cada 6 horas mientras está abierta y (en los móviles) cuando vuelve al primer plano, y muestra un aviso cuando hay una versión más reciente; instalar es decisión del usuario, o automático donde la plataforma puede instalarse sola y el usuario lo activó. Después:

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
