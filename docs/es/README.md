<p align="right">
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-translation-en.svg" width="100%" alt="XDC Vigil — servidores siempre a la vista. Notch en el ordenador y app en el móvil para XDC Keel. En desarrollo."/>

# XDC Vigil

**La app compañera de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server): tus servidores siempre a la vista, en el ordenador y en el móvil.** En macOS y Windows vive en el notch de la cámara (o en una pequeña cápsula negra en la parte superior de la pantalla), con un símbolo por servidor. En el móvil (primero Android, después iOS) muestra la flota, las alertas, los túneles y las acciones rápidas.

> **Estado: en desarrollo (0.1.0, sin publicar).** Todavía no hay ninguna versión para descargar. Las imágenes son ilustraciones de concepto con datos de demostración, no capturas de una app terminada.

> Esto es un resumen. La documentación completa y de referencia está en [inglés](../../README.md).

<img src="../assets/v1/screen-ring-en.svg" width="100%" alt="El cajón de la flota: cada máquina aparece como tres anillos (disco, memoria, CPU) alrededor de su imagen (ilustración de concepto con datos de demostración)."/>

## Qué hace

- **Notch:** un símbolo por máquina. Gris cuando todo va bien, ámbar para un aviso, coral para lo crítico. Pasa el ratón para leer el estado de cada una; haz clic para abrir el cajón de la flota.
- **Anillos por servidor:** disco, memoria y CPU alrededor de la imagen de la máquina; la que necesita atención aparece más grande y en el centro.
- **Página de la máquina, análisis de la flota y app en el móvil**, con acciones confirmadas en el dispositivo y ejecutadas y registradas por Keel.

## Emparejar con un código QR

Un servidor solo se puede añadir **leyendo, con el móvil, el código QR que muestra el XDC Keel de ese servidor**. No hay ningún campo para escribir una dirección, un token o una contraseña.

1. En Keel, en **Ajustes → Vigil**, un administrador vuelve a escribir su contraseña y el código 2FA y elige el rol (operador o administrador). El código QR vale **120 segundos** y es de **un solo uso**.
2. El móvil lee el código, fija la clave pública de Keel y envía su propia clave Ed25519 (la clave privada nunca sale del dispositivo).
3. El móvil comprueba la firma de Keel y muestra un código de 6 dígitos.
4. El administrador compara el código en las dos pantallas y pulsa **Aprobar** en Keel.
5. El ordenador recibe los servidores por **delegación**: muestra su propio código QR y el móvil emparejado lo registra en Keel.

El protocolo exacto está en [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en inglés).

## Seguridad

- Vigil no abre ningún puerto nuevo en el servidor.
- Claves privadas protegidas por el almacén de claves de cada plataforma; Keel solo guarda claves públicas.
- Cada petición va firmada, caduca pronto y lleva un nonce de un solo uso: no hay tokens que robar.
- Nada cambia sin confirmación en el dispositivo y registro en la auditoría de Keel. Un dispositivo perdido se revoca en Keel al instante.

Vulnerabilidades: no abras un issue público, consulta [SECURITY.md](../../SECURITY.md).

## Plataformas

| Plataforma | Estado |
|---|---|
| macOS (notch) · Windows (cápsula y área de notificación) · Android | En desarrollo |
| iOS | Más adelante |
| Agente Vigil (Mac o PC sin Keel) · relay y notificaciones push | Previsto |

## Documentos (en inglés)

[Requisitos de producto](../prd.md) · [Arquitectura](../architecture.md) · [Design system](../design-system.md) · [Changelog](../../CHANGELOG.md) · [Contribuir](CONTRIBUTING.md)

## Licencia

Código público para leer y usar gratis, también dentro de una empresa, bajo la [XDC Source-Available License 1.0](../../LICENSE). No es open source: no se puede modificar, revender, redistribuir ni ofrecer como servicio.

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
