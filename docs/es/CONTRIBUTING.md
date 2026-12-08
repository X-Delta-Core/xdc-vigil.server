<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<img src="../assets/v1/lang-es-on.svg" height="30" alt="Español (esta página)"/>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-en.svg" width="100%" alt="XDC Vigil · Contributing"/>

# Contribuir a Vigil

El código es público para leer y usar, pero **nada entra sin la aprobación del autor**.

1. Haz un **fork**, crea tu rama y abre un **pull request** a `main`.
2. **Firma el [CLA](../../CLA.md)** una vez: un bot comenta en el PR y respondes con la frase que indica.
3. Las comprobaciones automáticas deben pasar: tests de Rust (`cargo test --manifest-path core/Cargo.toml`), vectores (`python tools/gen_vectors.py --check`) y firmas (`python scripts/sign.py --check`).
4. Los archivos nuevos reciben la línea `XDC-SIG` con `python scripts/sign.py`. No quites ni cambies esas líneas.
5. El autor (`@Leonwardo`) revisa y es el único que acepta o rechaza.

El protocolo de emparejamiento es un contrato con XDC Keel: nunca cambia solo aquí. Vulnerabilidades: consulta [SECURITY.md](../../SECURITY.md), nunca un issue público.

La guía completa (Flutter, Rust, carpetas, imágenes de la documentación) está en [inglés](../../CONTRIBUTING.md).

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
