<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CHANGELOG.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CHANGELOG.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/CHANGELOG.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CHANGELOG.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-changelog-es.svg" width="100%" alt="XDC Vigil · Changelog — qué cambió, versión a versión. La más reciente primero."/>

# Changelog

Vigil está en la fase **0.x** (anterior a la 1.0) y en desarrollo: todavía no se ha publicado nada. Los números siguen [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR sube con funciones nuevas o cambios que merecen tu atención, PATCH con correcciones. La más reciente va primero.

El protocolo de emparejamiento tiene su propia versión (`v` en el código QR), compartida con [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Un cambio en el protocolo se hace en los dos repositorios a la vez y se anota aquí.

## 0.1.0 · sin publicar

**Las bases: un núcleo de seguridad compartido, el protocolo de emparejamiento v1 y la documentación**
- **`vigil-core` (Rust).** Un solo núcleo para todas las plataformas con todo lo que decide si Vigil confía en un servidor: la lectura del código QR de Keel, la transcripción del emparejamiento y el código de 6 dígitos, la comprobación de la firma de identidad de Keel, las claves Ed25519 del dispositivo, las peticiones firmadas y un cliente tipado para la API de dispositivos de Keel (resumen, alertas, enlace al panel, túnel, delegación, desemparejar). HTTPS (HTTP sin cifrar solo para un panel en una red privada, con un aviso en la app), sin redirecciones, respuestas con tamaño limitado. Cualquier comprobación fallida es un error; no hay ningún camino de "continuar de todos modos".
- **Protocolo de emparejamiento v1**, tal como está fijado en `docs/vigil-pairing.md` de XDC Keel: código QR solo para el móvil, contraseña y 2FA en Keel, aprobación humana con un código de 6 dígitos, y después peticiones firmadas y de un solo uso.
- **Vectores de verificación cruzada.** `core/tests/vectors/vigil-v1.json`, producido por una implementación de referencia independiente, para que Keel y Vigil puedan demostrar que calculan la misma transcripción, el mismo código y las mismas firmas.
- **Entrega por delegación al ordenador.** El móvil emparejado entrega un servidor al ordenador por la red local, sellado con un secreto que solo se muestra en la pantalla del ordenador. Keel firma cada delegación y el ordenador comprueba esa firma (sección 6.1 del contrato de emparejamiento).
- **Puente Flutter.** El crate `flutter_rust_bridge` que expone el núcleo a la app Flutter.
- **App Flutter, primeras pantallas.** Emparejamiento leyendo el código QR de Keel, la comprobación del código de 6 dígitos, la lista de servidores con anillos, la página del servidor (abrir Keel, túnel, alertas, desemparejar) y las dos pantallas de entrega al ordenador. Semilla del dispositivo sellada por el almacén de claves de la plataforma; en Android, pantallas ocultas a las capturas. Solo tema oscuro.
- **Cuenta Vigil (opcional).** Inicio de sesión con Google o con la cuenta X Delta Core (correo electrónico, contraseña y código de verificación en dos pasos). La lista de servidores se sincroniza entre los dispositivos del usuario, cifrada en los dispositivos para que el servidor de la cuenta no pueda leerla. Un dispositivo nuevo solo se une después de que el usuario compare el mismo código de 6 dígitos en las dos pantallas y lo apruebe en un dispositivo de confianza. Un móvil que es Administrador en un servidor lo entrega a los ordenadores de la cuenta a través del buzón de la cuenta, sin red compartida; los servidores en los que es solo Operador aparecen en el ordenador como «abrir no telemóvel para autorizar». La cuenta nunca da acceso a un servidor. Consulta [account.md](account.md).
- **«Adicionar com código» en el ordenador.** Un ordenador sin móvil empareja un servidor pegando un código creado en Keel para un ordenador (válido 5 minutos, de un solo uso), y el administrador aprueba el código de 6 dígitos en Keel (sección 1.1 del contrato de emparejamiento). Un ordenador así no puede autorizar otros dispositivos.
- **Instaladores.** `Vigil-Setup-x64.exe` (por usuario, sin permisos de administrador, entrada en el menú Inicio, icono opcional en el escritorio, desinstalador), `Vigil-macOS.dmg` y `vigil-android.apk`, con enlaces de descarga estables y una sección Descargar en el README.
- **Fotos de las máquinas.** Cada servidor se muestra con una foto de su tipo (15 tipos, de Unsplash), según el `server.hardware.kind` que informa Keel. Desaparecen las imágenes dibujadas de las máquinas y el selector manual.
- **Actualizaciones firmadas.** La app consulta las GitHub Releases al arrancar e instala solo una versión más reciente que la suya, incluida en un manifiesto firmado con la clave de publicación integrada en la app, comprobando el tamaño y el SHA-256 de cada archivo. Windows y Linux se sustituyen a sí mismos y vuelven a la versión anterior si la nueva no arranca en 60 s; Android entrega el APK verificado al instalador del sistema; iOS y las compilaciones de macOS en sandbox enlazan a la tienda o a la página de la versión. Las actualizaciones siguen desactivadas hasta que se fije una clave de publicación.
- **Workflow de publicación.** Una etiqueta `vX.Y.Z` compila los archivos de Windows, macOS y Android, firma el manifiesto de actualización y publica la GitHub Release. La CI también compila la app para Windows, Android, iOS y macOS en cada cambio.
- **iOS 15.5 o posterior**, necesario para el lector de códigos QR.
- **Accesibilidad.** Los botones desactivados usan `text-2` (6.59:1) en lugar de texto al 38 %, y los botones destructivos de los diálogos usan el color crítico.
- **Capas nativas, aún no conectadas.** La franja del notch de macOS (`NSPanel`) y el icono del área de notificación de Windows, en `native/`.
- **Documentación.** README, [requisitos de producto](prd.md), [arquitectura](architecture.md), [design system](design-system.md), guía de contribución, política de seguridad, licencia, CLA y traducciones, con las imágenes generadas por `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
