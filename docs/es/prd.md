<p align="right">
<a href="../prd.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/prd.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/prd.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/prd.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/prd.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-prd-es.svg" width="100%" alt="XDC Vigil · Requisitos de producto — lo que Vigil tiene que hacer. Problema, usuarios, objetivos, funciones por plataforma e hitos."/>

# Vigil · Requisitos de producto

| | |
|---|---|
| **Producto** | Vigil (XDC Vigil), de X Delta Core |
| **Compañero de** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), el panel de gestión instalado en cada servidor Linux |
| **Estado** | En desarrollo · versión 0.2.0 (anterior a la 1.0). Los prototipos se publican automáticamente en GitHub Releases (instaladores sin firmar para Windows, macOS y Android); existen las etiquetas `v0.1.5` y `v0.2.0`. Windows y Android son las plataformas en uso; macOS está escrito pero todavía no se ha ejecutado en un Mac; iOS llegará más tarde |
| **Fuentes** | Especificación funcional y técnica de Vigil v2.2 (interna); [protocolo de emparejamiento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés; manda en el emparejamiento y la API de dispositivos) |
| **Relacionado** | [Arquitectura](architecture.md) · [Cuenta Vigil](account.md) (diseño, no está en la app) · [Design system](design-system.md) |

Cuando este documento y el protocolo de emparejamiento no coinciden, manda el protocolo: es el contrato que implementan los dos repositorios. Los puntos marcados **v1** están cubiertos hoy por ese contrato; los marcados **necesita protocolo v2** son requisitos de producto que el contrato todavía no admite. Las secciones describen el producto tal como se especifica; donde la app de la versión 0.2.0 todavía no hace algo, el texto dice **previsto** o indica el estado actual.

## 1. Problema

Para saber si un servidor está bien, su propietario tiene que abrir un navegador, llegar al panel Keel (a menudo a través de un túnel SSH) e iniciar sesión. Nada le avisa en el momento cuando algo falla, y no hay una forma segura de actuar sobre un servidor cuando está lejos de su ordenador.

## 2. Usuarios

| Quién | Qué necesita de Vigil |
|---|---|
| Desarrolladores con uno o pocos servidores | Ver de un vistazo que producción está bien; abrir Keel rápido cuando no lo está |
| Agencias que gestionan servidores de clientes | Muchos servidores en una sola vista, agrupados por cliente; saber cuál necesita atención primero |
| Equipos de TI | Alertas que llegan a la persona adecuada, y acciones que quedan auditadas en Keel |
| Clientes de X Delta Core con contrato de mantenimiento | Una vista sencilla y fiable de los servidores que X Delta Core gestiona para ellos |

Todos los usuarios ya tienen **XDC Keel** en los servidores que quieren vigilar. Los ordenadores sin Keel se cubren más adelante con el agente Vigil (sección 5.3).

## 3. Objetivos y no objetivos

### Objetivos
1. **Responder a "¿está todo bien?" de un vistazo**, en el ordenador y en el móvil.
2. **Avisar al usuario cuando algo falla**, sin que tenga que mirar.
3. **Permitirle actuar rápido y con seguridad**: abrir Keel, abrir un túnel, reiniciar un servicio, siempre confirmado en el dispositivo y auditado en Keel.
4. **Hacer imposible añadir un servidor por error o por un atacante**: solo con un código que muestra el propio Keel de ese servidor (un código QR para un móvil, o texto pegado para un ordenador), con contraseña, 2FA y una aprobación humana.

### No objetivos
- **No es un panel web ni un servicio en la nube.** Los datos del servidor van del servidor a los dispositivos del usuario. X Delta Core no los guarda.
- **No sustituye a Keel.** Keel sigue siendo el panel completo; Vigil lo abre cuando hace falta.
- **Ninguna forma manual de añadir un servidor.** Ningún campo de dirección, ninguna entrada de token, ninguna contraseña compartida, nunca.
- **Ninguna configuración del servidor desde Vigil.** Los ajustes, despliegues, dominios y copias de seguridad se quedan en Keel.

## 4. Principios

