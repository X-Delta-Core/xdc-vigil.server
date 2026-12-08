<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/CHANGELOG.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CHANGELOG.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CHANGELOG.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CHANGELOG.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-changelog-pt.svg" width="100%" alt="XDC Vigil · Changelog — o que mudou, versão a versão. A mais recente primeiro."/>

# Changelog

O Vigil está na fase **0.x** (antes da 1.0) e em desenvolvimento: ainda não foi lançada nenhuma versão. Os números seguem o [SemVer](https://semver.org/): `0.MINOR.PATCH`. O MINOR sobe com funcionalidades novas ou mudanças que merecem a tua atenção, o PATCH com correções. A mais recente aparece primeiro.

O protocolo de emparelhamento tem versão própria (`v` no QR code), partilhada com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Uma mudança no protocolo entra nos dois repositórios ao mesmo tempo e fica registada aqui.

## 0.1.0 · por lançar

**As fundações: um núcleo de segurança partilhado, o protocolo de emparelhamento v1 e a documentação**
- **`vigil-core` (Rust).** Um só núcleo para todas as plataformas, com tudo o que decide se o Vigil confia num servidor: leitura do QR code do Keel, a transcrição do emparelhamento e o código de 6 dígitos, a verificação da assinatura de identidade do Keel, as chaves Ed25519 do dispositivo, os pedidos assinados e um cliente tipado para a API de dispositivos do Keel (resumo, alertas, ligação ao painel, túnel, delegação, desemparelhar). HTTPS (HTTP simples só para um painel numa rede privada, com um aviso na app), sem redirecionamentos, respostas com tamanho limitado. Qualquer verificação falhada é um erro; não há caminho para "continuar mesmo assim".
- **Protocolo de emparelhamento v1**, tal como fixado em `docs/vigil-pairing.md` do XDC Keel: QR code só pelo telemóvel, password e 2FA no Keel, aprovação humana com um código de 6 dígitos, e depois pedidos assinados e de uso único.
- **Vetores de verificação cruzada.** `core/tests/vectors/vigil-v1.json`, produzidos por uma implementação de referência independente, para que o Keel e o Vigil provem que calculam a mesma transcrição, o mesmo código e as mesmas assinaturas.
- **Entrega ao computador por delegação.** O telemóvel emparelhado passa um servidor ao computador na rede local, selado com um segredo que só aparece no ecrã do computador. O Keel assina cada delegação e o computador confirma essa assinatura (secção 6.1 do contrato de emparelhamento).
- **Ponte para o Flutter.** O crate `flutter_rust_bridge` que expõe o núcleo à app Flutter.
- **App Flutter, primeiros ecrãs.** Emparelhamento lendo o QR code do Keel, a verificação do código de 6 dígitos, a lista de servidores com anéis, a página do servidor (abrir o Keel, túnel, alertas, desemparelhar) e os dois ecrãs de entrega ao computador. Semente do dispositivo selada pelo cofre de chaves da plataforma; no Android, ecrãs escondidos das capturas de ecrã. Só tema escuro.
- **Só rede privada.** O Vigil só chega ao Keel através de uma rede privada partilhada pelo servidor, pelo telemóvel e pelo computador: Tailscale (recomendado), NetBird, ZeroTier, a rede local ou outra VPN. O Keel recusa pedidos do Vigil vindos da internet pública (secção 1.2 do contrato de emparelhamento). A app mostra uma lista de verificação antes de emparelhar e, quando um dispositivo está fora da rede, «Fora da rede privada» com um botão para abrir ou transferir o Tailscale.
- **Nova marca.** Um olho cuja pupila é um bastidor de servidores com duas unidades, em `docs/assets/brand/` (marca e logótipo, escuro e claro). O `tools/app_icons.py` gera a partir dela todos os ícones da app (Windows, macOS, iOS, Android, o DMG e o cabeçalho dentro da app), e os cartões da documentação também a usam.
- **Conta Vigil (opcional).** Iniciar sessão com Google ou com a conta X Delta Core (e-mail, password e código de verificação em dois passos). A lista de servidores sincroniza entre os dispositivos do utilizador, cifrada nos dispositivos para que o servidor da conta não a possa ler. Um novo dispositivo só entra depois de o utilizador comparar o mesmo código de 6 dígitos nos dois ecrãs e o aprovar num dispositivo de confiança. Um telemóvel que é Administrador num servidor entrega-o aos computadores da conta pela caixa de correio da conta, sem rede partilhada; os servidores onde é só Operador aparecem no computador como «abrir no telemóvel para autorizar». A conta nunca dá acesso a um servidor. Vê [account.md](account.md).
- **«Adicionar com código» no computador.** Um computador sem telemóvel emparelha um servidor colando um código criado no Keel para um computador (válido 5 minutos, de uso único) e com o administrador a aprovar o código de 6 dígitos no Keel (secção 1.1 do contrato de emparelhamento). Um computador assim não pode autorizar outros dispositivos.
- **Instaladores.** `Vigil-Setup-x64.exe` (por utilizador, sem permissões de administrador, entrada no menu Iniciar, ícone opcional no ambiente de trabalho, desinstalador), `Vigil-macOS.dmg` e `vigil-android.apk`, com ligações de transferência estáveis e uma secção Transferir no README.
- **Fotografias das máquinas.** Cada servidor aparece com uma fotografia do seu tipo (15 tipos, do Unsplash, agora recortadas sobre fundo transparente), segundo o `server.hardware.kind` que o Keel indica. As imagens desenhadas das máquinas e a escolha manual desapareceram.
- **Atualizações assinadas.** A app consulta as GitHub Releases ao arrancar e só instala uma versão mais recente do que a sua, listada num manifesto assinado com a chave de lançamento incorporada na app, com o tamanho e o SHA-256 de cada ficheiro verificados. No Windows e no Linux a app substitui-se a si própria e volta à versão anterior se a nova não arrancar em 60 s; no Android entrega o APK verificado ao instalador do sistema; no iOS e nas compilações macOS em sandbox aponta para a loja ou para a página da versão. As atualizações ficam desligadas até haver uma chave de lançamento fixada.
- **Workflow de lançamento.** Uma tag `vX.Y.Z` compila os ficheiros para Windows, macOS e Android, assina o manifesto de atualização e publica a GitHub Release. O CI também compila a app para Windows, Android, iOS e macOS em cada alteração.
- **iOS 15.5 ou mais recente**, exigido pelo leitor de QR code.
- **Acessibilidade.** Os botões desativados usam `text-2` (6.59:1) em vez de texto a 38 %, e os botões destrutivos dos diálogos usam a cor crítica.
- **A app de desktop é uma faixa no notch, não uma janela.** Uma faixa sempre visível no topo do ecrã, ao centro (no notch da câmara no macOS, uma cápsula no Windows e nos Macs sem notch), mostra um glifo por servidor e por site e um anel da frota. Ao passar o rato aparece uma legenda; um clique, Ctrl+Alt+V (⌃⌥V no macOS) ou o ícone na área de notificação / barra de menus abre a gaveta com os anéis da frota, Completo / Leve, Análise, Definições, a página do servidor, o emparelhamento e a conta. O menu da área de notificação / barra de menus tem Abrir a frota, Adicionar servidor (código), Conta Vigil, Definições e Sair. «Iniciar com o sistema» é opcional. O Windows está compilado e a funcionar; o macOS está escrito e ainda não foi compilado num Mac.
- **Fotografias das máquinas transparentes.** As fotografias dos servidores são agora recortes PNG sobre fundo transparente (`app/assets/servers/<kind>.png`, feitos por `tools/server_photos.py`).
- **Documentação.** README, [requisitos de produto](prd.md), [arquitetura](architecture.md), [design system](design-system.md), guia de contribuição, política de segurança, licença, CLA e traduções, com as imagens geradas por `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
