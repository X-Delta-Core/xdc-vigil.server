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

> **Estado: versión 0.2.0, un prototipo en desarrollo.** Windows está compilado y funcionando; la app de Android está compilada pero todavía espera una prueba en un móvil físico; macOS está escrito pero nunca se ha ejecutado en un Mac; iOS llegará más tarde. Cada cambio en `main` publica automáticamente un prototipo sin firmar, y las etiquetas `v0.1.5` y `v0.2.0` existen en el repositorio. Lo que cambia en cada versión está en el [CHANGELOG](CHANGELOG.md). Las imágenes animadas de más abajo son **pantallas reales de la app renderizadas a partir de su código con datos de demostración** (servidores `demo-*.example`), no grabaciones de pantalla ni una flota real; las tarjetas SVG son arte de concepto temprano.

<a name="download"></a>
<img src="../assets/v1/download-es.svg" width="100%" alt="Descarga el prototipo de XDC Vigil: instalador para Windows 10 y 11, imagen de disco para macOS y APK para Android; la app para iPhone llegará más tarde por la App Store."/>

**Estos enlaces apuntan siempre a la versión más reciente.** Si alguno no se abre, la [página de versiones](https://github.com/X-Delta-Core/xdc-vigil.server/releases) muestra lo que está publicado. La imagen de disco de macOS nunca se ha probado en un Mac.

| Plataforma | Descargar | Primera instalación |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Se instala solo para tu usuario, sin permisos de administrador, con entrada en el menú Inicio y desinstalador. Si SmartScreen muestra «Windows protegió su PC», haz clic en **Más información** y luego en **Ejecutar de todas formas** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Ábrelo y arrastra **Vigil** a **Aplicaciones**. La primera vez, en macOS 14 o anterior: haz clic derecho en Vigil, elige **Abrir** y confirma. En macOS 15: intenta abrirlo una vez y luego ve a **Ajustes del Sistema → Privacidad y seguridad** y haz clic en **Abrir igualmente** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Descárgalo en el móvil y ábrelo. Si Android lo pide, permite instalar apps desde el navegador (o desde Archivos) y toca **Instalar** |
| **iPhone** | Todavía no | Fase 2, por la App Store |

- **La forma más fácil** es desde [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Abre **Ajustes → Vigil** y haz clic en **Instalar a aplicação** (instalar la app; la interfaz de Keel está en portugués). Keel muestra un código QR que descarga el APK directamente en el móvil, y los enlaces para el ordenador.
- **Prototipo, todavía sin firma de código.** Por eso Windows, macOS y Android avisan en la primera instalación. El SHA-256 de cada archivo está en `vigil-update.json`, publicado con cada versión y firmado por X Delta Core.
- **Las actualizaciones llegan dentro de la app, firmadas.** Windows las instala por sí mismo (y vuelve a la versión anterior si la nueva no arranca en 60 s) y Android las pasa al instalador del sistema. Instalarlas automáticamente es opcional. En macOS, Vigil abre la página de la versión, porque la app funciona en el sandbox de Apple. La app para iPhone se actualizará por la App Store. Los detalles están en la [arquitectura](architecture.md#updates).
- **Por ahora la app está en portugués.** Los documentos están traducidos; las pantallas de la propia app todavía no.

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

<sub>Las cinco tarjetas SVG de abajo son arte de concepto temprano generado a partir de la especificación, con datos de demostración (nombres de máquina como <code>prod-web-01</code> son ejemplos). Desde entonces la app se ha rediseñado (identidad dorada, barra de pestañas de cristal, una imagen para cada tipo de máquina); las imágenes animadas que vienen después muestran las pantallas reales.</sub>

<img src="../assets/v1/screen-notch-es.svg" width="100%" alt="El notch: un símbolo por máquina. Gris significa que todo va bien, ámbar es un aviso, coral es crítico. Al pasar el ratón aparece una leyenda con el nombre y el estado de cada máquina en una línea."/>

<img src="../assets/v1/screen-ring-es.svg" width="100%" alt="El cajón de la flota: cada máquina aparece como tres anillos concéntricos (disco, memoria, CPU) alrededor de su propia imagen. La máquina que necesita atención es más grande y está en el centro. Un hueco con línea discontinua empareja otra máquina."/>

<img src="../assets/v1/screen-server-es.svg" width="100%" alt="La página del servidor: anillos e imagen de la máquina, estado, sistema y tiempo encendido; acciones Abrir Keel, Túnel y Terminal; pestañas Rendimiento, Discos, Accesos, Servicios y Acciones; una confirmación que dice que la acción queda en el registro de auditoría de Keel."/>

<img src="../assets/v1/screen-fleet-es.svg" width="100%" alt="Análisis de la flota, abierto desde el cajón: indicadores, una tabla comparativa de todas las máquinas con barras de CPU, memoria y disco, una previsión de disco y una tendencia de CPU, en 24 horas, 7 o 30 días (los periodos están previstos)."/>

<img src="../assets/v1/screen-mobile-es.svg" width="100%" alt="La app del móvil: la pestaña Flota con la máquina que necesita atención en anillos grandes, y la pantalla de emparejamiento con el código de seis dígitos que hay que comparar con el de Keel."/>

#### Cómo se ve y cómo funciona

<sub>Pantallas reales de la app renderizadas a partir de su código con datos de demostración, no grabaciones de pantalla. Lo que ocurre en Keel (crear el código, aprobar) se describe en el texto, no está dibujado. El texto de la app está en portugués.</sub>

<table>
<tr>
<td align="center" valign="top"><img src="../assets/v1/flows/pairing-phone.gif" width="300" alt="Emparejar un móvil, con datos de demostración: la pantalla de bienvenida, el servidor encontrado a partir del código QR de Keel con el nombre del dispositivo, el código de seis dígitos a la espera de aprobación en Keel y el servidor añadido."/><br/><sub><b>Emparejar un móvil</b>: código QR de Keel, código de seis dígitos, aprobación en Keel.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/fleet-alerts-phone.gif" width="300" alt="Flota y alertas en el móvil, con datos de demostración: la frase de la flota y los anillos, la pestaña Alertas, la página de un servidor con CPU, memoria, disco y red, el gráfico de rendimiento, los sitios y sus alertas."/><br/><sub><b>Flota y alertas</b>: primero lo que necesita atención, después la página del servidor.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/update-phone.gif" width="300" alt="Actualización firmada en el móvil, con datos de demostración: hay una actualización disponible, se descarga con el progreso y después la app muestra que se ha actualizado."/><br/><sub><b>Actualización firmada</b>: comprobar, descargar, verificar, instalar.</sub></td>
</tr>
</table>

<img src="../assets/v1/flows/desktop-fleet.gif" width="100%" alt="La app del ordenador, con datos de demostración: la cápsula en la parte superior de la pantalla, el cajón de la flota con anillos y los números de la flota, la página de un servidor con sus pestañas, el diagnóstico y la tabla de análisis de la flota."/>

<sub><b>El ordenador</b> (Windows; la versión de macOS está escrita pero sin probar en un Mac): la cápsula, el cajón que se abre con un clic o con Ctrl+Alt+V, la página de un servidor y el análisis de la flota.</sub>

<img src="../assets/v1/flows/desktop-add-code.gif" width="100%" alt="Añadir un servidor en un ordenador con un código, con datos de demostración: un cajón vacío, la hoja de añadir servidor, la pantalla Adicionar com código, el código pegado, el código de seis dígitos a la espera de aprobación en Keel y el servidor añadido."/>

<sub><b>Añadir un ordenador con un código</b>: sin necesidad de móvil. El código se crea en Keel (válido 5 minutos, de un solo uso) y se pega aquí; después el código de seis dígitos se aprueba en Keel.</sub>

El diseño (colores, tipografía, los símbolos del notch, los anillos y las imágenes de las máquinas) se describe en el [design system](design-system.md). Cada máquina se muestra con una imagen de su tipo (Mac mini, VPS, Raspberry Pi y otros), elegida a partir de lo que XDC Keel detecta en el servidor.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-es.svg" width="100%" alt="03 — Emparejar, con el móvil o con un código, confirmado en Keel"/>

**Un servidor solo se puede añadir con un código que muestra el XDC Keel de ese mismo servidor:** leído como código QR con el móvil o, en un ordenador sin móvil, pegado como texto. No hay ningún campo para escribir una dirección, un token o una contraseña compartida. Sin un código de Keel no hay emparejamiento.

<img src="../assets/v1/flow-pairing-es.svg" width="100%" alt="Flujo de emparejamiento: oferta en Keel, lectura y solicitud en el móvil, verificación de la firma de Keel, aprobación humana en Keel, delegación al ordenador o un código pegado en él."/>

1. **Oferta, en Keel.** Una vez configurada la red privada (consulta [Antes de empezar](#before-you-start)), en **Ajustes → Vigil** un administrador vuelve a escribir su contraseña y su código 2FA (Keel exige que la 2FA esté activada para esto) y elige el rol del dispositivo (operador o administrador). Keel muestra un código QR válido durante **120 segundos** y de **un solo uso**.
2. **Leer y solicitar, en el móvil.** El código QR lleva la dirección del panel, el token de un solo uso y la **clave pública de identidad de Keel**. El móvil fija esa clave antes de cualquier tráfico de red, para que un proxy en medio no pueda hacerse pasar por Keel. Envía su propia clave pública Ed25519, creada en el móvil; la clave privada nunca sale del dispositivo.
3. **Verificar.** Keel responde con un código de 6 dígitos y una firma sobre todo el intercambio. El móvil comprueba la firma con la clave del código QR y se detiene si no coincide.
4. **Aprobación humana, en Keel.** El administrador compara el código del móvil con el de Keel y pulsa **Aprobar**. Una solicitud que nadie aprueba caduca a los 5 minutos.
5. **Ordenador, enlazado con un móvil o con un código.** El ordenador no tiene un paso de cámara propio. O bien se **enlaza una vez con un móvil**: Vigil en el ordenador (Ajustes, «Ligar telemóvel») muestra un código QR y el móvil lo lee (Ajustes, «Computadores»); a partir de ahí, cada servidor en el que ese móvil es **administrador** se entrega al ordenador, sellado y firmado por Keel, a través de Tailscale, sin cuenta y sin relay. O bien, sin ningún móvil, el ordenador usa **Adicionar com código** («añadir con código»): en Keel, el administrador crea un código para un ordenador (válido **5 minutos**, de un solo uso) y lo pega en Vigil, que sigue después por sí mismo los pasos 3 y 4. Un ordenador emparejado así no puede autorizar otros dispositivos. Revocar un móvil en Keel revoca también los ordenadores a los que entregó servidores.

El protocolo exacto, compartido con XDC Keel, está en [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés). Los dos repositorios implementan exactamente ese documento.

<a name="account"></a>
## 04 · Móvil y ordenador, enlazados directamente

**No hay cuenta Vigil en la versión 0.2.0.** Una cuenta en línea (inicio de sesión con Google o con X Delta Core, lista de servidores cifrada) se diseñó y se construyó en el lado del servidor, y se quitó de la app y del núcleo Rust el 9 de diciembre de 2026; la app no inicia sesión en ningún sitio y no se guarda nada sobre ti ni sobre tus servidores en los servidores de X Delta Core. El diseño se conserva en [account.md](account.md) como especificación. Lo que hace la app hoy:

<img src="../assets/v1/flows/phone-computer-link.gif" width="100%" alt="Enlazar un ordenador y un móvil, con datos de demostración: el ordenador muestra un código QR en la página Ligar telemóvel y el móvil muestra su página Computadores con el botón Ligar computador."/>

<sub>Pantallas reales de la app renderizadas a partir de su código con datos de demostración, no una grabación de pantalla. En esta demostración la página del ordenador dice «Indisponível» porque no hay un listener real.</sub>

- **Enlazar una vez.** El ordenador muestra un código QR (Ajustes, «Ligar telemóvel»); el móvil lo lee (Ajustes, «Computadores», «Ligar computador»). El ordenador escucha en el puerto TCP 47390 (o en los nueve siguientes) mientras Vigil está en marcha, y los dos deben estar en la misma red Tailscale.
- **Los servidores siguen al móvil.** Siempre que el móvil tiene un servidor en el que es **Administrador** y el ordenador todavía no lo tiene, el móvil pide al Keel de ese servidor que registre la clave propia del ordenador, sella lo que Keel firmó y se lo entrega al ordenador, que comprueba cada firma de Keel. Se ejecuta después de cada emparejamiento, cuando la app vuelve al primer plano y cada 2 minutos mientras está abierta. Los servidores en los que el móvil es solo Operador no se pueden entregar: añádelos en el ordenador con un código de Keel.
- **Quitar también sigue.** Un servidor quitado en el móvil lo revoca el ordenador en Keel y allí se olvida.
- **Firewall de Windows.** La página del enlace ofrece «Permitir na firewall»: una petición de administrador añade una regla de entrada para Vigil en los puertos 47390-47399, solo desde orígenes privados y de Tailscale.
- **Cada dispositivo guarda su propia clave y su propio acceso**, revocable en Keel. El enlace nunca da acceso por sí solo.

<a name="security-model"></a>
<img src="../assets/v1/sec-05-es.svg" width="100%" alt="05 — Modelo de seguridad, la seguridad es la arquitectura"/>

La seguridad no es una función de Vigil; es la forma en que Vigil está construido.

**Ninguna puerta nueva en el servidor, y ninguna en internet.** Vigil habla con el panel Keel que ya tienes, solo a través de tu red privada (se recomienda Tailscale). No le pide al servidor que abra nada hacia internet, y Keel rechaza las peticiones de Vigil que llegan desde internet pública.

**La confianza empieza en Keel, delante de una persona.** Añadir un servidor exige un código que se muestra dentro de Keel (como código QR, o pegado en un ordenador), la contraseña de la cuenta, el código 2FA y un administrador que aprueba el dispositivo comparando un código. Un enlace entre un móvil y un ordenador nunca sustituye esto: cada dispositivo sigue necesitando su propia clave aprobada en Keel.

**Las claves se quedan en el dispositivo.** Cada dispositivo tiene su propio par de claves. La clave privada está protegida por el almacén de claves de la plataforma (Keychain en los dispositivos Apple, Android Keystore, DPAPI en Windows) y nunca sale del dispositivo. Keel solo guarda claves públicas.

**No hay tokens que robar.** Después del emparejamiento, cada petición va firmada por la clave del dispositivo, lleva la hora y un nonce de un solo uso, y Keel la comprueba.

**Nada se ejecuta a espaldas de Keel.** Las acciones las ejecuta Keel y quedan en el registro de auditoría de Keel. Las acciones que cambian algo (reiniciar un proyecto, abrir un túnel) piden una confirmación en el dispositivo. Confirmar cada acción con biometría está previsto, no construido.

| Capa | Qué la protege |
|---|---|
| Emparejamiento | Solo un código de Keel (código QR para un móvil, 120 s; código pegado para un ordenador, 5 min), un solo uso; clave de Keel fijada a partir del código; contraseña y 2FA; código de 6 dígitos comparado y aprobado por una persona en Keel |
| Conexión | Solo red privada (se recomienda Tailscale; NetBird, ZeroTier, la red local u otra VPN): Keel solo responde a Vigil desde rangos de direcciones privadas. HTTPS dentro de la tailnet con Tailscale Serve; si no, HTTP sin cifrar en la red privada, con un aviso en la app, y las peticiones siguen firmadas |
| Peticiones | Firma Ed25519 sobre método, ruta, hora, nonce y hash del cuerpo; Keel rechaza un reloj desviado más de 60 s, un nonce visto en los últimos 10 minutos, un dispositivo revocado o una firma no válida |
| Roles | Se eligen en Keel al crear el código QR: **operador** (estado, alertas, abrir el panel) o **administrador** (además túneles, reiniciar un proyecto y entregar servidores a un ordenador) |
| Dispositivo | Clave privada sellada por el almacén de claves de la plataforma; pantallas ocultas a las capturas en Android; las contraseñas y los códigos 2FA nunca se guardan. En los móviles, un bloqueo de la app con PIN (Keel fija la longitud mínima) y biometría opcional; la app del ordenador no tiene bloqueo |
| Perder un dispositivo | Revócalo en **Ajustes → Vigil** en Keel; su clave deja de aceptarse al instante |
| Actualizaciones | Solo una versión firmada con la clave de publicación de X Delta Core, cuya mitad pública va integrada en la app; nunca una versión anterior; cada archivo se comprueba con la lista firmada antes de instalarse. En Android, el instalador del sistema pregunta primero; en iOS, la App Store instala las actualizaciones |
| Enlace móvil-ordenador | Directo a través de Tailscale, sin cuenta y sin relay; la concesión la firma Keel y se sella con un secreto que solo se muestra en el ordenador; solo un móvil Administrador se lo pide a Keel |
| Auditoría | El emparejamiento, la revocación y cada acción quedan en el registro de auditoría de Keel |

El modelo de amenazas y el formato de las peticiones firmadas están en la [arquitectura](architecture.md). ¿Has encontrado una vulnerabilidad? No abras un issue público; consulta [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-es.svg" width="100%" alt="06 — Plataformas, estado"/>

| Plataforma | Forma prevista | Estado |
|---|---|---|
| **macOS** | Franja del notch con leyenda al pasar el ratón y cajón de la flota (una cápsula en pantallas sin notch); elemento en la barra de menús; sin icono en el Dock ni ventana de app | Escrito (franja, cajón, elemento en la barra de menús, ⌃⌥V, inicio al iniciar sesión) y compilado por la CI en un runner de macOS, pero nunca ejecutado ni probado en un Mac; imagen de disco del workflow de publicación |
| **Windows** | Cápsula negra en la parte superior central de la pantalla con leyenda al pasar el ratón y cajón de la flota; icono y menú en el área de notificación; sin ventana en la barra de tareas | Compilado y funcionando: cápsula, cajón, área de notificación, Ctrl+Alt+V, inicio opcional con Windows, instalador, emparejamiento con un código de Keel, servidores desde un móvil enlazado, análisis de la flota, actualizaciones firmadas con reversión |
| **Android** | App con las pestañas Frota, Alertas y Definições; lee el código QR de Keel | App compilada; todavía falta probarla en un móvil físico: emparejamiento por código QR, flota y página del servidor, túnel, reiniciar un proyecto, bloqueo con PIN y biometría, enlace con un ordenador, actualizaciones firmadas |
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
| [Cuenta Vigil](account.md) | Especificación del módulo de cuentas del lado del servidor (la app no lo usa desde la 0.2.0): claves, cifrado, buzón, límites |
| [Design system](design-system.md) | Tokens de color, tipografía, espaciado, radios y movimiento; el notch, los anillos, las imágenes de las máquinas, tarjetas, botones y estados |
| [Protocolo de emparejamiento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés) | El contrato entre Vigil y XDC Keel (en el repositorio de Keel) |
| [Contribuir](CONTRIBUTING.md) | Entorno Flutter y Rust, firmas de los archivos, el CLA y las revisiones |
| [Changelog](CHANGELOG.md) · [Seguridad](SECURITY.md) | Versiones, y cómo informar de una vulnerabilidad en privado |

<a name="licence"></a>
<img src="../assets/v1/sec-08-es.svg" width="100%" alt="08 — Licencia, source-available"/>

El código es **público para que cualquiera lo lea y lo use gratis**, también dentro de una empresa, bajo la [XDC Source-Available License 1.0](../../LICENSE). No es open source: **no se puede modificar, revender, redistribuir ni ofrecer como servicio**, y no se pueden quitar las firmas del autor.

- Cada archivo de código lleva una línea de firma `XDC-SIG`, añadida con `python scripts/sign.py` y comprobada automáticamente.
- ¿Quieres proponer una mejora? Abre un pull request: firma el [CLA](CLA.md) una vez, las comprobaciones se ejecutan solas y el PR queda pendiente hasta que el autor lo revisa y lo acepta. Consulta [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» y «XDC Keel» y el logotipo identifican estos productos y no se pueden usar para otro.
- Las 15 imágenes de las máquinas se generaron para Vigil con un modelo de imágenes; consulta [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md), que también da los créditos del conjunto anterior de Unsplash.

<br/>

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · imágenes generadas por <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