1. **La seguridad primero.** La seguridad es la arquitectura, no una función. Cuando un requisito choca con la seguridad, gana la seguridad y el requisito cambia.
2. **Ninguna puerta nueva en el servidor.** Vigil nunca pide al servidor que abra un puerto para él, y solo habla con él a través de una red privada (se recomienda Tailscale), nunca por internet pública.
3. **Confianza solo desde Keel, delante de una persona.** Un código que se muestra dentro de Keel, contraseña, 2FA y un administrador que aprueba el dispositivo. Nada fuera de Keel, como el enlace entre móvil y ordenador, da nunca por sí solo acceso a un servidor.
4. **Las claves se quedan en el dispositivo.** Cada dispositivo tiene su propio par de claves, protegido por el almacén de claves de la plataforma. Keel solo guarda claves públicas.
5. **Nada cambia sin confirmación.** Cada acción se confirma en el dispositivo, la ejecuta Keel y queda en el registro de auditoría de Keel. Hoy la confirmación es un diálogo sencillo; confirmar cada acción con biometría está previsto.
6. **Calma por defecto.** Gris cuando todo va bien. Nada parpadea sin motivo.

## 5. Funciones por plataforma

### 5.1 Ordenador: macOS y Windows

Windows 10 y 11 están compilados, funcionando y probados. El código de macOS está escrito y la CI lo compila en runners de macOS, pero nunca se ha ejecutado en un Mac real. No hay una versión de escritorio para Linux.

El ordenador responde a la pregunta principal desde el notch de la cámara, en tres niveles de detalle. **No hay una ventana de app normal**: la franja es la app, y todo se abre desde ella.

| Nivel | Lo que ve el usuario |
|---|---|
| **1 · Notch cerrado** | Una franja negra prolonga el notch hacia los dos lados. Izquierda: un símbolo por cada cosa vigilada (punto = servidor, cuadrado pequeño = sitio publicado, punto hueco = sin contacto, punto muy pequeño = mantenimiento). Derecha: los túneles abiertos con el tiempo que les queda, y el anillo de disponibilidad de la flota. Gris cuando todo va bien, ámbar para un aviso, coral para lo crítico |
| **2 · Al pasar el ratón** | Baja una leyenda con cada símbolo, su nombre y su estado en una línea ("admin.example.com · el certificado caduca en 6 d"). Pie: "Clic para abrir · clic derecho para Ajustes" |
| **3 · Clic: el cajón de la flota** | Lo abre un clic, el icono del área de notificación o de la barra de menús, o `Ctrl+Alt+V` / `⌃⌥V`. Cabecera con un resumen de una línea, un selector Completo / Leve, **Análise** y **Definições**; cada máquina como tres anillos concéntricos (disco, memoria, CPU) alrededor de su foto, la que necesita atención más grande y en el centro; un hueco con línea discontinua para emparejar otra; en Completo, una franja de indicadores (objetivo: tarjetas para la alerta principal, el túnel activo y la actividad más reciente); una barra de búsqueda; la leyenda de los anillos. La página del servidor, el emparejamiento, el enlace con el móvil, los ajustes y el análisis se abren dentro del cajón. Bajo los números de la flota, una línea de estado muestra cuándo se actualizaron los datos por última vez, si hay un móvil enlazado, y la versión o una actualización pendiente |

Comportamiento de los estados en la franja:

| Estado | Comportamiento |
|---|---|
| Todo bien | Solo símbolos grises |
| Aviso (disco, memoria, certificado a punto de caducar) | El símbolo se vuelve ámbar y la franja muestra el motivo durante 4 s |
| Crítico (servicio parado, sitio caído) | Coral, con pulso, y un mensaje que se queda hasta que se ve; enviarlo al móvil está previsto (necesita push, protocolo v2) |
| Sin contacto | Símbolo hueco y el tiempo desde el último contacto |

**Fotos de las máquinas.** Cada máquina tiene una foto de su tipo para reconocerla de un vistazo: Mac mini, Mac Studio, Mac Pro, iMac, MacBook, portátil, sobremesa, mini PC, Raspberry Pi, NAS, VPS, nube, contenedor, móvil, o un servidor genérico cuando el tipo es desconocido. Keel detecta el tipo (`server.hardware.kind`) y un administrador puede corregirlo en Keel; Vigil sigue lo que informa Keel y no tiene selector propio. Las fotos vienen con la app; no se hace ni se envía ninguna foto de las máquinas del usuario.

**Página del servidor** (dentro del cajón, con "‹ Flota" para volver): anillos y foto, nombre, estado, modelo y sistema, tipo de conexión, tiempo encendido y temperatura; acciones principales **Abrir Keel** y **Túnel…** (el túnel de 15 minutos, administrador); **Terminal** (administrador) está previsto.

Hoy la página del servidor tiene cuatro pestañas: Desempenho, Diagnóstico, Alertas y Acesso. La tabla de abajo es el diseño objetivo, no lo que la app muestra todavía:

