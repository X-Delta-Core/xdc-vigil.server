<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CHANGELOG.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/CHANGELOG.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CHANGELOG.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CHANGELOG.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-changelog-br.svg" width="100%" alt="XDC Vigil · Changelog — o que mudou, versão a versão. A mais recente primeiro."/>

# Changelog

O Vigil está na fase **0.x** (antes da 1.0) e em desenvolvimento: nada foi lançado ainda. Os números seguem o [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR sobe para recursos novos ou mudanças que merecem sua atenção, PATCH para correções. A mais recente vem primeiro.

O protocolo de pareamento tem sua própria versão (`v` no QR code), compartilhada com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Uma mudança no protocolo é feita nos dois repositórios juntos e registrada aqui.

## 0.1.0 · não lançado

**As bases: um núcleo de segurança compartilhado, o protocolo de pareamento v1 e a documentação**
- **`vigil-core` (Rust).** Um só núcleo para todas as plataformas, com tudo o que decide se o Vigil confia em um servidor: a leitura do QR code do Keel, a transcrição do pareamento e o código de 6 dígitos, a verificação da assinatura de identidade do Keel, as chaves Ed25519 do dispositivo, os pedidos assinados e um cliente tipado para a API de dispositivos do Keel (resumo, alertas, link do painel, túnel, delegação, despareamento). HTTPS (HTTP simples só para um painel numa rede privada, com um aviso no app), nenhum redirecionamento, respostas com tamanho limitado. Qualquer verificação que falhe é um erro; não existe caminho de "continuar mesmo assim".
- **Protocolo de pareamento v1**, como definido no `docs/vigil-pairing.md` do XDC Keel: QR code só pelo celular, senha e 2FA no Keel, aprovação humana com um código de 6 dígitos, e depois pedidos assinados e de uso único.
- **Vetores de verificação cruzada.** `core/tests/vectors/vigil-v1.json`, produzido por uma implementação de referência independente, para que o Keel e o Vigil possam provar que calculam a mesma transcrição, o mesmo código e as mesmas assinaturas.
- **Entrega por delegação ao computador.** O celular pareado entrega um servidor ao computador pela rede local, selado com um segredo mostrado só na tela do computador. O Keel assina cada delegação e o computador confere essa assinatura (seção 6.1 do contrato de pareamento).
- **Ponte Flutter.** O crate `flutter_rust_bridge` que expõe o núcleo ao app Flutter.
- **App Flutter, primeiras telas.** Pareamento lendo o QR code do Keel, a verificação do código de 6 dígitos, a lista de servidores com anéis, a página do servidor (abrir Keel, túnel, alertas, despareamento) e as duas telas de entrega ao computador. A semente do dispositivo é selada pelo cofre de chaves da plataforma; no Android, as telas ficam ocultas de capturas de tela. Só tema escuro.
- **Conta Vigil (opcional).** Login com o Google ou com a conta X Delta Core (e-mail, senha e código de verificação em duas etapas). A lista de servidores é sincronizada entre os dispositivos do usuário, criptografada nos dispositivos para que o servidor da conta não possa lê-la. Um novo dispositivo só entra depois que o usuário compara o mesmo código de 6 dígitos nas duas telas e o aprova num dispositivo confiável. Um celular que é administrador num servidor o entrega aos computadores da conta pela caixa de correio da conta, sem rede compartilhada; os servidores em que ele é só operador aparecem no computador como "abrir no telemóvel para autorizar". A conta nunca dá acesso a um servidor. Veja [account.md](account.md).
- **"Adicionar com código" no computador.** Um computador sem celular pareia um servidor colando um código criado no Keel para um computador (válido por 5 minutos, uso único) e com o administrador aprovando o código de 6 dígitos no Keel (seção 1.1 do contrato de pareamento). Um computador assim não pode autorizar outros dispositivos.
- **Instaladores.** `Vigil-Setup-x64.exe` (por usuário, sem permissões de administrador, entrada no menu Iniciar, ícone opcional na área de trabalho, desinstalador), `Vigil-macOS.dmg` e `vigil-android.apk`, com links de download estáveis e uma seção Baixar no README.
- **Fotos das máquinas.** Cada servidor aparece com uma foto do seu tipo (15 tipos, do Unsplash), seguindo o `server.hardware.kind` informado pelo Keel. As imagens desenhadas das máquinas e o seletor manual foram removidos.
- **Atualizações assinadas.** O app consulta os GitHub Releases ao iniciar e só instala uma versão mais nova que a sua, listada num manifesto assinado com a chave de release embutida no app, com o tamanho e o SHA-256 de cada arquivo conferidos. Windows e Linux se substituem sozinhos e voltam à versão anterior se a nova não iniciar em 60 s; o Android entrega o APK verificado ao instalador do sistema; iOS e os builds do macOS em sandbox levam à loja ou à página da versão. As atualizações ficam desativadas até uma chave de release ser fixada.
- **Workflow de release.** Uma tag `vX.Y.Z` compila os arquivos para Windows, macOS e Android, assina o manifesto de atualização e publica o GitHub Release. O CI também compila o app para Windows, Android, iOS e macOS a cada mudança.
- **iOS 15.5 ou mais recente**, exigido pelo leitor de QR code.
- **Acessibilidade.** Os botões desativados usam `text-2` (6.59:1) em vez de texto a 38 %, e os botões destrutivos dos diálogos usam a cor crítica.
- **Camadas nativas, ainda não ligadas.** A faixa do notch no macOS (`NSPanel`) e o ícone da bandeja no Windows, em `native/`.
- **Documentação.** README, [requisitos de produto](prd.md), [arquitetura](architecture.md), [design system](design-system.md), guia de contribuição, política de segurança, licença, CLA e traduções, com as imagens geradas por `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
