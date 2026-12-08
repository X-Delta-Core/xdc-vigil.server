<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
</p>

<img src="../assets/v1/page-changelog-pt.svg" width="100%" alt="XDC Vigil · Changelog — o que mudou, versão a versão. A mais recente primeiro."/>

# Changelog

O Vigil está na fase **0.x** (antes da 1.0) e em desenvolvimento: ainda não foi lançada nenhuma versão. Os números seguem o [SemVer](https://semver.org/): `0.MINOR.PATCH`. O MINOR sobe com funcionalidades novas ou mudanças que merecem a tua atenção, o PATCH com correções. A mais recente aparece primeiro.

O protocolo de emparelhamento tem versão própria (`v` no QR code), partilhada com o XDC Keel. Uma mudança no protocolo entra nos dois repositórios ao mesmo tempo e fica registada aqui.

## 0.1.0 · por lançar

**As fundações: um núcleo de segurança partilhado, o protocolo de emparelhamento v1 e a documentação**
- **`vigil-core` (Rust).** Um só núcleo para todas as plataformas, com tudo o que decide se o Vigil confia num servidor: leitura do QR code do Keel, a transcrição do emparelhamento e o código de 6 dígitos, a verificação da assinatura de identidade do Keel, as chaves Ed25519 do dispositivo, os pedidos assinados e um cliente tipado para a API de dispositivos do Keel (resumo, alertas, ligação ao painel, túnel, delegação, desemparelhar). Só HTTPS, sem redirecionamentos, respostas com tamanho limitado. Qualquer verificação falhada é um erro; não há caminho para "continuar mesmo assim".
- **Protocolo de emparelhamento v1**, tal como fixado em `docs/vigil-pairing.md` do XDC Keel: QR code só pelo telemóvel, password e 2FA no Keel, aprovação humana com um código de 6 dígitos, e depois pedidos assinados e de uso único.
- **Vetores de verificação cruzada.** `core/tests/vectors/vigil-v1.json`, produzidos por uma implementação de referência independente, para que o Keel e o Vigil provem que calculam a mesma transcrição, o mesmo código e as mesmas assinaturas.
- **Entrega ao computador por delegação.** O telemóvel emparelhado passa um servidor ao computador na rede local, selado com um segredo que só aparece no ecrã do computador. O Keel assina cada delegação e o computador confirma essa assinatura (secção 6.1 do contrato de emparelhamento).
- **Ponte para o Flutter.** O crate `flutter_rust_bridge` que expõe o núcleo à app Flutter.
- **Documentação.** README, [requisitos de produto](../prd.md), [arquitetura](../architecture.md), [design system](../design-system.md), guia de contribuição, política de segurança, licença, CLA e traduções, com as imagens geradas por `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
