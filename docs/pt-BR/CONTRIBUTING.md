<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-br.svg" width="100%" alt="XDC Vigil · Contribuir — propor uma melhoria. Ambiente Flutter e Rust, assinaturas, o CLA e a revisão do autor."/>

# Contribuir para o Vigil

O código é público para qualquer pessoa ler e usar, mas **nada entra sem a aprovação do autor**. Obrigado por querer ajudar.

## Como funciona

1. Faça um **fork** do repositório e crie seu branch.
2. Abra um **pull request** para `main` com uma descrição clara do que muda e por quê.
3. **Assine o CLA** (uma vez): no seu primeiro pull request, adicione um comentário dizendo que você leu e concorda com o [CLA](CLA.md).
4. As verificações rodam automaticamente no GitHub e precisam passar: o núcleo Rust (clippy e testes), o app Flutter (bindings, `flutter analyze`, `flutter test` e builds de debug para Windows, Android, iOS e macOS), os vetores de verificação cruzada (pareamento e atualizações) e as assinaturas dos arquivos.
5. O PR fica **pendente**: o autor (`@Leonwardo`) o revisa, pode pedir mudanças e é o único que aceita ou recusa.

## Termos

- Você confirma que o código é seu e aceita o [CLA](CLA.md) e a **seção 4 da [licença](../../LICENSE)**: a X Delta Core pode usar, modificar e relicenciar sua contribuição como parte do Vigil. Você mantém a autoria.
- Não remova nem altere as linhas `XDC-SIG` no topo dos arquivos. Arquivos novos recebem a sua com `python scripts/sign.py`.
- Segurança: nunca abra um issue público para uma vulnerabilidade. Veja o [SECURITY.md](SECURITY.md).
- O protocolo de pareamento é um contrato com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) no repositório do Keel, em inglês). Uma mudança nele nunca é feita só aqui: ela sobe a versão do protocolo e entra nos dois repositórios juntos.
- Tudo o que mexe com confiança (chaves, pareamento, assinaturas, armazenamento) fica em `core/`, em Rust, com testes. A interface nunca decide se um servidor é confiável.
- Nenhuma dependência nova sem discussão prévia, principalmente em `core/`.
- Documentação: os arquivos em inglês são a referência; as traduções ficam em `docs/<idioma>/`.

## Desenvolvimento

Você precisa de **Rust** (stable, 1.75 ou mais recente), **Python 3.11+** com o pacote `cryptography` (para o script de assinaturas e os vetores de teste) e, para os apps, do **Flutter SDK 3.29 ou mais recente** (Dart 3.7), do `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) e das ferramentas de cada plataforma para a qual você compila: Xcode e CocoaPods no macOS (o app iOS precisa do iOS 15.5 ou mais recente), Visual Studio com a carga de trabalho C++ no Windows, Android Studio e o NDK para Android. No Windows, ative o **Modo de Desenvolvedor** (`start ms-settings:developers`): os plugins do Flutter precisam de links simbólicos.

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

O app Flutter fica em `app/` e chega ao núcleo pelo `flutter_rust_bridge` (o crate da ponte é `app/rust`, fixado na mesma versão da ponte que o gerador de código). Os bindings gerados não são commitados; o hook de build do Rust (`app/rust_builder`, Cargokit) é. Num clone novo:

1. Na raiz do repositório, rode `scripts/codegen.ps1` (Windows) ou `sh scripts/codegen.sh` (macOS, Linux) para gerar os bindings.
2. Em `app/`: `flutter run -d macos`, `-d windows` ou um dispositivo Android.

Depois de mudar a API Rust em `app/rust/src/api/`, rode o script de codegen de novo. O app não tem conta Vigil desde a 0.2.0; `--dart-define=VIGIL_DEMO=true` o inicia com dados de demonstração (servidores falsos `demo-*.example`, sem rede). Mais detalhes, inclusive como as versões são compiladas e assinadas, estão em `app/README.md`.

### Lançamentos (só o autor)

Uma versão é publicada com o push de uma tag `vX.Y.Z` igual ao `version:` em `app/pubspec.yaml` e ao `appVersion` em `app/lib/version.dart`. O workflow `Release` compila os arquivos para Windows, macOS e Android, assina o manifesto de atualização com a chave de release (`python scripts/release.py sign`), confere a assinatura com a chave embutida no app e publica o GitHub Release. Ele para se nenhuma chave de release estiver fixada em `core/src/update.rs`. Separadamente, cada push para o `main` que mexe em `app/`, `core/` ou nos workflows publica uma versão de protótipo automática (`v<versão>-proto.<execução>`), assinada com a chave de release quando o secret existe; só as cinco mais novas são mantidas. Veja o [SECURITY.md](SECURITY.md#release-key) sobre a chave.

| Pasta | O que contém |
|---|---|
| `core/` | `vigil-core`, o núcleo de segurança em Rust: leitura do QR, pareamento, chaves, pedidos assinados, o cliente do Keel, verificação de atualizações, testes e vetores |
| `app/` | O app Flutter (Dart), o crate Rust da ponte (`app/rust`), o hook de build Cargokit (`app/rust_builder`) e as fotos das máquinas (`app/assets/servers`) |
| `native/` | Código de plataforma que o Flutter não cobre: a janela do notch e o ícone da bandeja no Windows, compilados no runner do Windows (veja `native/README.md`). No macOS a janela do notch é `app/macos/Runner/MainFlutterWindow.swift`; a própria superfície de desktop é Flutter, em `app/lib/desktop/` |
| `tools/` | A implementação de referência em Python e os geradores de vetores |
| `scripts/` | `sign.py`, `release.py` (chave de release e manifesto de atualização) e os scripts de codegen |
| `docs/` | PRD, arquitetura, design system, traduções e as imagens do README |
| `.github/` | As verificações automáticas e o workflow de release (`workflows/`) |

### Imagens da documentação

As imagens do README são geradas, não desenhadas à mão:

| Ferramenta | O que faz |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Grava os cards SVG animados (cabeçalho, botões, seletor de idioma, títulos de seção, telas de conceito, diagramas de pareamento e de arquitetura, quadros do design system, rodapé) em `docs/assets/v1/`, em todos os idiomas da documentação, e valida cada um como XML. Os textos em inglês e em português europeu estão no script; os outros idiomas estão em `docs/assets/tools/i18n/` |

Quando as imagens mudam, suba a `VERSION` no gerador (`v1` → `v2`) e atualize os caminhos nos arquivos `.md`, para que nenhum navegador nem o cache de imagens do GitHub mostre a versão antiga.

O autor não é obrigado a aceitar nenhuma contribuição.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
