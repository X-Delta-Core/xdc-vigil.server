<div align="center">

<img src="../assets/v1/header-es.svg" width="100%" alt="XDC Vigil — app compañera de XDC Keel. Tus servidores siempre a la vista en el ordenador y en el móvil, añadidos solo con un código que muestra Keel. En desarrollo."/>

<br/><br/>

<a href="#download"><img src="../assets/v1/btn-download-es.svg" height="46" alt="Descargar"/></a>&nbsp;
<a href="#pairing"><img src="../assets/v1/btn-pairing-es.svg" height="46" alt="Emparejar"/></a>&nbsp;
<a href="#screens"><img src="../assets/v1/btn-screens-es.svg" height="46" alt="Pantallas"/></a>&nbsp;
<a href="#security-model"><img src="../assets/v1/btn-security-es.svg" height="46" alt="Seguridad"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **Estado: primer prototipo (0.1.0), en desarrollo.** Todavía no se ha publicado ninguna versión; los enlaces de descarga de abajo funcionan a partir de la primera. Las pantallas más abajo son **ilustraciones de concepto con datos de demostración**, dibujadas a partir de la especificación del producto, no capturas de una app terminada. Lo que cambia en cada versión está en el [CHANGELOG](CHANGELOG.md).

<a name="download"></a>
<img src="../assets/v1/download-es.svg" width="100%" alt="Descarga el primer prototipo de XDC Vigil: instalador para Windows 10 y 11, imagen de disco para macOS y APK para Android; la app para iPhone llegará más tarde por la App Store."/>