| Pestaña | Contenido |
|---|---|
| Rendimiento | Gráficos de CPU, memoria y red (24 h) y una tabla del sistema |
| Discos | Cada volumen con el espacio usado y libre, una previsión de cuándo se llena al ritmo actual, velocidades de lectura y escritura, salud SMART |
| Accesos | Resumen del día y los últimos accesos: sesiones de Keel, acciones hechas desde Vigil, SSH por clave, intentos rechazados con la IP de origen y el bloqueo aplicado |
| Servicios | Servicios systemd y contenedores Docker con estado, memoria, tiempo encendido y *Reiniciar* |
| Acciones | Cuadrícula de acciones rápidas (sección 8) |

Las confirmaciones aparecen en el propio cajón ("¿Reiniciar nginx en prod-web-01? Queda en el registro de auditoría de Keel."), y después el resultado. Las acciones a nivel de servicio necesitan el protocolo v2; consulta la sección 8.

**Análise**, abierto desde el cajón (hoy: una tabla con los valores actuales de cada servidor), con el objetivo de un periodo de 24 h, 7 d o 30 d: indicadores (disponibilidad, CPU media y pico, tráfico, accesos bloqueados, alertas abiertas), una tabla comparativa de todas las máquinas, tendencias de CPU de las máquinas más ocupadas, una previsión de disco ordenada por la que se llena antes, accesos por día y las IP con más intentos, alertas abiertas y túneles en uso, y un informe PDF del periodo. El historial se guarda cifrado en el dispositivo; ningún servidor de X Delta Core lo guarda.

**Otras superficies del ordenador:**
- **Área de notificación y barra de menús:** un icono en el área de notificación de Windows y en la barra de menús de macOS, con Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições y Sair do Vigil. Previsto en macOS: un panel en la barra de menús con la flota en una frase, un anillo pequeño por servidor, una lista "Te necesita" y atajos.
- **Windows y Mac sin notch:** la misma fila de símbolos en una cápsula negra centrada en la parte superior de la pantalla, siempre visible, con la misma leyenda y el mismo cajón. Atajo `Ctrl+Alt+V` (`⌃⌥V` en macOS).
- **Iniciar con el sistema:** opcional en Definições, desactivado por defecto.
- **Ajustes (hoy):** iniciar con el sistema, el enlace con el móvil, las actualizaciones y la licencia. Previsto: alertas y umbrales, apariencia (acento, densidad, métricas de los anillos, qué muestra el notch cerrado: todas las señales, solo las alertas o nada), abrir al pasar el ratón, sonido y atajo global, siempre con "restaurar valores predeterminados".
- **Primer uso (previsto):** explica el emparejamiento por código QR, pide los permisos necesarios (notificaciones; la cámara solo donde se usa una cámara) y deja elegir Completo o Ligero.
- **Modo demo** con datos ficticios, para presentaciones y capturas públicas sin exponer servidores reales.

### 5.2 Móvil: primero Android, después iOS

La app de Android está compilada y en uso; todavía falta una prueba en un móvil Android físico. iOS llegará más tarde (necesita la versión 15.5 o posterior, TestFlight o la App Store; la CI lo compila sin firmar).

El móvil tiene tres pestañas (Frota, Alertas, Definições) en una barra flotante, acento dorado, solo tema oscuro:

| Pestaña | Contenido |
|---|---|
| **Flota** (Frota) | Un campo de búsqueda, la flota en una frase, el servidor que necesita atención en anillos grandes, los demás en tarjetas pequeñas, y contadores (sitios publicados, alertas activas, servidores en contacto) |
| **Alertas** (Alertas) | Lista cronológica de las alertas de Keel. *Confirmar* y *Silenciar* están previstos (necesitan protocolo v2) |
| **Ajustes** (Definições) | Computadores (enlazar un ordenador), Código e biometria (bloqueo de la app), este dispositivo (huella de la clave), Rede privada (atajo a Tailscale), Atualizações, Serviços de IA (atajos que abren Claude, ChatGPT, Gemini y Grok en el navegador del sistema; Vigil no gestiona ningún inicio de sesión ni dato de ellos) y Sobre |

**Detalle del servidor:** anillos y foto; CPU, memoria, disco y red; procesos en ejecución; **Abrir Keel** (solo a través del túnel propio del servidor); acciones rápidas: *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (pone un reinicio en cola en Keel, tras una confirmación) y *Copiar resumo*; un gráfico del historial de CPU, memoria y disco cuando Keel lo ofrece; la lista de sitios; las alertas; el último despliegue y el estado de reinicio de los proyectos (Keel 0.9.2 o posterior); *Remover deste dispositivo*. Previsto: gráficos de 1 h, 24 h y 7 d, servicios systemd y contenedores Docker, días de los certificados HTTPS y última copia de seguridad.

