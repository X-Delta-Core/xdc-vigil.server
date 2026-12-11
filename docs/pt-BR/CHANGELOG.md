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

O Vigil está na fase **0.x** (antes da 1.0) e em desenvolvimento. Cada mudança no `main` publica automaticamente uma versão de protótipo sem assinatura (`v<versão>-proto.<execução>`); as tags `v0.1.5` e `v0.2.0` existem no repositório. Os números seguem o [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR sobe para recursos novos ou mudanças que merecem sua atenção, PATCH para correções. A mais recente vem primeiro.

O protocolo de pareamento tem sua própria versão (`v` no QR code), compartilhada com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Uma mudança no protocolo é feita nos dois repositórios juntos e registrada aqui.

## 0.2.0 · marcada como `v0.2.0` em 10 de dezembro de 2026

- Verificar a conexão privada separadamente da telemetria e ocultar os dados do servidor quando a verificação falha.
- Mostrar o último deploy e o estado de reinício dos projetos informados pelo Keel 0.9.2.
- Incluir atualizações automáticas opcionais do app, retorno do instalador de pacotes no Android e recuperação no Windows quando a nova versão não inicia.

## 0.1.5 e os protótipos entre a 0.1.0 e a 0.2.0 (tags `v0.1.0-proto.2` a `v0.1.9-proto.9`, `v0.1.5`)

Resumido a partir do histórico do repositório; na época não foram mantidas entradas separadas.
- **Sem conta online.** A conta Vigil descrita na 0.1.0 abaixo foi retirada do app e do núcleo Rust em 9 de dezembro de 2026. Celulares e computadores agora são ligados diretamente pelo Tailscale, sem nada guardado nos servidores da X Delta Core: o computador mostra um QR code uma vez, o celular o escaneia e os servidores em que o celular é administrador passam para o computador (veja o [README](README.md#account)). O módulo de conta do lado do servidor e sua especificação ([docs/account.md](account.md)) continuam existindo, sem uso pelo app.
- **O Keel só abre pelo túnel.** "Abrir Keel" exige que o túnel do próprio servidor esteja aberto, o que um dispositivo administrador abre por 15 minutos.
- **Redesenho.** Identidade dourada compartilhada com o Keel, uma barra de abas flutuante de vidro, busca, uma frase da frota, uma visão de Diagnóstico (processos, histórico de CPU, memória e disco, sites, um resumo copiável) no celular e no desktop, e a tabela de análise da frota no desktop.
- **Bloqueio do app nos celulares.** Um PIN (o tamanho mínimo vem do Keel) com biometria opcional; o app bloqueia quando vai para segundo plano.
- **Reiniciar um projeto** pela página do servidor, na fila do Keel após uma confirmação.
- **Imagens das máquinas** trocadas por 15 ilustrações transparentes geradas.
- **Versões.** As versões de protótipo são publicadas automaticamente a partir do `main`; a chave de release está fixada, então as atualizações assinadas funcionam no app.

## 0.1.0 · primeiras bases (parte da conta substituída, veja acima)

**As bases: um núcleo de segurança compartilhado, o protocolo de pareamento v1 e a documentação**
- **`vigil-core` (Rust).** Um só núcleo para todas as plataformas, com tudo o que decide se o Vigil confia em um servidor: a leitura do QR code do Keel, a transcrição do pareamento e o código de 6 dígitos, a verificação da assinatura de identidade do Keel, as chaves Ed25519 do dispositivo, os pedidos assinados e um cliente tipado para a API de dispositivos do Keel (resumo, alertas, link do painel, túnel, delegação, despareamento). HTTPS (HTTP simples só para um painel numa rede privada, com um aviso no app), nenhum redirecionamento, respostas com tamanho limitado. Qualquer verificação que falhe é um erro; não existe caminho de "continuar mesmo assim".
- **Protocolo de pareamento v1**, como definido no `docs/vigil-pairing.md` do XDC Keel: QR code só pelo celular, senha e 2FA no Keel, aprovação humana com um código de 6 dígitos, e depois pedidos assinados e de uso único.
- **Vetores de verificação cruzada.** `core/tests/vectors/vigil-v1.json`, produzido por uma implementação de referência independente, para que o Keel e o Vigil possam provar que calculam a mesma transcrição, o mesmo código e as mesmas assinaturas.
- **Entrega por delegação ao computador.** O celular pareado entrega um servidor ao computador pela rede local, selado com um segredo mostrado só na tela do computador. O Keel assina cada delegação e o computador confere essa assinatura (seção 6.1 do contrato de pareamento).
- **Ponte Flutter.** O crate `flutter_rust_bridge` que expõe o núcleo ao app Flutter.
- **App Flutter, primeiras telas.** Pareamento lendo o QR code do Keel, a verificação do código de 6 dígitos, a lista de servidores com anéis, a página do servidor (abrir Keel, túnel, alertas, despareamento) e as duas telas de entrega ao computador. A semente do dispositivo é selada pelo cofre de chaves da plataforma; no Android, as telas ficam ocultas de capturas de tela. Só tema escuro.
- **Só rede privada.** O Vigil só chega ao Keel por uma rede privada compartilhada pelo servidor, pelo celular e pelo computador: Tailscale (recomendado), NetBird, ZeroTier, a rede local ou outra VPN. O Keel recusa pedidos do Vigil vindos da internet pública (seção 1.2 do contrato de pareamento). O app mostra uma lista de verificação antes do pareamento e, quando um dispositivo está fora da rede, "Fora da rede privada" com um botão para abrir ou baixar o Tailscale.
- **Nova marca.** Um olho cuja pupila é uma pilha de servidores de duas unidades, em `docs/assets/brand/` (marca e logo, escuro e claro). `tools/app_icons.py` gera todos os ícones do app a partir dela (Windows, macOS, iOS, Android, o DMG e o cabeçalho dentro do app), e os cartões da documentação a usam.
- **Conta Vigil (opcional), retirada do app depois, na 0.1.5.** Login com o Google ou com a conta X Delta Core (e-mail, senha e código de verificação em duas etapas). A lista de servidores é sincronizada entre os dispositivos do usuário, criptografada nos dispositivos para que o servidor da conta não possa lê-la. Um novo dispositivo só entra depois que o usuário compara o mesmo código de 6 dígitos nas duas telas e o aprova num dispositivo confiável. Um celular que é administrador num servidor o entrega aos computadores da conta pela caixa de correio da conta, sem rede compartilhada; os servidores em que ele é só operador aparecem no computador como "abrir no telemóvel para autorizar". A conta nunca dá acesso a um servidor. Veja [account.md](account.md).
- **"Adicionar com código" no computador.** Um computador sem celular pareia um servidor colando um código criado no Keel para um computador (válido por 5 minutos, uso único) e com o administrador aprovando o código de 6 dígitos no Keel (seção 1.1 do contrato de pareamento). Um computador assim não pode autorizar outros dispositivos.
- **Instaladores.** `Vigil-Setup-x64.exe` (por usuário, sem permissões de administrador, entrada no menu Iniciar, ícone opcional na área de trabalho, desinstalador), `Vigil-macOS.dmg` e `vigil-android.apk`, com links de download estáveis e uma seção Baixar no README.
- **Fotos das máquinas.** Cada servidor aparece com uma foto do seu tipo (15 tipos, do Unsplash, agora recortadas sobre um fundo transparente), seguindo o `server.hardware.kind` informado pelo Keel. As imagens desenhadas das máquinas e o seletor manual foram removidos.
- **Atualizações assinadas.** O app consulta os GitHub Releases ao iniciar e só instala uma versão mais nova que a sua, listada num manifesto assinado com a chave de release embutida no app, com o tamanho e o SHA-256 de cada arquivo conferidos. Windows e Linux se substituem sozinhos e voltam à versão anterior se a nova não iniciar em 60 s; o Android entrega o APK verificado ao instalador do sistema; iOS e os builds do macOS em sandbox levam à loja ou à página da versão. Uma chave de release está fixada desde 8 de dezembro de 2026.
- **Workflow de release.** Uma tag `vX.Y.Z` compila os arquivos para Windows, macOS e Android, assina o manifesto de atualização e publica o GitHub Release. O CI também compila o app para Windows, Android, iOS e macOS a cada mudança.
- **iOS 15.5 ou mais recente**, exigido pelo leitor de QR code.
- **Acessibilidade.** Os botões desativados usam `text-2` (6.59:1) em vez de texto a 38 %, e os botões destrutivos dos diálogos usam a cor crítica.
- **O app de desktop é uma faixa no notch, não uma janela.** Uma faixa sempre visível no topo da tela, ao centro (no notch da câmera no macOS, uma cápsula no Windows e nos Macs sem notch), mostra um símbolo por servidor e por site e um anel da frota. Passar o mouse mostra uma legenda; um clique, Ctrl+Alt+V (⌃⌥V no macOS) ou o ícone da bandeja / barra de menus abre a gaveta com os anéis da frota, Completo / Leve, Análise, Definições, a página do servidor, o pareamento e a conta. O menu da bandeja / barra de menus tem Abrir a frota, Adicionar servidor (código), Conta Vigil, Definições e Sair. "Iniciar com o sistema" é opcional. O Windows está compilado e funcionando; o macOS está escrito e ainda não foi compilado num Mac.
- **Fotos das máquinas transparentes.** As fotos dos servidores agora são recortes em PNG sobre um fundo transparente (`app/assets/servers/<kind>.png`, gerados por `tools/server_photos.py`).
- **Documentação.** README, [requisitos de produto](prd.md), [arquitetura](architecture.md), [design system](design-system.md), guia de contribuição, política de segurança, licença, CLA e traduções, com as imagens geradas por `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