**Estos enlaces apuntan siempre a la versión más reciente y funcionan en cuanto se publique la primera.** Hasta entonces, la [página de versiones](https://github.com/X-Delta-Core/xdc-vigil.server/releases) muestra cuándo sale.

| Plataforma | Descargar | Primera instalación |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Se instala solo para tu usuario, sin permisos de administrador, con entrada en el menú Inicio y desinstalador. Si SmartScreen muestra «Windows protegió su PC», haz clic en **Más información** y luego en **Ejecutar de todas formas** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Ábrelo y arrastra **Vigil** a **Aplicaciones**. La primera vez, en macOS 14 o anterior: haz clic derecho en Vigil, elige **Abrir** y confirma. En macOS 15: intenta abrirlo una vez y luego ve a **Ajustes del Sistema → Privacidad y seguridad** y haz clic en **Abrir igualmente** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Descárgalo en el móvil y ábrelo. Si Android lo pide, permite instalar apps desde el navegador (o desde Archivos) y toca **Instalar** |
| **iPhone** | Todavía no | Fase 2, por la App Store |

- **La forma más fácil** es desde [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Abre **Ajustes → Vigil** y haz clic en **Instalar a aplicação** (instalar la app; la interfaz de Keel está en portugués). Keel muestra un código QR que descarga el APK directamente en el móvil, y los enlaces para el ordenador.
- **Prototipo, todavía sin firma de código.** Por eso Windows, macOS y Android avisan en la primera instalación. El SHA-256 de cada archivo está en `vigil-update.json`, publicado con cada versión y firmado por X Delta Core.
- **Las actualizaciones llegan dentro de la app, firmadas.** Windows las instala por sí mismo y Android las pasa al instalador del sistema. En macOS, Vigil abre la página de la versión, porque la app funciona en el sandbox de Apple. La app para iPhone se actualizará por la App Store. Los detalles están en la [arquitectura](architecture.md#updates).

<a name="before-you-start"></a>
### Antes de empezar: Tailscale

Vigil habla con tus servidores **solo a través de una red privada**, nunca por internet pública: Keel rechaza las peticiones de Vigil que no llegan de una, aunque estén bien firmadas. Tu móvil y tu ordenador tienen que estar en la misma red privada que el servidor. **Tailscale** es la recomendada:

1. **En el servidor**, en Keel: abre **Ajustes → Vigil** y luego **Rede privada da aplicação** (la red privada de la app), elige **Tailscale** y pega una clave de autenticación de tu cuenta de Tailscale. Keel instala Tailscale, se une a tu tailnet y activa HTTPS dentro de ella. El instalador del servidor Keel puede hacer lo mismo cuando recibe una clave.
2. **En el móvil y en el ordenador**: instala [Tailscale](https://tailscale.com/download) e inicia sesión con la **misma cuenta** (la misma tailnet).
3. **Empareja como siempre.** La dirección del código de Keel es ahora la dirección privada del servidor (por ejemplo `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, la misma red local u otra VPN (WireGuard, Headscale) también sirven; elígela en el mismo ajuste de Keel. Antes de leer o pegar un código, Vigil muestra una breve lista de comprobación. Si un dispositivo está fuera de la red, la app dice «Fora da rede privada. Ligue o Tailscale…» (fuera de la red privada, activa Tailscale) y ofrece un botón para abrir Tailscale o para descargarlo.

<a name="what-it-is"></a>
<img src="../assets/v1/sec-01-es.svg" width="100%" alt="01 — Qué es"/>

**Vigil es la app compañera de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** En el ordenador (macOS y Windows) no tiene una ventana normal: vive en el notch de la cámara, o en una pequeña cápsula negra en la parte superior de la pantalla, con un símbolo por servidor; pasa el ratón por encima para ver una leyenda, y haz clic o pulsa Ctrl+Alt+V para abrir el cajón de la flota. En el móvil (primero Android, después iOS) es una app con la flota, las alertas, los túneles y las acciones rápidas. Las dos responden a una misma pregunta, muchas veces al día: *¿está bien todo lo que tengo en producción?*

Está pensada para quienes gestionan uno o varios servidores con XDC Keel, como desarrolladores, agencias y equipos de TI, y que hoy tienen que abrir el navegador, llegar al panel e iniciar sesión solo para saber si un servidor está bien.

**Lo que Vigil no es.** No es un panel web ni un servicio en la nube que guarde los datos de tus servidores: los datos van del servidor a tu dispositivo y a ningún otro sitio. Tampoco sustituye a XDC Keel. Keel sigue siendo el panel completo; Vigil es su mando a distancia y abre Keel cuando lo necesitas.

<a name="screens"></a>
<img src="../assets/v1/sec-02-es.svg" width="100%" alt="02 — Pantallas, diseñadas, aún no construidas"/>

<sub>Ilustraciones de concepto generadas a partir de la especificación, con datos de demostración (nombres de máquina como <code>prod-web-01</code> son ejemplos). Muestran el diseño previsto, no resultados medidos. Aquí las máquinas se dibujan como iconos de línea; la app muestra en su lugar una foto de cada tipo de máquina.</sub>

<img src="../assets/v1/screen-notch-es.svg" width="100%" alt="El notch: un símbolo por máquina. Gris significa que todo va bien, ámbar es un aviso, coral es crítico. Al pasar el ratón aparece una leyenda con el nombre y el estado de cada máquina en una línea."/>

<img src="../assets/v1/screen-ring-es.svg" width="100%" alt="El cajón de la flota: cada máquina aparece como tres anillos concéntricos (disco, memoria, CPU) alrededor de su propia imagen. La máquina que necesita atención es más grande y está en el centro. Un hueco con línea discontinua empareja otra máquina."/>

<img src="../assets/v1/screen-server-es.svg" width="100%" alt="La página del servidor: anillos e imagen de la máquina, estado, sistema y tiempo encendido; acciones Abrir Keel, Túnel y Terminal; pestañas Rendimiento, Discos, Accesos, Servicios y Acciones; una confirmación que dice que la acción queda en el registro de auditoría de Keel."/>

<img src="../assets/v1/screen-fleet-es.svg" width="100%" alt="Análisis de la flota, abierto desde el cajón: indicadores, una tabla comparativa de todas las máquinas con barras de CPU, memoria y disco, una previsión de disco y una tendencia de CPU, en 24 horas, 7 o 30 días (los periodos están previstos)."/>

<img src="../assets/v1/screen-mobile-es.svg" width="100%" alt="La app del móvil: la pestaña Flota con la máquina que necesita atención en anillos grandes, y la pantalla de emparejamiento con el código de seis dígitos que hay que comparar con el de Keel."/>

El diseño (colores, tipografía, los símbolos del notch, los anillos y las fotos de las máquinas) se describe en el [design system](design-system.md). Cada máquina se muestra con una foto de su tipo (Mac mini, VPS, Raspberry Pi y otros), elegida a partir de lo que XDC Keel detecta en el servidor.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-es.svg" width="100%" alt="03 — Emparejar, con el móvil o con un código, confirmado en Keel"/>

**Un servidor solo se puede añadir con un código que muestra el XDC Keel de ese mismo servidor:** leído como código QR con el móvil o, en un ordenador sin móvil, pegado como texto. No hay ningún campo para escribir una dirección, un token o una contraseña compartida. Sin un código de Keel no hay emparejamiento.

<img src="../assets/v1/flow-pairing-es.svg" width="100%" alt="Flujo de emparejamiento: oferta en Keel, lectura y solicitud en el móvil, verificación de la firma de Keel, aprobación humana en Keel, delegación al ordenador o un código pegado en él."/>

1. **Oferta, en Keel.** Una vez configurada la red privada (consulta [Antes de empezar](#before-you-start)), en **Ajustes → Vigil** un administrador vuelve a escribir su contraseña y su código 2FA (Keel exige que la 2FA esté activada para esto) y elige el rol del dispositivo (operador o administrador). Keel muestra un código QR válido durante **120 segundos** y de **un solo uso**.
2. **Leer y solicitar, en el móvil.** El código QR lleva la dirección del panel, el token de un solo uso y la **clave pública de identidad de Keel**. El móvil fija esa clave antes de cualquier tráfico de red, para que un proxy en medio no pueda hacerse pasar por Keel. Envía su propia clave pública Ed25519, creada en el móvil; la clave privada nunca sale del dispositivo.
3. **Verificar.** Keel responde con un código de 6 dígitos y una firma sobre todo el intercambio. El móvil comprueba la firma con la clave del código QR y se detiene si no coincide.
4. **Aprobación humana, en Keel.** El administrador compara el código del móvil con el de Keel y pulsa **Aprobar**. Una solicitud que nadie aprueba caduca a los 5 minutos.
5. **Ordenador, por delegación o con un código.** El ordenador no tiene un paso de cámara propio. O bien un móvil que es **administrador** en ese servidor se lo delega: leyendo el código QR del ordenador, o automáticamente a través de la cuenta Vigil (siguiente sección). El servidor se entrega entonces sellado y firmado por Keel. O bien, sin ningún móvil, el ordenador usa **Adicionar com código** («añadir con código»): en Keel, el administrador crea un código para un ordenador (válido **5 minutos**, de un solo uso) y lo pega en el ordenador, que sigue después por sí mismo los pasos 3 y 4. Un ordenador emparejado así no puede autorizar otros dispositivos. Revocar un móvil en Keel revoca también los ordenadores que delegó.

El protocolo exacto, compartido con XDC Keel, está en [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés). Los dos repositorios implementan exactamente ese documento.

<a name="account"></a>
<img src="../assets/v1/sec-04-es.svg" width="100%" alt="04 — Cuenta Vigil, opcional, cifrada de extremo a extremo"/>

**La cuenta Vigil es opcional.** Mantiene la misma lista de servidores en todos tus dispositivos y permite que el móvil entregue servidores al ordenador sin estar en la misma red. Vigil funciona por completo sin ella.

<img src="../assets/v1/flow-account-es.svg" width="100%" alt="Cuenta Vigil: inicia sesión con Google o con la cuenta X Delta Core, el nuevo dispositivo espera, las dos pantallas muestran los mismos 6 dígitos y un dispositivo de confianza lo aprueba, la lista de servidores sigue cifrada y el móvil entrega servidores al ordenador a través del buzón de la cuenta."/>

- **Inicia sesión** con Google (en el navegador del sistema) o con la cuenta X Delta Core (correo electrónico, contraseña y, si está activado, el código de verificación en dos pasos). No hay ningún otro proveedor.
- **Añadir un dispositivo:** un dispositivo nuevo espera hasta que un dispositivo que ya está en la cuenta lo apruebe. Las dos pantallas muestran el mismo **código de 6 dígitos**; compruébalo y toca **Aprobar** en el dispositivo de confianza.
- **Conocimiento cero:** la lista de servidores se cifra en tus dispositivos con una clave que el servidor de la cuenta nunca ve. No guarda nombres, direcciones ni claves de servidores en claro.
- **Entrega automática:** con la app abierta, un móvil que es **Administrador** en un servidor lo delega a los ordenadores de la cuenta y lo envía a través del buzón de la cuenta, sellado para ese ordenador. Los servidores en los que el móvil es solo Operador aparecen en el ordenador como «abrir no telemóvel para autorizar» (abrir en el móvil para autorizar); el ordenador también puede añadirlos con un código de Keel.
- **La cuenta nunca da acceso a un servidor.** Cada dispositivo sigue necesitando su propio emparejamiento con Keel, su propia clave y la aprobación de Keel. Perder todos los dispositivos hace perder la lista cifrada; la app avisa antes de empezar una nueva, vacía.

El diseño completo (claves, cifrado, la comparación de 6 dígitos, el buzón y lo que el servidor de la cuenta puede y no puede ver) está en [account.md](account.md).

<a name="security-model"></a>
<img src="../assets/v1/sec-05-es.svg" width="100%" alt="05 — Modelo de seguridad, la seguridad es la arquitectura"/>

La seguridad no es una función de Vigil; es la forma en que Vigil está construido.

**Ninguna puerta nueva en el servidor, y ninguna en internet.** Vigil habla con el panel Keel que ya tienes, solo a través de tu red privada (se recomienda Tailscale). No le pide al servidor que abra nada hacia internet, y Keel rechaza las peticiones de Vigil que llegan desde internet pública.

**La confianza empieza en Keel, delante de una persona.** Añadir un servidor exige un código que se muestra dentro de Keel (como código QR, o pegado en un ordenador), la contraseña de la cuenta, el código 2FA y un administrador que aprueba el dispositivo comparando un código. La cuenta Vigil nunca sustituye esto.

**Las claves se quedan en el dispositivo.** Cada dispositivo tiene su propio par de claves. La clave privada está protegida por el almacén de claves de la plataforma (Keychain en los dispositivos Apple, Android Keystore, DPAPI en Windows) y nunca sale del dispositivo. Keel solo guarda claves públicas.

**No hay tokens que robar.** Después del emparejamiento, cada petición va firmada por la clave del dispositivo, lleva la hora y un nonce de un solo uso, y Keel la comprueba.

**Nada se ejecuta a espaldas de Keel.** Las acciones las ejecuta Keel y quedan en el registro de auditoría de Keel. Confirmar cada acción en el dispositivo con biometría está previsto para el primer hito de Android.

| Capa | Qué la protege |
|---|---|
| Emparejamiento | Solo un código de Keel (código QR para un móvil, 120 s; código pegado para un ordenador, 5 min), un solo uso; clave de Keel fijada a partir del código; contraseña y 2FA; código de 6 dígitos comparado y aprobado por una persona en Keel |
| Conexión | Solo red privada (se recomienda Tailscale; NetBird, ZeroTier, la red local u otra VPN): Keel solo responde a Vigil desde rangos de direcciones privadas. HTTPS dentro de la tailnet con Tailscale Serve; si no, HTTP sin cifrar en la red privada, con un aviso en la app, y las peticiones siguen firmadas |
| Peticiones | Firma Ed25519 sobre método, ruta, hora, nonce y hash del cuerpo; Keel rechaza un reloj desviado más de 60 s, un nonce visto en los últimos 10 minutos, un dispositivo revocado o una firma no válida |
| Roles | Se eligen en Keel al crear el código QR: **operador** (estado, alertas, abrir el panel) o **administrador** (además túneles y delegar un ordenador) |
| Dispositivo | Clave privada sellada por el almacén de claves de la plataforma; pantallas ocultas a las capturas en Android; las contraseñas y los códigos 2FA nunca se guardan. El bloqueo de la app con biometría o PIN está previsto |
| Perder un dispositivo | Revócalo en **Ajustes → Vigil** en Keel; su clave deja de aceptarse al instante |
| Actualizaciones | Solo una versión firmada con la clave de publicación de X Delta Core, cuya mitad pública va integrada en la app; nunca una versión anterior; cada archivo se comprueba con la lista firmada antes de instalarse. En Android, el instalador del sistema pregunta primero; en iOS, la App Store instala las actualizaciones |
| Cuenta Vigil | Opcional; lista de servidores cifrada en los dispositivos (conocimiento cero); un dispositivo nuevo necesita un código de 6 dígitos comparado en dos pantallas; cada petición a la cuenta va firmada por una clave del dispositivo; nunca da acceso a un servidor |
| Auditoría | El emparejamiento, la revocación y cada acción quedan en el registro de auditoría de Keel |

El modelo de amenazas y el formato de las peticiones firmadas están en la [arquitectura](architecture.md). ¿Has encontrado una vulnerabilidad? No abras un issue público; consulta [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-es.svg" width="100%" alt="06 — Plataformas, estado"/>

| Plataforma | Forma prevista | Estado |
|---|---|---|
| **macOS** | Franja del notch con leyenda al pasar el ratón y cajón de la flota (una cápsula en pantallas sin notch); elemento en la barra de menús; sin icono en el Dock ni ventana de app | En desarrollo: escrito (franja, cajón, elemento en la barra de menús, ⌃⌥V, inicio al iniciar sesión), todavía no compilado ni probado en un Mac; imagen de disco |
| **Windows** | Cápsula negra en la parte superior central de la pantalla con leyenda al pasar el ratón y cajón de la flota; icono y menú en el área de notificación; sin ventana en la barra de tareas | En desarrollo: cápsula, cajón, área de notificación, Ctrl+Alt+V, inicio opcional con Windows, instalador, emparejamiento con un código de Keel, servidores desde el móvil o la cuenta, actualizaciones firmadas |
| **Android** | App con las pestañas Flota, Alertas, Túneles y Cuenta; lee el código QR de Keel | En desarrollo: emparejamiento por código QR, lista de servidores y página del servidor, túnel, delegación al ordenador, cuenta Vigil, actualizaciones firmadas |
| **iOS** | Igual que Android; iOS 15.5 o posterior | Más adelante |
| **Agente Vigil** (Mac o PC sin Keel) | Solo métricas, una lista corta de acciones seguras | Previsto |
| **Relay y notificaciones push** | Para servidores sin dirección pública; push cifrado | Previsto para el protocolo de emparejamiento v2 |

Vigil necesita un servidor con **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) y su módulo Vigil** (**Ajustes → Vigil**), y una red privada compartida por el servidor y tus dispositivos ([Antes de empezar](#before-you-start)).

<a name="documents"></a>
<img src="../assets/v1/sec-07-es.svg" width="100%" alt="07 — Documentos, dónde leer más"/>

| Documento | Qué cubre |
|---|---|
| [Requisitos de producto](prd.md) | Problema, usuarios, objetivos y no objetivos, funciones por plataforma, emparejamiento, túneles, acciones rápidas, roles, métricas de éxito, hitos |
| [Arquitectura](architecture.md) | Interfaz Flutter, núcleo Rust compartido, capas nativas del notch y del área de notificación, almacenes de claves, modelo de amenazas, peticiones firmadas, firmas y versiones |
| [Cuenta Vigil](account.md) | La cuenta opcional: inicio de sesión, claves, la lista de servidores cifrada, añadir un dispositivo, el buzón de entrega, límites |
| [Design system](design-system.md) | Tokens de color, tipografía, espaciado, radios y movimiento; el notch, los anillos, las fotos de las máquinas, tarjetas, botones y estados |
| [Protocolo de emparejamiento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés) | El contrato entre Vigil y XDC Keel (en el repositorio de Keel) |
| [Contribuir](CONTRIBUTING.md) | Entorno Flutter y Rust, firmas de los archivos, el CLA y las revisiones |
| [Changelog](CHANGELOG.md) · [Seguridad](SECURITY.md) | Versiones, y cómo informar de una vulnerabilidad en privado |

<a name="licence"></a>
<img src="../assets/v1/sec-08-es.svg" width="100%" alt="08 — Licencia, source-available"/>

El código es **público para que cualquiera lo lea y lo use gratis**, también dentro de una empresa, bajo la [XDC Source-Available License 1.0](../../LICENSE). No es open source: **no se puede modificar, revender, redistribuir ni ofrecer como servicio**, y no se pueden quitar las firmas del autor.

- Cada archivo de código lleva una línea de firma `XDC-SIG`, añadida con `python scripts/sign.py` y comprobada automáticamente.
- ¿Quieres proponer una mejora? Abre un pull request: firma el [CLA](CLA.md) una vez, las comprobaciones se ejecutan solas y el PR queda pendiente hasta que el autor lo revisa y lo acepta. Consulta [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» y «XDC Keel» y el logotipo identifican estos productos y no se pueden usar para otro.
- Las fotos de las máquinas vienen de [Unsplash](https://unsplash.com) bajo la Unsplash License; los fotógrafos aparecen en los créditos de [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md).

<br/>

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · imágenes generadas por <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