**Extras de la plataforma:** bloqueo de la app con PIN y, opcionalmente, biometría (implementado en los móviles; sección 10). Previsto: widgets en la pantalla de inicio (solo lectura: estado y número de alertas); notificaciones push sin datos sensibles en el texto por defecto (**necesita protocolo v2**).

El móvil es el dispositivo que lee el código QR de Keel y que comparte servidores con los ordenadores del usuario (sección 6.3). Un ordenador sin móvil puede emparejarse directamente con un código pegado desde Keel (sección 6.3).

### 5.3 Agente Vigil: Mac y PC sin Keel (previsto)

Un agente ligero, firmado y notarizado (`.pkg` en macOS, `.msi` en Windows) para ordenadores de trabajo. Se empareja de la misma forma (el agente muestra un código QR de un solo uso), envía solo métricas (CPU, GPU, memoria, temperatura, discos, dispositivos conectados, apps principales) y permite una lista corta y fija de acciones seguras con vista previa y confirmación (vaciar cachés que se regeneran solas, vaciar la papelera, expulsar un disco, reiniciar una app). Sin túneles, sin terminal, sin acceso a archivos. Su protocolo todavía no está definido.

## 6. Emparejamiento

### 6.1 Requisitos (v1)

| # | Requisito |
|---|---|
| P1 | Un servidor se añade **solo con un código que muestra el propio Keel de ese servidor**: leído como código QR por un móvil, o pegado como texto en un ordenador sin móvil (sección 1.1 del contrato). No hay ningún campo para una dirección, IP, token o contraseña, ni ningún otro camino |
| P2 | Keel muestra el código solo a un administrador con sesión iniciada que acaba de volver a escribir su contraseña y su código 2FA, y que ha elegido el rol del dispositivo. Keel se niega a crear una oferta mientras la 2FA esté desactivada en esa cuenta |
| P3 | El código es de **un solo uso** y válido durante **120 segundos** (un código para un ordenador: **5 minutos**). Lleva la dirección del panel, el token y la **clave pública de identidad de Keel** |
| P4 | El dispositivo **fija la clave de Keel a partir del código** antes de cualquier tráfico de red y verifica la firma de Keel sobre la transcripción del emparejamiento. Si no coincide, el emparejamiento se detiene, sin forma de continuar |
| P5 | El dispositivo crea su propio par de claves **Ed25519**; la clave privada está protegida por el almacén de claves de la plataforma y nunca sale del dispositivo |
| P6 | Las dos pantallas muestran el mismo **código de 6 dígitos**. El emparejamiento solo termina después de que el administrador lo compare y pulse **Aprobar** en Keel. Las solicitudes no aprobadas caducan a los **5 minutos** |
| P7 | Keel guarda la clave pública del dispositivo, su nombre, plataforma y rol, la cuenta que lo emparejó, el móvil que lo delegó (para un ordenador), la dirección del panel y cuándo y desde qué IP se vio por última vez. Nunca una clave privada |
| P8 | Cada petición posterior va **firmada**, limitada en el tiempo y es de un solo uso (sección 10) |
| P9 | **Solo red privada.** Vigil llega a Keel solo a través de una red privada compartida por el servidor y los dispositivos del usuario: Tailscale (recomendada), NetBird, ZeroTier, la red local u otra VPN. La dirección del código de Keel es la dirección privada del servidor; Keel se niega a crear un código hasta que la red esté lista y rechaza las peticiones de Vigil que llegan desde fuera de los rangos privados. La app muestra una lista de comprobación antes de emparejar y, cuando un dispositivo está fuera de la red, lo indica y ofrece abrir o instalar Tailscale |

### 6.2 Lo que hace el usuario

1. Una sola vez: en Keel, **Ajustes → Vigil → Rede privada da aplicação**, configurar Tailscale (u otra red privada); instalar Tailscale en el móvil e iniciar sesión con la misma cuenta.
2. En Keel: **Ajustes → Vigil → Emparejar**, contraseña y 2FA, elegir el rol. Aparece un código QR.
3. En el móvil: en **Frota**, añadir un servidor, confirmar la lista de comprobación de la red privada, leer el código.
4. El móvil muestra un código de 6 dígitos. En Keel, el administrador comprueba que coincide y lo aprueba.
5. El servidor aparece en la flota del móvil.

Objetivo: del código QR al primer gráfico en **menos de 60 segundos** (sección 12).

