<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-pt.svg" width="100%" alt="XDC Vigil · Contribuir — propor uma melhoria. Ambiente Flutter e Rust, assinaturas, o CLA e a revisão do autor."/>

# Contribuir para o Vigil

O código é público para qualquer pessoa ler e usar, mas **nada entra sem a aprovação do autor**. Obrigado por quereres ajudar.

## Como funciona

1. Faz **fork** do repositório e cria o teu ramo.
2. Abre um **pull request** para `main` com uma descrição clara do que muda e porquê.
3. **Assina o CLA** (uma vez): no teu primeiro pull request, acrescenta um comentário a dizer que leste e aceitas o [CLA](CLA.md).
4. As verificações correm automaticamente no GitHub e têm de passar: o núcleo Rust (clippy e testes), a app Flutter (ligações, `flutter analyze`, `flutter test` e compilações de depuração para Windows, Android, iOS e macOS), os vetores de verificação cruzada (emparelhamento e atualizações) e as assinaturas dos ficheiros.
5. O PR fica **pendente**: o autor (`@Leonwardo`) revê, pode pedir alterações e é o único que aceita ou recusa.

## Termos

- Confirmas que o código é teu e aceitas o [CLA](CLA.md) e a **secção 4 da [licença](../../LICENSE)**: a X Delta Core pode usar, modificar e relicenciar a tua contribuição como parte do Vigil. A autoria continua a ser tua.
- Não removas nem alteres as linhas `XDC-SIG` no topo dos ficheiros. Os ficheiros novos recebem a sua com `python scripts/sign.py`.
- Segurança: nunca abras um issue público para uma vulnerabilidade. Vê [SECURITY.md](SECURITY.md).
- O protocolo de emparelhamento é um contrato com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) no repositório do Keel, em inglês). Nunca muda só aqui: sobe a versão do protocolo e entra nos dois repositórios ao mesmo tempo.
- Tudo o que toca em confiança (chaves, emparelhamento, assinaturas, armazenamento) fica em `core/`, em Rust, com testes. A interface nunca decide se um servidor é de confiança.
- Sem dependências novas sem discussão prévia, sobretudo em `core/`.
- Documentação: os ficheiros em inglês são a referência; as traduções ficam em `docs/<língua>/`.

## Desenvolvimento

Precisas de **Rust** (estável, 1.75 ou mais recente), **Python 3.11+** com o pacote `cryptography` (para o script de assinaturas e os vetores de teste) e, para as apps, do **SDK do Flutter 3.29 ou mais recente** (Dart 3.7), do `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) e das ferramentas de cada plataforma para que compilas: Xcode e CocoaPods no macOS (a app iOS precisa do iOS 15.5 ou mais recente), Visual Studio com a carga de trabalho C++ no Windows, Android Studio e o NDK para Android. No Windows, ativa o **Modo de Programador** (`start ms-settings:developers`): os plugins do Flutter precisam de ligações simbólicas.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Núcleo partilhado
cargo test --manifest-path core/Cargo.toml                          # com o transporte HTTPS
cargo test --manifest-path core/Cargo.toml --no-default-features    # só lógica, transporte simulado

# Vetores de verificação cruzada (implementação de referência em Python)
pip install cryptography
python tools/gen_vectors.py --check
python tools/gen_update_vector.py --check                           # assinatura das atualizações, igual a scripts/release.py
python tools/gen_account_vectors.py --check                         # conta Vigil (só especificação; nem os testes do núcleo nem o CI os usam desde a 0.2.0)

# Assinaturas
python scripts/sign.py            # acrescenta a linha XDC-SIG aos ficheiros novos
python scripts/sign.py --check    # só verifica, como no CI
```

A app Flutter está em `app/` e chega ao núcleo pelo `flutter_rust_bridge` (o crate da ponte é `app/rust`, fixado na mesma versão da ponte que o gerador de código). As ligações geradas não estão no repositório; o hook de compilação Rust (`app/rust_builder`, Cargokit) está. Num clone novo:

1. Na raiz do repositório, corre `scripts/codegen.ps1` (Windows) ou `sh scripts/codegen.sh` (macOS, Linux) para gerar as ligações.
2. Dentro de `app/`: `flutter run -d macos`, `-d windows` ou um dispositivo Android.

Depois de mudar a API Rust em `app/rust/src/api/`, corre de novo o script de codegen. A app não tem conta Vigil desde a 0.2.0; `--dart-define=VIGIL_DEMO=true` arranca-a com dados de demonstração (servidores falsos `demo-*.example`, sem rede). Mais detalhes, incluindo como as versões são compiladas e assinadas, estão em `app/README.md`.

### Lançamentos (só o autor)

Uma versão é publicada ao enviar uma tag `vX.Y.Z` igual a `version:` em `app/pubspec.yaml` e a `appVersion` em `app/lib/version.dart`. O workflow `Release` compila os ficheiros para Windows, macOS e Android, assina o manifesto de atualização com a chave de lançamento (`python scripts/release.py sign`), verifica a assinatura contra a chave incorporada na app e publica a GitHub Release. Para se não houver nenhuma chave de lançamento fixada em `core/src/update.rs`. Em separado, cada push para o `main` que toque em `app/`, `core/` ou nos workflows publica uma versão de protótipo automática (`v<versão>-proto.<execução>`), assinada com a chave de lançamento quando o segredo existe; só as cinco mais recentes são mantidas. Vê [SECURITY.md](SECURITY.md#release-key) para a chave.

| Pasta | O que contém |
|---|---|
| `core/` | `vigil-core`, o núcleo de segurança em Rust: leitura do QR code, emparelhamento, chaves, pedidos assinados, o cliente do Keel, verificação das atualizações, testes e vetores |
| `app/` | A app Flutter (Dart), o seu crate de ponte Rust (`app/rust`), o hook de compilação Cargokit (`app/rust_builder`) e as fotografias das máquinas (`app/assets/servers`) |
| `native/` | Código de plataforma que o Flutter não cobre: a janela do notch e o ícone na área de notificação do Windows, compilados no runner do Windows (vê `native/README.md`). No macOS, a janela do notch é `app/macos/Runner/MainFlutterWindow.swift`; a superfície de desktop em si é Flutter, em `app/lib/desktop/` |
| `tools/` | A implementação de referência em Python e os geradores de vetores |
| `scripts/` | `sign.py`, `release.py` (chave de lançamento e manifesto de atualização) e os scripts de codegen |
| `docs/` | PRD, arquitetura, design system, traduções e as imagens do README |
| `.github/` | As verificações automáticas e o workflow de lançamento (`workflows/`) |

### Imagens da documentação

As imagens do README são geradas, não desenhadas à mão:

| Ferramenta | O que faz |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Escreve os cartões SVG animados (cabeçalho, botões, seletor de língua, títulos de secção, ecrãs de conceito, diagramas de emparelhamento e de arquitetura, quadros do design system, rodapé) em `docs/assets/v1/`, em todas as línguas da documentação, e valida cada um como XML. Os textos em inglês e em português europeu estão no script; as outras línguas estão em `docs/assets/tools/i18n/` |

Quando as imagens mudam, sobe a `VERSION` no gerador (`v1` → `v2`) e atualiza os caminhos nos ficheiros `.md`, para que nenhum browser nem a cache de imagens do GitHub mostre a versão antiga.

O autor não é obrigado a aceitar nenhuma contribuição.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
