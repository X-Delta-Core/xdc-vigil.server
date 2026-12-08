<p align="right">
<a href="../design-system.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/design-system.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/design-system.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/design-system.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/design-system.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-design-es.svg" width="100%" alt="XDC Vigil · Design system — tokens y componentes. Color, tipografía, espaciado, movimiento, el notch, los anillos y las fotos de las máquinas."/>

# Vigil · Design system

Vigil comparte la identidad de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) y de xdeltacore.com: grafito casi negro, texto marfil y el dorado como único acento. Añade lo que necesita una app de vigilancia: un conjunto tranquilo de estados, el notch, el anillo del servidor y una foto para cada máquina. Este documento es la referencia para el tema de Flutter (`app/lib/theme.dart`) y las capas nativas (`native/`). Los [requisitos de producto](prd.md) dicen qué hace cada pantalla.

**La calma es la regla.** Gris cuando todo va bien. El color solo aparece cuando algo necesita al usuario, y nada se mueve ni parpadea sin motivo.

Donde la app todavía no sigue una parte de este documento, la sección [En la app hoy](#in-the-app-today) lo indica.

<a name="colour"></a>
## Color

<img src="../assets/v1/ds-palette-es.svg" width="100%" alt="Tokens de color de Vigil: superficies, texto y acento dorado, y los cinco estados."/>

<a name="dark-default"></a>
### Oscuro (por defecto)

La segunda columna es la constante en `VigilColors` (`app/lib/theme.dart`); un guion significa que la app todavía no usa el token.

| Token | `VigilColors` | Valor | Uso |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Fondo de la ventana y de la app |
| `surface` | `surface` | `#0D1113` | Tarjetas, hojas, botones secundarios, paneles de información |
| `surface-2` | `surface2` | `#12171A` | Tarjetas elevadas, campos de entrada, la pantalla detrás del notch en las ilustraciones |
| `line` | `line` | `#1E2529` | Bordes, separadores, cuadrícula de los gráficos, pistas de los anillos en la app |
| `line-strong` | `line2` | `#2B3338` | Bordes de los botones secundarios, casillas del código de emparejamiento |
| `notch` | `notch` | `#000000` | La franja del notch, la cápsula y el cajón. Siempre negro puro, en todos los temas, para que se fundan con el notch físico |
| `text` | `text` | `#ECEFEC` | Texto principal |
| `ivory` | `ivory` | `#C9CED0` | El anillo de memoria |
| `text-soft` | (literal en `InfoPanel`) | `#C6CCC8` | Texto de cuerpo en tarjetas y paneles de información |
| `text-2` | `muted` | `#8C9699` | Texto secundario, símbolos en reposo |
| `gold` | `gold` | `#DFBD72` | Acento: botón principal, etiquetas de paso, anillo de CPU, enlaces, progreso, anillo de foco |
| `gold-light` | - | `#F0D69F` | Texto dorado sobre superficies oscuras, resaltados (imágenes de la documentación) |
| `gold-deep` | - | `#A58D62` | Extremos de degradados, etiquetas doradas discretas (imágenes de la documentación) |
| `on-gold` | `goldInk` | `#14110A` | Texto sobre un relleno dorado |

<a name="states"></a>
### Estados

| Token | `VigilColors` | Oscuro | Claro (previsto) | Significado |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` salvia | `#087A52` | Operativo; el anillo de disco |
| `warn` | `warn` | `#E7B75F` ámbar | `#8F5F00` | Aviso: disco, memoria, certificado a punto de caducar. Sustituye cualquier color de anillo a partir del 85 % |
| `crit` | `critical` | `#F4AFA3` coral | `#B3412F` | Crítico: servicio parado, sitio caído, servidor inaccesible |
| `maint` | `maintenance` | `#8FA8C8` azul pizarra | `#3F6390` | Mantenimiento, alertas silenciadas |
| `idle` | `muted` | `#8C9699` | `#5D6678` | Todo bien en el notch: los símbolos son grises, no verdes. También "sin contacto" (hueco) |

La franja del notch de macOS (`native/macos/NotchPanel.swift`) repite estos valores en Swift: `idle` `#8C9699` para "ok" y "unknown", `warn` `#E7B75F`, `crit` `#F4AFA3`, y `gold` `#DFBD72` para el anillo de la flota.

En el notch, **todo bien es gris**. El verde se usa para "operativo" en páginas y chips, nunca como señal constante en la franja.

<a name="light-planned"></a>
### Claro (previsto)

Hoy la app solo incluye el tema oscuro (`vigilTheme()` se construye con `Brightness.dark`). Estos son los valores del tema claro cuando se añada: en el móvil como opción, y en el ordenador siguiendo al sistema. La franja del notch, la cápsula y el cajón siguen siendo negros en todos los temas.

| Token | Valor | Origen |
|---|---|---|
| `bg` | `#F2F4F7` | Tema claro de Keel |
| `surface` | `#FFFFFF` | |
| `surface-2` | `#F7F8FA` | |
| `line` | `#DDE2E7` | |
| `text` | `#12171A` | |
| `text-2` | `#5D6678` | Texto secundario del tema claro de Keel |
| `gold` | `#8A6A2C` | Acento X Delta Core de Keel en modo claro |
| `on-gold` | `#FFFFFF` | |

<a name="contrast"></a>
### Contraste

Comprobado con la fórmula de WCAG 2.1 sobre cada fondo en el que se dibuja el color. Todos los colores de texto, iconos y estados de arriba alcanzan al menos **4.5:1** (WCAG AA para texto normal; 3:1 es el mínimo para texto grande e iconos).

| Par (oscuro) | Relación |
|---|---|
| `text` sobre `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` sobre `surface` | 11.63 |
| `text-2` sobre `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` sobre `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` sobre `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` sobre `gold` | 10.46 |
| `ok` / `warn` / `crit` / `maint` sobre `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` sobre `notch` | 11.43 / 11.34 / 11.51 |
| Texto del chip de estado sobre su propio relleno al 10 % (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Par (claro, previsto) | Relación |
|---|---|
| `text` sobre `bg` / `surface` | 16.38 / 18.05 |
| `text-2` sobre `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` sobre `bg` / `surface` (el más bajo del tema claro) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) sobre `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` sobre `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` y `line-strong` son decorativos (de 1.2:1 a 1.6:1): ninguna información puede depender solo de ellos. El valor de un anillo lo transmiten su arco de color y el número de debajo, no la pista; un botón se identifica por su etiqueta, no por su borde.

El texto de los botones deshabilitados usa `text-2` (`disabledForegroundColor` en el tema `OutlinedButton` de la app), 6.59:1 sobre `bg`. El valor por defecto de Flutter, el 38 % de `text`, solo llega a unos 3.2:1 y no se usa.

<a name="type"></a>
## Tipografía

<img src="../assets/v1/ds-type-es.svg" width="100%" alt="Tipografía de Vigil: Manrope para la interfaz, Fraunces en cursiva para las palabras destacadas, JetBrains Mono para los valores técnicos, y la escala de tamaños."/>

| Familia | Uso | Pesos |
|---|---|---|
| **Manrope** | Todo en la interfaz | 800 títulos, 700 etiquetas y botones, 600 secundario, 400 cuerpo |
| **Fraunces italic** | Una palabra destacada en un título, en dorado ("Cada máquina, *un anillo*"). Nunca para texto de cuerpo | 500 |
| **JetBrains Mono** | Valores técnicos: porcentajes, IP, versiones, puertos, el código de emparejamiento, cuentas atrás | 600, 400 |

| Nivel | Tamaño / interlineado | Uso |
|---|---|---|
| Display | 34 / 40 | Títulos de ventana, la frase de la flota en el móvil |
| Title | 28 / 34 | Títulos de página |
| Heading | 20 / 26 | Nombre de la máquina en su página, títulos de tarjeta |
| Body | 15 / 22 | Texto |
| Caption | 13 / 18 | Leyendas, celdas de tabla, filas de la leyenda del notch |
| Kicker | 11.5 / 14, mayúsculas, espaciado 2.6 px, 700 | Etiquetas de sección y de paso encima de los títulos (`Eyebrow` en la app) |

Nada por debajo de **11 px**. Los números en tablas y anillos usan cifras tabulares.

Las tres familias se usan hoy en las imágenes de la documentación. La app todavía no las incluye: usa la fuente por defecto de la plataforma y la familia genérica `monospace`, con los pesos y tamaños de arriba.

<a name="spacing-radius-size"></a>
## Espaciado, radio, tamaño

| Token | Valores |
|---|---|
| Espacio (base de 4 px) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Radio | `6` chips dentro de filas · `12` controles, mosaicos, las esquinas inferiores de la franja del notch · `14` paneles de información, filas de lista, casillas del código de emparejamiento · `16` botones en la app, tarjetas · `20` ventanas y tarjetas grandes (la `Card` de la app) · `28` esquinas inferiores del cajón · `pill` interruptores, chips de estado |
| Altura de control | `28` compacto · `36` por defecto · `44` táctil (objetivo táctil mínimo en el móvil y en pantallas táctiles) · `54` botones a todo el ancho en el móvil |
| Franja del notch | Tan alta como el notch físico (32 px para la cápsula en pantallas sin notch); cada máquina, una foto de 18 px más una marca de estado de 9 px, separadas 6 px |
| Iconos | 16 px con trazo de 1.6 px, extremos y uniones redondeados |

<a name="motion"></a>
## Movimiento

| Token | Valor | Uso |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Por defecto para cada transición |
| `spring-open` | unos 320 ms, ligero rebote | El cajón abriéndose desde el notch; Completo y Ligero transformándose el uno en el otro |
| `fast` | 150 ms | Hover, pulsación, cambio de pestaña |
| `ring-draw` | de 1.2 a 1.6 s, `ease` | Los anillos se dibujan al mostrarse por primera vez; las actualizaciones posteriores se animan hasta el nuevo valor en 700 ms |
| `warn-hold` | 4 s | Cuánto tiempo muestra la franja el motivo de un aviso nuevo |
| `crit-pulse` | 1.1 s en cada sentido, ease in and out | Un símbolo crítico pasa de opacidad completa al 45 % y vuelve hasta que se ve (`NotchPanel.swift`, `StatusDot`) |

Con **reducir movimiento** activado: el cajón y el selector Completo / Ligero pasan a ser un fundido de 150 ms, los anillos aparecen directamente en su valor, y el símbolo crítico deja de latir y se queda totalmente coral (la franja del notch ya lee el ajuste del sistema). Los gráficos se actualizan sin deslizarse.

<a name="components"></a>
## Componentes

<img src="../assets/v1/ds-components-es.svg" width="100%" alt="Componentes de Vigil: símbolos del notch, el anillo del servidor, la franja del notch, botones y chips de estado."/>

<a name="notch-glyphs"></a>
### Símbolos del notch

| Símbolo | Significa | En la franja del notch hoy |
|---|---|---|
| Foto redonda del tipo de máquina, 18 px, con un anillo de 1.2 px en el color del estado, seguida, 3 px después, de su marca de estado | Un servidor | Sí; la foto se atenúa al 55 % cuando está sin contacto |
| Marca de estado, caja de 9 px: punto relleno (7 px) | Todo bien, en `idle` | Sí |
| Marca de estado: triángulo | Aviso, en `warn` | Sí |
| Marca de estado: rombo, con pulso | Crítico, en `crit` | Sí |
| Marca de estado: punto hueco (7 px, trazo de 1.2 px) | Sin contacto, en `idle` | Sí |
| Cuadrado redondeado, 6 px | Un sitio publicado (respuesta HTTP y certificado) | Previsto |
| Punto pequeño, 3.6 px | En mantenimiento, alertas silenciadas | Previsto |
| Candado dorado + cuenta atrás (mono) | Un túnel abierto y el tiempo que le queda | Previsto |
| Anillo pequeño, 11 px, trazo de 1.6 px | Disponibilidad de la flota en 30 días | Dibujado en `gold` con un valor fijo; todavía sin datos |

La **forma** del símbolo dice qué es y su **color** dice cómo está (`idle`, `warn`, `crit`, `maint`), así que un estado nunca se indica solo con el color. La leyenda al pasar el ratón repite cada símbolo con el nombre y el estado en palabras. Las marcas de estado siguen esta regla: cada estado tiene su propia forma además de su color (`StateMark` en `native/macos/NotchPanel.swift`; las mismas formas son el `StatusDot` de la app en `app/lib/widgets/rings.dart`, dibujado en una caja 1.35 veces su tamaño, que además da el estado en palabras a los lectores de pantalla). Si falta una foto en la compilación, la marca de estado se muestra sola. La franja de macOS con estas marcas todavía no se ha compilado; necesita un Mac.

<a name="notch-strip-legend-and-drawer"></a>
### Franja del notch, leyenda y cajón

- **Franja:** negro `notch`, prolonga el notch físico hacia los dos lados (110 px a cada lado) con esquinas inferiores redondeadas de 12 px; símbolos a la izquierda, túneles y el anillo de la flota a la derecha. En pantallas sin notch, el mismo contenido en una cápsula negra de 260 por 32 px, centrada arriba. En Windows la cápsula está prevista; hoy hay un icono en el área de notificación.
- **Leyenda (prevista):** baja al pasar el ratón; una fila por símbolo (símbolo, nombre en 700, "· estado" en el color del estado); pie "Clic para abrir · clic derecho para Ajustes".
- **Cajón (previsto):** negro `notch`, borde de 1 px `line`, esquinas inferiores de 28 px. Cabecera con el resumen de la flota y el selector Completo / Ligero; anillos; en modo Completo, indicadores y tarjetas; barra de comandos; leyenda de los anillos.

<a name="server-ring"></a>
### Anillo del servidor

<img src="../assets/v1/screen-ring-es.svg" width="100%" alt="El cajón de la flota con los anillos de los servidores (ilustración de concepto con datos de demostración)."/>

- Tres anillos concéntricos, de fuera hacia dentro: **disco** (`ok` salvia), **memoria** (`ivory`), **CPU** (`gold`). Cada uno empieza en las 12 y avanza en el sentido de las agujas del reloj.
- Cualquier anillo al **85 % o más se vuelve `warn` ámbar**. Una máquina crítica o sin contacto muestra un tratamiento `crit` o hueco en su foto y en su etiqueta; los anillos siguen mostrando los últimos valores conocidos.
- Pista: `line` en la app (las ilustraciones de la documentación la dibujan en `line-strong` al 55 % de opacidad). Extremos redondeados en el arco del valor.
- Tamaños en la app (`ServerRings`): una caja cuadrada, de 132 px por defecto; trazo del 4.5 % de la caja; cada anillo 1.7 trazos dentro del anterior; la foto de la máquina, recortada en círculo, del 56 % del ancho de la caja. Las ilustraciones usan radio 46 con trazo de 4.6 px para los anillos pequeños y radio 70 con 6 px para la máquina que necesita atención.
- La **foto de la máquina** va en el centro. Debajo del anillo: nombre (700), sistema (`text-2`), los tres valores en mono, y el motivo de un aviso en `warn`.

<a name="machine-photos"></a>
### Fotos de las máquinas

Cada máquina se muestra con una **foto de su tipo**, el `server.hardware.kind` que informa Keel: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, y `unknown` para cualquier otro. Keel detecta el tipo y un administrador puede corregirlo en Keel; Vigil no tiene selector propio. Las fotos están en `app/assets/servers/<kind>.jpg`, de 1200 px de ancho, sin metadatos, de Unsplash bajo la Unsplash License (créditos en `app/assets/servers/CREDITS.md`). `vps`, `container` y `cloud` muestran un centro de datos, porque la máquina real no se puede ver.

- La foto es la misma para todos los estados; el estado lo transmiten el anillo y la etiqueta que la rodean.
- Se recorta en círculo dentro de los anillos y en la franja del notch, o en un rectángulo con radio 14 en los demás sitios, y se decodifica al tamaño en que se muestra.
- A su lado, una línea nombra la máquina: el tipo y el proveedor o el fabricante y el modelo ("VPS · Hetzner", "Mac mini · Macmini9,1").
- Si una foto no se puede cargar, ocupa su lugar una forma del mismo tamaño en color `line`.

<img src="../assets/v1/ds-devices-es.svg" width="100%" alt="Biblioteca de imágenes de máquinas: portátil, Mac mini, sobremesa, servidor en rack, VPS y placa."/>

Las imágenes de la documentación no incluyen las fotos: usan en su lugar seis dibujos de línea de un solo color (portátil, Mac mini, sobremesa, servidor en rack, VPS, placa), con trazo de 1.4 px, extremos y uniones redondeados, en `gold`, o en `warn` cuando la máquina tiene un aviso.

<a name="cards-and-tiles"></a>
### Tarjetas y mosaicos

- **Tarjeta:** `surface`, 1 px `line`, radio 20 (el `CardTheme` de la app), sin elevación. Relleno interior de 18 a 24.
- **Panel de información:** `surface`, 1 px `line`, radio 14, relleno interior 14; un icono de 18 px en un color de estado y texto `text-soft` de 12.5 px (`InfoPanel`).
- **Mosaico de indicador:** `surface`, radio 12; etiqueta en caption 700 `text-2`, calificador ("30 d", "hoy") en `gold-deep`, valor en heading 800. Un valor en color de estado solo cuando necesita atención.
- **Etiqueta de concepto y demo:** una píldora dorada "CONCEPTO · DATOS DE DEMOSTRACIÓN" en cada ilustración y en el modo demo.

<a name="buttons"></a>
### Botones

| Tipo | Aspecto | Uso |
|---|---|---|
| Principal | Relleno `gold`, texto `on-gold` 15 px 800, radio 16, 54 px de alto y a todo el ancho en el móvil (`FilledButton`) | Uno por vista: **Abrir Keel**, **Continuar**, **Emparejar** |
| Secundario | Relleno `surface`, borde `line-strong`, `text` 15 px 700, misma forma (`OutlinedButton`) | Túnel…, Terminal, Cancelar |
| Discreto | Solo texto, `gold` (o `text-2` para "‹ Flota") | "‹ Flota", enlaces |
| Destructivo | Aspecto secundario con texto `crit`; nunca el foco por defecto. En los diálogos, un botón de texto en `crit` (10.40:1 sobre `surface`) | Reiniciar servidor, Revocar, Quitar (desemparejar) |

En el ordenador, los botones compactos son píldoras de 36 px de alto, como en las ilustraciones.

En una confirmación destructiva el foco empieza en **Cancelar**, para que un Enter accidental no confirme.

<a name="status-chips"></a>
### Chips de estado

Píldora de 20 px de alto, texto de 10.5 px 700 con espaciado de 0.8 px, color de estado con relleno al 10 % y borde al 35 %: **Operativo**, **Aviso**, **Crítico**, **Mantenimiento**.

<a name="tabs-and-toggles"></a>
### Pestañas e interruptores

Pestañas en píldora: la activa con texto `gold` sobre un relleno dorado al 14 % con un borde dorado al 40 %; las inactivas en `text-2`. Los selectores Completo / Ligero y de periodo (24 h · 7 d · 30 d) usan el mismo aspecto segmentado.

<a name="pairing-code"></a>
### Código de emparejamiento

El código de 6 dígitos se muestra en dos grupos de tres. En la app (`pair_screen.dart`) cada dígito tiene su propia casilla: 46 por 62 px, relleno `surface`, borde `line-strong`, radio 14, el dígito en mono 28 px 500 en `text`, con un espacio de 14 px entre los grupos y la instrucción encima: compara el código con el que se muestra en Keel y apruébalo allí. Las ilustraciones muestran el aspecto previsto: `042 917` en JetBrains Mono 600, `gold`, en una tarjeta con borde dorado.

<a name="vigil-account-device-approval-and-desktop-code"></a>
### Cuenta Vigil, aprobación de dispositivos y código del ordenador

Tres pantallas añadidas con la cuenta opcional y el código del ordenador (`account_screen.dart`, `desktop_code_screen.dart`). Usan los mismos tokens y componentes que el resto de la app; lo que tienen de específico:

- **Código de la cuenta (`SasCode`).** El código de 6 dígitos que muestran tanto el dispositivo nuevo como el que lo aprueba, en una línea en dos grupos (`123 456`), mono 44 px 800, `gold`, espaciado entre letras 6 (10.54:1 sobre `surface`). Debajo, una sola instrucción: comprueba que el otro dispositivo muestra exactamente el mismo código antes de aprobar allí. El dispositivo que aprueba ofrece **Os códigos são iguais · Aprovar** (principal) y **Recusar** (secundario). El código de emparejamiento de Keel mantiene las casillas de los dígitos de arriba, porque el usuario lo compara con la pantalla de Keel, no con otro dispositivo Vigil.
- **Botones de inicio de sesión.** El botón de Google sigue el propio botón oscuro de Google: relleno `#131314`, borde `#8E918F`, texto `#E3E3E3` 16 px 600 (14.47:1), la marca de Google de cuatro colores, los 54 px de alto y el radio 16 de la app. El botón de X Delta Core es un botón secundario. No hay ningún otro proveedor.
- **Icono de la cuenta** en la barra superior de la lista de servidores, con una insignia `gold` cuando un dispositivo nuevo espera aprobación.
- **Estado de la sincronización:** una tarjeta con un icono de nube en `ok` (sincronizado, con la hora) o `warn` (todavía sin sincronizar).
- **En otros dispositivos:** debajo de los servidores emparejados, un antetítulo "Noutros dispositivos" y una fila por cada servidor que solo tienen otros dispositivos de la cuenta: un icono de servidor en `text-2`, el nombre, "host · em <devices>" y un candado. En un ordenador, la fila añade "a chegar do telemóvel" cuando el móvil es Administrador, o "abrir no telemóvel para autorizar" cuando no lo es. Estas filas no tienen estado y no hacen nada al tocarlas.
- **Entregas a los ordenadores** (móvil): una fila por servidor y ordenador, con un icono de estado: check en `ok` (entregado), reloj en `gold` (en espera), bloqueo en `text-2` (solo Operador), error en `crit` (fallido), y el motivo en palabras.
- **Pantalla del código del ordenador:** antetítulo, titular, los pasos para crear el código en Keel, un campo de texto para el código (`vigil://pair?...`) con un botón **Colar** (pegar), el nombre del dispositivo y **Continuar**; después, el código de emparejamiento de Keel de arriba mientras se espera la aprobación de Keel; después, "Servidor adicionado." con una nota de que este ordenador no puede autorizar otros dispositivos.
- **Los avisos** usan un panel de información en `warn` (perder todos los dispositivos hace perder la lista cifrada); las acciones destructivas de la cuenta (quitar un dispositivo, borrar la cuenta, empezar de cero) usan texto `crit` y un diálogo de confirmación.

<a name="confirmation"></a>
### Confirmación

Previsto: una hoja integrada en el cajón o una hoja inferior en el móvil: qué va a pasar ("¿Reiniciar nginx en prod-web-01?"), dónde queda registrado ("Queda en el registro de auditoría de Keel"), y después la petición de biometría. Las acciones críticas añaden el código 2FA y, para reiniciar un servidor, escribir su nombre. Hoy la app pide un diálogo de confirmación antes de desemparejar un servidor y antes de las acciones destructivas de la cuenta.

<a name="iconography"></a>
## Iconografía

Iconos de 16 px con trazo de 1.6 px y extremos redondeados, centrados, en `gold` o en el color de texto actual: QR, móvil, portátil, escudo, candado, llave, cuadrícula, check, servidor, documento, ojo. Ningún icono relleno salvo la marca de X Delta Core.

<a name="writing"></a>
## Redacción

- Frases cortas y sencillas. Di qué ha pasado y qué hacer: "api-eu-01 · disco 86 %", no "Umbral de uso de disco superado".
- La flota en una frase: "Todo bien, salvo api-eu-01 con el disco al 86 %."
- Nombra el lugar donde se registra una acción: "Queda en el registro de auditoría de Keel."
- Sin signos de exclamación, sin emojis.

<a name="in-the-app-today"></a>
## En la app hoy

La versión 0.1.0 sigue exactamente los tokens de color (`app/lib/theme.dart` y `native/macos/NotchPanel.swift` contienen los valores de las tablas de arriba). Estas partes de este documento todavía no están construidas:

- el tema claro (la app solo es oscura);
- las fuentes Manrope, Fraunces y JetBrains Mono (la app usa la fuente de la plataforma y `monospace`);
- el cajón de la flota, las pestañas e interruptores, los chips de estado, los mosaicos de indicadores y la hoja de confirmación;
- en la franja del notch: la leyenda al pasar el ratón, los símbolos de sitio, mantenimiento y túnel, y los datos en directo del anillo de la flota;
- la cápsula de Windows (Windows tiene un icono en el área de notificación);
- el estado `maint`, que está definido pero todavía no se muestra en ningún sitio.

Correcciones de accesibilidad ya incluidas en la app: el texto de los botones deshabilitados en `text-2` (6.59:1 en lugar de unos 3.2:1), el botón destructivo del diálogo de desemparejar en `crit`, y una forma para cada estado (punto, triángulo, rombo, punto hueco) en la franja del notch y en las marcas de estado de la app, para que ningún estado se indique solo con el color.

<a name="source-of-the-visuals"></a>
## Origen de las imágenes

Las láminas de esta página y todas las imágenes del README las genera `docs/assets/tools/build_docs_assets.py` a partir de los mismos valores que se enumeran aquí (consulta `docs/assets/tools/xdc_style.py`), en todos los idiomas de la documentación. Cuando cambie un token, cámbialo a la vez en `xdc_style.py`, en `app/lib/theme.dart` y en `native/macos/NotchPanel.swift`.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