### 6.3 Ordenador: por enlace con el móvil o con un código

**Por enlace directo con el móvil (implementado).** No hay relay ni cuenta en línea: no se guarda nada en los servidores de X Delta Core. En el ordenador, **Ligar telemóvel** muestra una vez un código QR con su clave pública, sus direcciones de Tailscale y un secreto; el ordenador escucha entonces de forma permanente mientras Vigil está en marcha (puerto TCP 47390, o uno de los nueve siguientes). El móvil lo lee una vez (**Definições › Computadores**) y lo guarda en el almacén de claves del sistema. Siempre que el móvil tiene un emparejamiento de Administrador que le falta al ordenador y el ordenador es alcanzable (misma red Tailscale), el móvil pide al Keel de ese servidor que registre la clave del ordenador (`POST /api/vigil/v1/devices`, rol de administrador); Keel decide y firma la concesión. El móvil sella las concesiones con el secreto y las envía al ordenador, que comprueba cada firma de Keel (sección 6.1 del contrato), añade los servidores y hace después su primera petición firmada a cada uno. Esto se ejecuta después de cada emparejamiento, cuando la app vuelve al primer plano y cada 2 minutos mientras está abierta. Los emparejamientos de Operador no se pueden compartir. Quitar un servidor en el móvil lo quita también en el ordenador, y revoca en Keel el acceso propio del ordenador; el ordenador informa de lo que tiene. En Windows la página del enlace ofrece **Permitir na firewall** (una petición de administrador). Keel acepta como máximo 5 ordenadores por móvil.

**Con un código («Adicionar com código»).** Para quien no tiene móvil. En Keel, el administrador elige un código para un ordenador (contraseña y 2FA como siempre) y lo copia; es válido durante **5 minutos**, de un solo uso, y es un secreto durante ese tiempo. El ordenador lo pega, fija la clave de Keel a partir de él, hace la solicitud como ordenador y muestra el código de 6 dígitos; el administrador lo aprueba en Keel. Un ordenador emparejado así es un dispositivo de primer nivel: no puede delegar servidores a otros dispositivos.

Revocar un móvil en Keel revoca también todos los ordenadores que delegó.

### 6.4 Perder un dispositivo

El usuario lo revoca en **Ajustes → Vigil** en Keel (o desde otro dispositivo emparejado, **necesita protocolo v2**). Su clave deja de aceptarse al instante. Un dispositivo también puede desemparejarse de un servidor por sí mismo (`DELETE /api/vigil/v1/devices/self`), y después borra la vinculación de ese servidor. La clave del dispositivo es la misma para todos los servidores con los que está emparejado, así que se mantiene hasta que se borran los datos de la app.

### 6.5 Cuenta Vigil (opcional)

**Estado: no está en la app.** La cuenta Vigil en línea se quitó de la app y del núcleo Rust en la 0.2.0; nada en la app inicia sesión ni sincroniza, y el enlace directo con el móvil (sección 6.3) sustituyó al buzón de la cuenta. Lo que queda es el módulo del lado del servidor (`Xdc.Modules.Vigil` en xdc-api) y el diseño en [account.md](account.md), conservados como especificación y por si algún día vuelve. Los requisitos de abajo describen ese diseño.

La cuenta Vigil mantendría la misma lista de servidores en todos los dispositivos de un usuario y llevaría la entrega del móvil al ordenador sin una red compartida. El diseño completo está en [account.md](account.md).

| # | Requisito |
|---|---|
| A1 | La cuenta es **opcional**; todas las funciones de Vigil funcionan sin ella |
| A2 | Inicio de sesión con **Google** (navegador del sistema) o con la **cuenta X Delta Core** (correo electrónico, contraseña y el código de verificación en dos pasos cuando está activado). Ningún otro proveedor |
| A3 | **Conocimiento cero:** la lista de servidores se cifra en los dispositivos con una clave de bóveda que el servidor de la cuenta nunca ve |
| A4 | Un dispositivo nuevo queda **pendiente** hasta que un dispositivo de confianza lo aprueba después de que el usuario compare el mismo **código de 6 dígitos** en las dos pantallas |
| A5 | La cuenta **nunca da acceso a un servidor**: cada dispositivo mantiene su propio emparejamiento y su propia clave de Keel, y las claves de Keel nunca se sincronizan |
| A6 | Con la app abierta, un móvil que es **Administrador** en un servidor lo delega a los ordenadores de la cuenta y lo envía a través del buzón de la cuenta; los servidores en los que es solo Operador aparecen en el ordenador como «abrir no telemóvel para autorizar» |
| A7 | Revocar un dispositivo de la cuenta rota la clave de bóveda; perder todos los dispositivos hace perder la bóveda, y la app avisa antes de empezar una nueva, vacía |

