<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/SECURITY.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/SECURITY.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/SECURITY.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/SECURITY.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-security-es.svg" width="100%" alt="XDC Vigil · Seguridad — infórmanos en privado. Cómo comunicar una vulnerabilidad y qué pasa después."/>

# Política de seguridad

Vigil guarda claves que pueden actuar sobre servidores. Un fallo en Vigil puede importar más que un fallo en la mayoría de las apps, así que los informes son bienvenidos y se toman en serio.

## Informar de una vulnerabilidad

**No abras un issue, una discusión ni un pull request públicos por una vulnerabilidad.**

Envía un correo a **operations@xdeltacore.com** con:

- qué está afectado (app y plataforma, `vigil-core`, el protocolo de emparejamiento o la parte de Keel) y la versión o el commit;
- los pasos para reproducirlo, o una prueba de concepto;
- qué gana un atacante y qué necesita antes (posición en la red, un dispositivo emparejado, acceso físico…);
- si quieres aparecer en los créditos, y con qué nombre.

Usa solo servidores y dispositivos de prueba. No accedas a datos que no son tuyos, no degrades los servidores de otras personas y danos un tiempo razonable para corregir el problema antes de hablar de él en público.

## Qué pasa después

1. Recibes un acuse de recibo.
2. Se reproduce el informe y se evalúa su gravedad.
3. La corrección se prepara en privado. Cuando el problema está en el protocolo de emparejamiento, se corrige en Vigil y en [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) a la vez, porque los dos implementan el mismo contrato.
4. Se publica una versión y el [CHANGELOG](CHANGELOG.md) dice qué se corrigió. Apareces en los créditos si lo deseas.

## Alcance

Dentro del alcance: las apps de este repositorio, el núcleo Rust compartido, el protocolo de emparejamiento y las peticiones firmadas tal como están implementados aquí, el actualizador y la firma de las versiones, el enlace directo entre móvil y ordenador (el código QR, la entrega sellada y su escucha en el ordenador), el módulo de cuentas de la API de X Delta Core (`Xdc.Modules.Vigil`, que la app actual no usa), el almacenamiento local de claves y de datos en caché, y todo lo que permita que un dispositivo se añada, actúe o siga emparejado sin las confirmaciones descritas en la [arquitectura](architecture.md).

Los problemas del propio XDC Keel se pueden enviar a la misma dirección.

<a name="private-network"></a>
## Red privada

Vigil habla con Keel solo a través de una red privada compartida por el servidor y los dispositivos del usuario (se recomienda Tailscale; NetBird, ZeroTier, la red local u otra VPN). Keel rechaza toda petición de Vigil que llegue desde fuera de los rangos de direcciones privadas, incluso una bien firmada, así que la API de dispositivos no es accesible desde internet pública. Un informe que llegue a una ruta de Vigil en Keel desde internet pública, o que haga que la app envíe una clave de dispositivo o una petición firmada a una dirección pública que no obtuvo del código de Keel, está dentro del alcance.

<a name="vigil-account"></a>
## Cuenta Vigil

La app no tiene cuenta Vigil desde la 0.2.0: los móviles y los ordenadores se enlazan directamente con un código QR, sin cuenta y sin relay (consulta [Flujos](../../app/README.md#flows)). El diseño de la cuenta y su módulo de servidor (`Xdc.Modules.Vigil` en xdc-api) se conservan como especificación y por si algún día vuelve. El diseño busca que un servidor de cuentas comprometido no comprometa los servidores ni la lista de servidores. Lo que debe garantizar, y lo que un informe contra ella rompería:

- **Nunca da acceso a un servidor.** El acceso a un servidor sigue necesitando el código de Keel, la contraseña de Keel y la 2FA, y un administrador que apruebe el código de 6 dígitos en Keel. Las claves de dispositivo de Keel nunca se sincronizan.
- **Conocimiento cero.** La lista de servidores se cifra en los dispositivos con una clave de bóveda que el servidor de la cuenta nunca recibe; solo ve texto cifrado, claves públicas, nombres y plataformas de los dispositivos, y el tamaño y la hora de los mensajes.
- **Ningún dispositivo silencioso.** Un dispositivo nuevo queda pendiente hasta que un dispositivo de confianza lo aprueba después de que el usuario compare el mismo código de 6 dígitos en las dos pantallas. La comparación es de compromiso y revelación (commit-then-reveal), así que el servidor no puede elegir claves que hagan coincidir los códigos.
- **Ninguna repetición.** La app rechaza una bóveda más antigua que la más reciente que ha visto (versión y época), y cada envoltura de la clave de bóveda va firmada por el dispositivo que la hizo.
- **Ningún bearer token.** Cada petición a la cuenta va firmada por la clave de cuenta del dispositivo, con una ventana de 60 segundos y un nonce de un solo uso.

Los límites se dicen con claridad: el servidor de la cuenta puede negarse a dar servicio o borrar la bóveda, y perder todos los dispositivos hace perder la bóveda. El diseño completo está en [account.md](account.md).

<a name="release-key"></a>
## Clave de publicación

Vigil solo instala una actualización si su manifiesto está firmado con la **clave de publicación** de X Delta Core (Ed25519). Cómo se gestiona esa clave:

- Se crea con `python scripts/release.py keygen <file>`, que se niega a escribir dentro del repositorio. La semilla privada solo existe en ese archivo, guardado sin conexión, y en el secreto de GitHub `VIGIL_RELEASE_KEY` que usa el workflow de publicación. Nunca se incluye en el repositorio.
- Su mitad pública está fijada en `RELEASE_KEYS` en `core/src/update.rs`, (clave de publicación 1, 2026-12-08), así que forma parte de cada compilación. Si esa lista estuviera vacía, cada compilación rechazaría cualquier actualización y una versión con etiqueta se detendría antes de compilar.
- Cambiar la clave significa publicar una versión que fije la nueva clave pública (y, durante el cambio, también la antigua), firmada con la clave antigua, antes de que las versiones se firmen con la nueva.
- Si la semilla privada puede haberse filtrado, avísanos en la dirección de arriba. Una compilación que todavía confíe en una clave filtrada debe sustituirse a mano, a partir de una versión firmada con una clave nueva.
- Las compilaciones de publicación de Android también se firman con un único keystore fijo (secretos `ANDROID_KEYSTORE_*`); Android rechaza una actualización firmada con otro.

## Versiones con soporte

Vigil está en desarrollo (0.x, versión actual 0.2.0). Las correcciones de seguridad van a la versión más reciente y llegan a las apps instaladas a través del actualizador firmado. Los instaladores no están firmados con un certificado de Authenticode ni de Apple Developer, así que Windows SmartScreen y macOS Gatekeeper avisan; los manifiestos de actualización sí están firmados con la clave de publicación.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
