<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-es.svg" width="100%" alt="XDC Vigil · Contribuir — propón una mejora. Entorno Flutter y Rust, firmas, el CLA y la revisión del autor."/>

# Contribuir a Vigil

El código es público para que cualquiera lo lea y lo use, pero **nada entra sin la aprobación del autor**. Gracias por querer ayudar.

## Cómo funciona

1. Haz un **fork** del repositorio y crea tu rama.
2. Abre un **pull request** a `main` con una descripción clara de lo que cambia y por qué.
3. **Firma el CLA** (una vez): en tu primer pull request, añade un comentario diciendo que has leído y aceptas el [CLA](CLA.md).
4. Las comprobaciones se ejecutan automáticamente en GitHub y deben pasar: el núcleo Rust (clippy y tests), la app Flutter (bindings, `flutter analyze`, `flutter test`, y compilaciones de depuración para Windows, Android, iOS y macOS), los vectores de verificación cruzada (emparejamiento y actualizaciones) y las firmas de los archivos.
5. El PR queda **pendiente**: el autor (`@Leonwardo`) lo revisa, puede pedir cambios y es el único que lo acepta o lo rechaza.

## Condiciones

- Confirmas que el código es tuyo y aceptas el [CLA](CLA.md) y la **sección 4 de la [licencia](../../LICENSE)**: X Delta Core puede usar, modificar y relicenciar tu contribución como parte de Vigil. Tú conservas la autoría.
- No quites ni cambies las líneas `XDC-SIG` del principio de los archivos. Los archivos nuevos reciben la suya con `python scripts/sign.py`.
- Seguridad: nunca abras un issue público por una vulnerabilidad. Consulta [SECURITY.md](SECURITY.md).
- El protocolo de emparejamiento es un contrato con [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) en el repositorio de Keel, en inglés). Un cambio en él nunca se hace solo aquí: sube la versión del protocolo y entra en los dos repositorios a la vez.
- Todo lo que toca la confianza (claves, emparejamiento, firmas, almacenamiento) va en `core/`, en Rust, con tests. La interfaz nunca decide si un servidor es de confianza.
- Ninguna dependencia nueva sin hablarlo antes, sobre todo en `core/`.
- Documentación: los archivos en inglés son la referencia; las traducciones van en `docs/<idioma>/`.

## Desarrollo

Necesitas **Rust** (stable, 1.75 o posterior), **Python 3.11+** con el paquete `cryptography` (para el script de firmas y los vectores de prueba) y, para las apps, el **Flutter SDK 3.29 o posterior** (Dart 3.7), `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) y las herramientas de cada plataforma para la que compiles: Xcode y CocoaPods en macOS (la app de iOS necesita iOS 15.5 o posterior), Visual Studio con la carga de trabajo de C++ en Windows, Android Studio y el NDK para Android. En Windows, activa el **Modo de desarrollador** (`start ms-settings:developers`): los plugins de Flutter necesitan enlaces simbólicos.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Shared core
cargo test --manifest-path core/Cargo.toml                          # with the HTTPS transport
cargo test --manifest-path core/Cargo.toml --no-default-features    # pure logic, mock transport

# Cross-check vectors (reference implementation in Python)
pip install cryptography
python tools/gen_vectors.py --check
python tools/gen_update_vector.py --check                           # update signature, same as scripts/release.py
python tools/gen_account_vectors.py --check                         # Vigil account (specification only; neither the core tests nor CI use them since 0.2.0)

# Signatures
python scripts/sign.py            # adds the XDC-SIG line to new files
python scripts/sign.py --check    # only verifies, as the CI does
```

La app Flutter está en `app/` y llega al núcleo a través de `flutter_rust_bridge` (el crate del puente es `app/rust`, fijado a la misma versión del puente que el generador de código). Los bindings generados no se incluyen en el repositorio; el hook de compilación de Rust (`app/rust_builder`, Cargokit) sí. En un clon nuevo:

1. Desde la raíz del repositorio, ejecuta `scripts/codegen.ps1` (Windows) o `sh scripts/codegen.sh` (macOS, Linux) para generar los bindings.
2. Desde `app/`: `flutter run -d macos`, `-d windows` o un dispositivo Android.

Después de cambiar la API de Rust en `app/rust/src/api/`, vuelve a ejecutar el script de codegen. La app no tiene cuenta Vigil desde la 0.2.0; `--dart-define=VIGIL_DEMO=true` la inicia con datos de demostración (servidores falsos `demo-*.example`, sin red). Hay más detalles, incluido cómo se compilan y se firman las versiones, en `app/README.md`.

### Versiones (solo el autor)

Una versión se publica subiendo una etiqueta `vX.Y.Z` igual a `version:` en `app/pubspec.yaml` y a `appVersion` en `app/lib/version.dart`. El workflow `Release` compila los archivos de Windows, macOS y Android, firma el manifiesto de actualización con la clave de publicación (`python scripts/release.py sign`), comprueba la firma con la clave integrada en la app y publica la GitHub Release. Se detiene si no hay ninguna clave de publicación fijada en `core/src/update.rs`. Aparte, cada push a `main` que toque `app/`, `core/` o los workflows publica una versión prototipo automática (`v<version>-proto.<run>`), firmada con la clave de publicación cuando existe el secreto; solo se conservan las cinco más recientes. Consulta [SECURITY.md](SECURITY.md#release-key) para la clave.

| Carpeta | Qué contiene |
|---|---|
| `core/` | `vigil-core`, el núcleo de seguridad en Rust: lectura del QR, emparejamiento, claves, peticiones firmadas, el cliente de Keel, la verificación de las actualizaciones, tests y vectores |
| `app/` | La app Flutter (Dart), su crate puente de Rust (`app/rust`), el hook de compilación Cargokit (`app/rust_builder`) y las fotos de las máquinas (`app/assets/servers`) |
| `native/` | Código de plataforma que Flutter no cubre: la ventana del notch y el icono del área de notificación de Windows, compilados dentro del runner de Windows (consulta `native/README.md`). En macOS la ventana del notch es `app/macos/Runner/MainFlutterWindow.swift`; la superficie del ordenador en sí es Flutter, en `app/lib/desktop/` |
| `tools/` | La implementación de referencia en Python y los generadores de vectores |
| `scripts/` | `sign.py`, `release.py` (clave de publicación y manifiesto de actualización) y los scripts de codegen |
| `docs/` | PRD, arquitectura, design system, traducciones y las imágenes del README |
| `.github/` | Las comprobaciones automáticas y el workflow de publicación (`workflows/`) |

### Imágenes de la documentación

Las imágenes del README se generan, no se dibujan a mano:

| Herramienta | Qué hace |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Escribe las tarjetas SVG animadas (cabecera, botones, selector de idioma, títulos de sección, pantallas de concepto, diagramas de emparejamiento y de arquitectura, láminas del design system, pie) en `docs/assets/v1/`, en todos los idiomas de la documentación, y valida cada una como XML. Los textos en inglés y en portugués europeo están en el script; los demás idiomas están en `docs/assets/tools/i18n/` |

Cuando cambien las imágenes, sube `VERSION` en el generador (`v1` → `v2`) y actualiza las rutas en los archivos `.md`, para que ningún navegador ni la caché de imágenes de GitHub muestre la versión antigua.

El autor no está obligado a aceptar ninguna contribución.

<img src="../assets/v1/footer-es.svg" width="100%" alt="XDC Vigil, de X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