## 7. Túneles

| Requisito | Estado |
|---|---|
| **Abrir Keel** obtiene de Keel un enlace de un solo uso que inicia la sesión del usuario en el panel (válido 60 s, un solo uso). En 0.2.0 se abre solo a través del túnel propio del servidor (necesita Keel 0.9.2 o posterior): un dispositivo administrador abre antes el túnel de 15 minutos; un dispositivo operador no puede abrirlo. El enlace se abre en el navegador del sistema | v1 (`POST /api/vigil/v1/dashboard`, operador; túnel: administrador) |
| **Túnel temporal de acceso a Keel** para servidores a los que solo se llega por el propio túnel de Keel: de 5 a 120 minutos, dirección y caducidad devueltas por Keel, se puede cerrar antes | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, administrador) |
| Cada túnel abierto se ve en la franja del notch y en el cajón, con su cuenta atrás y un botón *Cerrar* | v1 (lado del cliente) |
| En el ordenador, puertos locales solo en `127.0.0.1`, nunca en otra interfaz | Requisito para cualquier reenvío local |
| Túneles a otros destinos permitidos (sitio de staging, base de datos, caché), con la lista de permitidos guardada en Keel por servidor y un rol mínimo por destino | Necesita protocolo v2 |
| En el móvil, Keel se abre en una vista segura dentro de la app, no en el navegador del sistema | Necesita protocolo v2 (el enlace de v1 está pensado para un navegador) |

## 8. Acciones rápidas

Todas las acciones las **ejecuta Keel**; Vigil solo las pide. Keel muestra y registra el resultado. En la columna *Confirmación*, "Biometría" es el objetivo: hoy las acciones que existen piden un diálogo de confirmación sencillo, y la biometría en cada acción está prevista. El móvil tiene además *Reiniciar projeto*, que pone en cola en Keel el reinicio de un proyecto (Keel 0.9.2) tras una confirmación.

| Acción | Ordenador | Móvil | Rol | Confirmación | Estado |
|---|:-:|:-:|---|---|---|
| Abrir Keel (panel completo) | Sí | Sí | Operador | Biometría | v1 |
| Abrir el túnel de acceso a Keel | Sí | Limitado | Administrador | Biometría + 2FA | v1 |
| Reiniciar un servicio systemd | Sí | Sí | Operador | Biometría | Necesita protocolo v2 |
| Reiniciar o parar un contenedor Docker | Sí | Sí | Operador | Biometría | Necesita protocolo v2 |
| Logs recientes (200 líneas) | Sí | Sí | Operador | Ninguna | Necesita protocolo v2 |
| Copia de seguridad ahora | Sí | Sí | Operador | Biometría | Necesita protocolo v2 |
| Renovar un certificado HTTPS | Sí | Sí | Operador | Biometría | Necesita protocolo v2 |
| Modo de mantenimiento | Sí | Sí | Administrador | Biometría + 2FA | Necesita protocolo v2 |
| Terminal | Sí | No | Administrador | Biometría + 2FA | Necesita protocolo v2 |
| Reiniciar el servidor | Sí | Sí | Administrador | Biometría + 2FA + escribir el nombre del servidor | Necesita protocolo v2 |

## 9. Roles

El rol se elige en Keel al crear la oferta de emparejamiento, y el dispositivo se puede revocar allí en cualquier momento. Keel no tiene forma de cambiar el rol de un dispositivo emparejado: para cambiarlo, revoca el dispositivo y vuelve a emparejarlo.

| Capacidad | Operador | Administrador |
|---|:-:|:-:|
| Ver estado, métricas y alertas | Sí | Sí |
| Abrir el panel de Keel (enlace de un solo uso) | Sí | Sí |
| Abrir y cerrar el túnel de acceso a Keel | No | Sí |
| Delegar un ordenador | No | Sí |
| Desemparejarse a sí mismo | Sí | Sí |

La especificación describe también un rol de **solo lectura** (solo estado y alertas). El protocolo v1 solo tiene operador y administrador; un rol de solo lectura necesita protocolo v2.

## 10. Requisitos no funcionales

### Seguridad (primero)
- Emparejamiento exactamente como en la sección 6. Cualquier comprobación fallida detiene el flujo; no hay "continuar de todos modos".
- Cada petición posterior al emparejamiento lleva `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` y una firma Ed25519 `X-Vigil-Signature` sobre método, ruta, hora, nonce y hash del cuerpo. Sin bearer tokens.
- Solo red privada (P9): Keel solo responde a Vigil desde rangos de direcciones privadas. HTTPS donde la red lo ofrece (Tailscale Serve); si no, HTTP sin cifrar en la red privada con un aviso visible; no se siguen redirecciones; respuestas con tamaño limitado.
- Las contraseñas y los códigos 2FA viajan hasta Keel y Vigil nunca los guarda.
- Guardado en el dispositivo, sellado por el almacén de claves de la plataforma: la clave del dispositivo y los servidores emparejados (dirección, clave de Keel fijada, id del dispositivo, rol). Previsto: preferencias y una caché de métricas recientes. Nunca se guardan: contraseñas, códigos 2FA, contenido de archivos, variables de entorno, credenciales de bases de datos.
- Bloqueo de la app (implementado solo en los móviles, no en el ordenador): un PIN cuya longitud mínima fija Keel y, opcionalmente, biometría; la app se bloquea cuando pasa a segundo plano, con un retardo creciente tras los intentos fallidos. Previsto: confirmación biométrica de cada acción y un retardo de bloqueo configurable.
- Pantallas ocultas en el selector de apps y capturas de pantalla bloqueadas en Android (`FLAG_SECURE`); copias de seguridad desactivadas.
- Previsto: un dispositivo con root o jailbreak recibe un aviso y, por defecto, no puede ejecutar acciones de administrador.
- Toda decisión de confianza vive en el núcleo Rust compartido y está cubierta por tests y vectores de verificación cruzada con Keel.

### Privacidad
- Sin analítica ni seguimiento de los datos de los servidores. Los datos de los servidores solo van a los dispositivos del usuario.
- Modo demo para cualquier captura o presentación pública.

### Rendimiento y calma
- Coste casi nulo en reposo en el ordenador: solo se vuelve a dibujar cuando llegan datos nuevos.
- Métricas cada 2 s mientras hay un cajón o una página de servidor abiertos, cada 60 s en segundo plano (objetivo; la API de v1 se consulta periódicamente, y todavía no hay sincronización en segundo plano).

### Accesibilidad
- Cada estado se indica con la forma además del color (punto, cuadrado, hueco, punto pequeño; texto en la leyenda).
- "Reducir movimiento" convierte la transformación del cajón en un fundido rápido y detiene la animación no esencial.
- Acceso con teclado al cajón y a la barra de comandos en el ordenador.

### Integridad del código
- Cada archivo de código lleva una línea de firma `XDC-SIG` (`python scripts/sign.py`), comprobada en la CI. Los instaladores **todavía no** están firmados con certificado de código (sin certificado de Windows ni cuenta de Apple Developer), así que SmartScreen y Gatekeeper avisan en la primera instalación; las compilaciones de Android usan la clave de firma de los secretos de la CI.
- **Las actualizaciones** solo se instalan si están firmadas con la clave de publicación de X Delta Core fijada en la app (fijada desde el 2026-12-08, así que las actualizaciones dentro de la app están activas), nunca a una versión anterior, y solo después de comprobar cada archivo con el manifiesto firmado. El usuario elige cuándo instalar, o activa la instalación automática donde la plataforma lo permite; una actualización en el ordenador que no arranca vuelve sola a la versión anterior. Android usa el instalador del sistema; las actualizaciones de iOS vendrán de la App Store ([arquitectura](architecture.md#updates)).

## 11. Alertas

Las reglas de alerta las **evalúa Keel**, así que no dependen de que Vigil esté abierto. Valores por defecto de la especificación:

| Regla | Condición | Gravedad |
|---|---|---|
| Servidor sin contacto | Sin contacto durante 90 s | Crítica |
| Servicio parado | Un servicio vigilado está inactivo | Crítica |
| Sitio caído | Un sitio publicado no responde 3 veces seguidas | Crítica |
| Disco casi lleno | Por encima del 90 % durante 10 min | Alta |
| Memoria agotada | Por encima del 95 % durante 5 min | Alta |
| Certificado a punto de caducar | Menos de 7 días | Alta |
| Copia de seguridad fallida | La última copia falló o tiene más de 26 h | Media |
| CPU alta | Por encima del 90 % durante 15 min | Media |
| Keel desactualizado | Más de 2 versiones por detrás | Baja |

En v1, Vigil lee las alertas recientes con `GET /api/vigil/v1/alerts`. La entrega push (cifrada de extremo a extremo, a través de un relay) y confirmar o silenciar una alerta desde Vigil **necesitan protocolo v2**. Un horario de "no molestar" con una excepción para las alertas críticas es un ajuste del lado del cliente.

## 12. Métricas de éxito

Objetivos de la especificación. Son metas con las que medir cuando la app funcione, no resultados.

| Métrica | Objetivo |
|---|---|
| Del código QR al primer gráfico | Menos de 60 s |
| Alerta crítica en el dispositivo después de que Keel la detecte | Menos de 10 s (necesita push, v2) |
| Abrir Keel desde el ordenador | Menos de 3 s |
| Puertos abiertos en los servidores por culpa de Vigil | Cero |
| Acciones ejecutadas sin confirmación ni registro de auditoría | Cero |

## 13. Hitos

Adaptados del plan de entregas de la especificación a la tecnología elegida (Flutter y un núcleo Rust compartido). Cada hito termina con una comprobación que se puede demostrar. Estado en la 0.2.0: el hito 0 está terminado; los hitos 1 y 3 están en gran parte construidos (Windows funciona; la app de Android está compilada y espera una prueba en un móvil físico); el hito 2 está escrito pero nunca se ha ejecutado en un Mac; los hitos 4 a 7 no han empezado.

| Hito | Entrega | Terminado cuando |
|---|---|---|
| **0 · Núcleo y protocolo** | `vigil-core` (QR, emparejamiento, claves, peticiones firmadas, cliente de Keel), vectores de verificación cruzada, el módulo Vigil de Keel | Un dispositivo se empareja con un servidor Keel de prueba y lee su resumen, y el registro de auditoría de Keel lo muestra |
| **1 · Android** | App del móvil: emparejamiento por código QR, Flota, Alertas, Ajustes, almacén de claves, bloqueo de la app con PIN y biometría, enlace con los ordenadores del usuario | Emparejar un servidor desde el móvil y abrir Keel desde él |
| **2 · macOS** | Franja del notch, leyenda, cajón con anillos, página del servidor, elemento y panel en la barra de menús, enlace con el móvil | Abrir el Keel de un servidor remoto en 2 clics, sin abrir ningún puerto en él |
| **3 · Windows** | Cápsula, leyenda, cajón, menú del área de notificación, Windows Hello | Paridad con macOS |
| **4 · Revisión de seguridad** | Revisión de seguridad externa y prueba de penetración del protocolo y de las apps | Ningún hallazgo crítico o alto abierto |
| **5 · Protocolo v2** | Relay para servidores sin dirección pública, push cifrado, acciones rápidas más allá de v1, rol de solo lectura, respuestas firmadas | Acordado e implementado en Vigil y Keel a la vez |
| **6 · iOS** | App de iOS y widgets | Paridad con Android |
| **7 · Agente Vigil** | Agente para Mac y PC sin Keel | Emparejar un ordenador de trabajo y ver sus métricas |

## 14. Riesgos y decisiones abiertas

| Tema | Riesgo o pregunta | Respuesta actual |
|---|---|---|
| Notch en macOS | Apple no tiene una API oficial para el notch | La propia ventana sin bordes de la app por encima de la barra de menús, colocada con las áreas superiores auxiliares de la pantalla, que deja pasar los clics fuera de la franja; una cápsula en pantallas sin notch |
| Ed25519 y almacenes de claves de hardware | El Secure Enclave solo firma con P-256; Ed25519 en Android Keystore depende del dispositivo | La semilla Ed25519 la sella el almacén de claves de la plataforma y se usa solo dentro del núcleo Rust para firmar (consulta la [arquitectura](architecture.md#keys-and-keystores)) |
| Enlace con el ordenador sin una red compartida | El enlace entre móvil y ordenador necesita que los dos dispositivos se alcancen, en la práctica en la misma red Tailscale | El contrato 6.1 cubre la delegación; el buzón de la cuenta que la llevaría a otro sitio no está en la app; un ordenador sin móvil puede emparejarse con un código de Keel |
| Autenticidad de las respuestas después del emparejamiento | v1 firma las peticiones, no las respuestas; las respuestas dependen de TLS | Propuesto para v2: Keel firma las respuestas con su clave de identidad |
| Paneles autofirmados | No se puede llegar a un panel con un certificado autofirmado | Opción para v2: llevar un hash de la clave TLS en el código QR |
| Revisión de las tiendas de apps | Las apps con terminal y túneles pueden ser cuestionadas | Terminal solo en el ordenador; en iOS, túneles solo para la vista de Keel dentro de la app |
| Perder el acceso | El usuario pierde el único dispositivo emparejado y la contraseña | Keel sigue accesible en el navegador; la recuperación se hace allí |

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
