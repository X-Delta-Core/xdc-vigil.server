<div align="center">

<img src="../assets/v1/header-br.svg" width="100%" alt="XDC Vigil — app companheiro do XDC Keel. Seus servidores sempre à vista no computador e no celular, adicionados só com um código mostrado no Keel. Em desenvolvimento."/>

<br/><br/>

<a href="#download"><img src="../assets/v1/btn-download-br.svg" height="46" alt="Baixar"/></a>&nbsp;
<a href="#pairing"><img src="../assets/v1/btn-pairing-br.svg" height="46" alt="Parear"/></a>&nbsp;
<a href="#screens"><img src="../assets/v1/btn-screens-br.svg" height="46" alt="Telas"/></a>&nbsp;
<a href="#security-model"><img src="../assets/v1/btn-security-br.svg" height="46" alt="Segurança"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **Status: primeiro protótipo (0.1.0), em desenvolvimento.** Nenhuma versão foi publicada ainda; os links de download abaixo funcionam a partir da primeira. As telas mais abaixo são **ilustrações de conceito com dados de demonstração**, desenhadas a partir da especificação do produto, e não capturas de um app pronto. O que muda em cada versão está no [CHANGELOG](CHANGELOG.md).

<a name="download"></a>
<img src="../assets/v1/download-br.svg" width="100%" alt="Baixe o primeiro protótipo do XDC Vigil: instalador para Windows 10 e 11, imagem de disco para macOS e APK para Android; o app para iPhone chega mais tarde pela App Store."/>

**Estes links apontam sempre para a versão mais recente e funcionam assim que a primeira for publicada.** Até lá, a [página de releases](https://github.com/X-Delta-Core/xdc-vigil.server/releases) mostra quando ela sair.

| Plataforma | Baixar | Primeira instalação |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Instala só para o seu usuário, sem permissões de administrador, com entrada no menu Iniciar e desinstalador. Se o SmartScreen mostrar "O Windows protegeu o computador", clique em **Mais informações** e depois em **Executar assim mesmo** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Abra o arquivo e arraste o **Vigil** para **Aplicativos**. Na primeira vez, no macOS 14 ou anterior: clique no Vigil com o botão direito, escolha **Abrir** e confirme. No macOS 15: tente abri-lo uma vez e depois vá em **Ajustes do Sistema → Privacidade e Segurança** e clique em **Abrir Mesmo Assim** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Baixe no celular e abra o arquivo. Se o Android pedir, permita instalar apps a partir do navegador (ou do app Arquivos) e toque em **Instalar** |
| **iPhone** | Ainda não | Fase 2, pela App Store |

- **O caminho mais fácil** é pelo [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Abra **Configurações → Vigil** e clique em **Instalar a aplicação** (a interface do Keel está em português de Portugal). O Keel mostra um QR code que baixa o APK direto no celular, e os links para o computador.
- **Protótipo, ainda sem assinatura de código.** Por isso o Windows, o macOS e o Android mostram um aviso na primeira instalação. O SHA-256 de cada arquivo está em `vigil-update.json`, publicado com cada versão e assinado pela X Delta Core.
- **As atualizações chegam dentro do app, assinadas.** O Windows as instala sozinho e o Android as entrega ao instalador do sistema. No macOS, o Vigil abre a página da versão, porque o app roda na sandbox da Apple. O app para iPhone vai se atualizar pela App Store. Os detalhes estão na [arquitetura](architecture.md#updates).

<a name="before-you-start"></a>
### Antes de começar: Tailscale

O Vigil conversa com os seus servidores **só por uma rede privada**, nunca pela internet pública: o Keel recusa pedidos do Vigil que não venham de uma, mesmo quando estão assinados corretamente. O seu celular e o seu computador precisam estar na mesma rede privada que o servidor. O **Tailscale** é a recomendada:

1. **No servidor**, no Keel: abra **Configurações → Vigil**, depois **Rede privada da aplicação** (a rede privada do app), escolha **Tailscale** e cole uma auth key da sua conta Tailscale. O Keel instala o Tailscale, entra na sua tailnet e ativa o HTTPS dentro dela. O instalador do servidor Keel pode fazer o mesmo quando recebe uma chave.
2. **No celular e no computador**: instale o [Tailscale](https://tailscale.com/download) e faça login com a **mesma conta** (a mesma tailnet).
3. **Pareie como de costume.** O endereço no código do Keel passa a ser o endereço privado do servidor (por exemplo `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, a mesma rede local ou outra VPN (WireGuard, Headscale) também funcionam; escolha-a na mesma configuração do Keel. Antes de você ler ou colar um código, o Vigil mostra uma lista de verificação curta. Se um dispositivo estiver fora da rede, o app diz "Fora da rede privada. Ligue o Tailscale…" (fora da rede privada, ligue o Tailscale) e oferece um botão para abrir o Tailscale, ou para baixá-lo.

<a name="what-it-is"></a>
<img src="../assets/v1/sec-01-br.svg" width="100%" alt="01 — O que é"/>

**O Vigil é o app companheiro do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** No computador (macOS e Windows) ele não tem uma janela comum: fica no notch da câmera, ou numa pequena cápsula preta no topo da tela, com um símbolo por servidor; passe o mouse para ver uma legenda, clique ou pressione Ctrl+Alt+V para abrir a gaveta da frota. No celular (Android primeiro, iOS depois) é um app com a frota, os alertas, os túneis e as ações rápidas. Os dois respondem a uma pergunta, muitas vezes por dia: *está tudo bem com o que eu tenho em produção?*

Ele é feito para quem roda um ou vários servidores com o XDC Keel, como desenvolvedores, agências e equipes de TI, e que hoje precisa abrir o navegador, chegar ao painel e fazer login só para ver se um servidor está bem.

**O que o Vigil não é.** Não é um painel web nem um serviço na nuvem que guarda os dados dos seus servidores: os dados vão do servidor para o seu dispositivo e para nenhum outro lugar. Também não substitui o XDC Keel. O Keel continua sendo o painel completo; o Vigil é o controle remoto dele e abre o Keel quando você precisa.

<a name="screens"></a>
<img src="../assets/v1/sec-02-br.svg" width="100%" alt="02 — Telas, desenhadas, ainda não construídas"/>

<sub>Ilustrações de conceito geradas a partir da especificação, com dados de demonstração (nomes de máquinas como <code>prod-web-01</code> são exemplos). Mostram o design pretendido, não resultados medidos. Aqui as máquinas são desenhadas como ícones de linha; o app mostra, no lugar deles, uma foto de cada tipo de máquina.</sub>

<img src="../assets/v1/screen-notch-br.svg" width="100%" alt="O notch: um símbolo por máquina. Cinza é tudo bem, âmbar é aviso, coral é crítico. Ao passar o mouse aparece uma legenda com o nome e o estado de cada máquina numa linha."/>

<img src="../assets/v1/screen-ring-br.svg" width="100%" alt="A gaveta da frota: cada máquina aparece como três anéis concêntricos (disco, memória, CPU) em volta da sua própria imagem. A máquina que precisa de atenção é maior e fica no centro. Um espaço tracejado pareia outra máquina."/>

<img src="../assets/v1/screen-server-br.svg" width="100%" alt="A página do servidor: anéis e imagem da máquina, estado, sistema e tempo ligado; ações Abrir Keel, Túnel e Terminal; abas Desempenho, Discos, Acessos, Serviços e Ações; uma confirmação que diz que a ação vai para o log de auditoria do Keel."/>

<img src="../assets/v1/screen-fleet-br.svg" width="100%" alt="Análise da frota, aberta a partir da gaveta: indicadores, uma tabela comparativa de todas as máquinas com barras de CPU, memória e disco, uma previsão de disco e uma tendência de CPU, em 24 horas, 7 ou 30 dias (os períodos estão previstos)."/>

<img src="../assets/v1/screen-mobile-br.svg" width="100%" alt="O app no celular: a aba Frota com a máquina que precisa de atenção em anéis grandes, e a tela de pareamento com o código de seis dígitos para comparar com o do Keel."/>

O design (cores, tipografia, os símbolos do notch, os anéis e as fotos das máquinas) está descrito no [design system](design-system.md). Cada máquina aparece com uma foto do seu tipo (Mac mini, VPS, Raspberry Pi e outros), escolhida a partir do que o XDC Keel detecta no servidor.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-br.svg" width="100%" alt="03 — Pareamento, pelo celular ou por código, confirmado no Keel"/>

**Um servidor só pode ser adicionado com um código mostrado no XDC Keel desse mesmo servidor:** lido como QR code com o celular ou, num computador sem celular, colado como texto. Não existe campo para digitar um endereço, um token ou uma senha compartilhada. Sem um código do Keel não há pareamento.

<img src="../assets/v1/flow-pairing-br.svg" width="100%" alt="Fluxo de pareamento: oferta no Keel, leitura e solicitação no celular, verificação da assinatura do Keel, aprovação humana no Keel, delegação ao computador ou um código colado nele."/>

1. **Oferta, no Keel.** Depois que a rede privada estiver configurada (veja [Antes de começar](#before-you-start)), em **Configurações → Vigil** um administrador digita de novo a senha e o código 2FA (o Keel exige o 2FA ativado para isso) e escolhe o papel do dispositivo (operador ou administrador). O Keel mostra um QR code válido por **120 segundos** e que pode ser usado **uma vez**.
2. **Ler e solicitar, no celular.** O QR code leva o endereço do painel, o token de uso único e a **chave pública de identidade do Keel**. O celular fixa essa chave antes de qualquer tráfego de rede, para que um proxy no meio não possa se passar pelo Keel. Ele envia sua própria chave pública Ed25519, criada no celular; a chave privada nunca sai do aparelho.
3. **Verificar.** O Keel responde com um código de 6 dígitos e uma assinatura sobre toda a troca. O celular confere a assinatura com a chave do QR code e para se ela não bater.
4. **Aprovação humana, no Keel.** O administrador compara o código no celular com o do Keel e clica em **Aprovar**. Um pedido que ninguém aprova expira depois de 5 minutos.
5. **Computador, por delegação ou por código.** O computador não tem etapa de câmera própria. Ou um celular que é **administrador** nesse servidor o delega: lendo o QR code do computador, ou automaticamente pela conta Vigil (próxima seção). O servidor é então entregue selado e assinado pelo Keel. Ou, sem nenhum celular, o computador usa **Adicionar com código**: no Keel, o administrador cria um código para um computador (válido por **5 minutos**, uso único) e o cola no computador, que então segue sozinho as etapas 3 e 4. Um computador pareado assim não pode autorizar outros dispositivos. Revogar um celular no Keel revoga também os computadores que ele delegou.

O protocolo exato, compartilhado com o XDC Keel, está em [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês). Os dois repositórios implementam exatamente esse documento.

<a name="account"></a>
<img src="../assets/v1/sec-04-br.svg" width="100%" alt="04 — Conta Vigil, opcional, criptografada de ponta a ponta"/>

**A conta Vigil é opcional.** Ela mantém a mesma lista de servidores em todos os seus dispositivos e permite que o celular entregue servidores ao computador sem estar na mesma rede. O Vigil funciona por completo sem ela.

<img src="../assets/v1/flow-account-br.svg" width="100%" alt="Conta Vigil: login com o Google ou com a conta X Delta Core, o novo dispositivo espera, as duas telas mostram os mesmos 6 dígitos e um dispositivo confiável o aprova, a lista de servidores continua criptografada, e o celular entrega servidores ao computador pela caixa de correio da conta."/>

- **Login** com o Google (no navegador do sistema) ou com a conta X Delta Core (e-mail, senha e, quando estiver ativado, o código de verificação em duas etapas). Não há outro provedor.
- **Adicionar um dispositivo:** um novo dispositivo espera até que um dispositivo que já está na conta o aprove. As duas telas mostram o mesmo **código de 6 dígitos**; o usuário confere e toca em **Aprovar** no dispositivo confiável.
- **Conhecimento zero:** a lista de servidores é criptografada nos seus dispositivos com uma chave que o servidor da conta nunca vê. Ele não guarda nomes, endereços nem chaves de servidores em claro.
- **Entrega automática:** com o app aberto, um celular que é **administrador** num servidor o delega aos computadores da conta e o envia pela caixa de correio da conta, selado para aquele computador. Os servidores em que o celular é só operador aparecem no computador como "abrir no telemóvel para autorizar" (abrir no celular para autorizar); o computador também pode adicioná-los com um código do Keel.
- **A conta nunca dá acesso a um servidor.** Cada dispositivo continua precisando do seu próprio pareamento com o Keel, da sua própria chave e da aprovação do Keel. Perder todos os dispositivos perde a lista criptografada; o app avisa antes de começar uma nova, vazia.

O design completo (chaves, criptografia, a comparação dos 6 dígitos, a caixa de correio e o que o servidor da conta pode e não pode ver) está em [account.md](account.md).

<a name="security-model"></a>
<img src="../assets/v1/sec-05-br.svg" width="100%" alt="05 — Modelo de segurança, a segurança é a arquitetura"/>

A segurança não é um recurso do Vigil; é a forma como o Vigil é construído.

**Nenhuma porta nova no servidor, e nenhuma na internet.** O Vigil conversa com o painel Keel que você já roda, só pela sua rede privada (Tailscale recomendado). Ele não pede ao servidor para abrir nada para a internet, e o Keel recusa pedidos do Vigil vindos da internet pública.

**A confiança começa no Keel, na frente de uma pessoa.** Adicionar um servidor exige um código mostrado dentro do Keel (como QR code, ou colado num computador), a senha da conta, o código 2FA e um administrador que aprova o dispositivo comparando um código. A conta Vigil nunca substitui isso.

**As chaves ficam no dispositivo.** Cada dispositivo tem seu próprio par de chaves. A chave privada é protegida pelo cofre de chaves da plataforma (Keychain nos dispositivos Apple, Android Keystore, DPAPI no Windows) e nunca sai do dispositivo. O Keel guarda só chaves públicas.

**Nenhum bearer token para roubar.** Depois do pareamento, cada pedido é assinado pela chave do dispositivo, leva a hora e um nonce de uso único, e é verificado pelo Keel.

**Nada roda pelas costas do Keel.** As ações são executadas pelo Keel e registradas no log de auditoria do Keel. Confirmar cada ação no dispositivo com biometria está previsto para o primeiro marco do Android.

| Camada | O que a protege |
|---|---|
| Pareamento | Só código do Keel (QR code para um celular, 120 s; código colado para um computador, 5 min), uso único; chave do Keel fixada a partir do código; senha e 2FA; código de 6 dígitos comparado e aprovado por uma pessoa no Keel |
| Conexão | Só rede privada (Tailscale recomendado; NetBird, ZeroTier, a rede local ou outra VPN): o Keel só responde ao Vigil a partir de faixas de endereços privados. HTTPS dentro da tailnet com o Tailscale Serve; senão, HTTP simples na rede privada, com um aviso no app, e os pedidos continuam assinados |
| Pedidos | Assinatura Ed25519 sobre método, caminho, hora, nonce e hash do corpo; o Keel recusa um relógio com mais de 60 s de diferença, um nonce visto nos últimos 10 minutos, um dispositivo revogado ou uma assinatura inválida |
| Papéis | Escolhidos no Keel quando o QR code é criado: **operador** (estado, alertas, abrir o painel) ou **administrador** (também túneis e delegar um computador) |
| Dispositivo | Chave privada selada pelo cofre de chaves da plataforma; telas ocultas de capturas de tela no Android; senhas e códigos 2FA nunca são guardados. Bloqueio do app com biometria ou PIN está previsto |
| Perder um dispositivo | Revogue-o em **Configurações → Vigil** no Keel; a chave dele deixa de ser aceita na hora |
| Atualizações | Só uma versão assinada com a chave de release da X Delta Core, cuja metade pública vem embutida no app; nunca uma versão mais antiga; cada arquivo é conferido com a lista assinada antes de ser instalado. No Android, o instalador do sistema pergunta antes; no iOS, a App Store instala as atualizações |
| Conta Vigil | Opcional; lista de servidores criptografada nos dispositivos (conhecimento zero); um novo dispositivo precisa de um código de 6 dígitos comparado em duas telas; cada pedido à conta é assinado por uma chave do dispositivo; nunca dá acesso a servidores |
| Auditoria | Pareamento, revogação e cada ação ficam registrados no log de auditoria do Keel |

O modelo de ameaças e o formato dos pedidos assinados estão na [arquitetura](architecture.md). Encontrou uma vulnerabilidade? Por favor, não abra um issue público; veja o [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-br.svg" width="100%" alt="06 — Plataformas, status"/>

| Plataforma | Forma prevista | Status |
|---|---|---|
| **macOS** | Faixa do notch com legenda ao passar o mouse e gaveta da frota (uma cápsula em telas sem notch); item na barra de menus; sem ícone no Dock nem janela do app | Em desenvolvimento: escrito (faixa, gaveta, item na barra de menus, ⌃⌥V, iniciar ao fazer login), ainda não compilado e testado num Mac; imagem de disco |
| **Windows** | Cápsula preta no topo da tela, ao centro, com legenda ao passar o mouse e gaveta da frota; ícone e menu na bandeja do sistema; sem janela na barra de tarefas | Em desenvolvimento: cápsula, gaveta, bandeja, Ctrl+Alt+V, iniciar com o Windows opcional, instalador, pareamento com um código do Keel, servidores vindos do celular ou da conta, atualizações assinadas |
| **Android** | App com as abas Frota, Alertas, Túneis e Conta; lê o QR code do Keel | Em desenvolvimento: pareamento por QR code, lista de servidores e página do servidor, túnel, delegação ao computador, conta Vigil, atualizações assinadas |
| **iOS** | Igual ao Android; iOS 15.5 ou mais recente | Depois |
| **Agente Vigil** (Mac ou PC sem Keel) | Só métricas, uma lista curta de ações seguras | Previsto |
| **Relay e notificações push** | Para servidores sem endereço público; push criptografado | Previsto para o protocolo de pareamento v2 |

O Vigil precisa de um servidor rodando o **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) com o módulo Vigil** (**Configurações → Vigil**), e de uma rede privada compartilhada pelo servidor e pelos seus dispositivos ([Antes de começar](#before-you-start)).

<a name="documents"></a>
<img src="../assets/v1/sec-07-br.svg" width="100%" alt="07 — Documentos, onde ler mais"/>

| Documento | O que cobre |
|---|---|
| [Requisitos de produto](prd.md) | Problema, usuários, objetivos e não objetivos, recursos por plataforma, pareamento, túneis, ações rápidas, papéis, métricas de sucesso, marcos |
| [Arquitetura](architecture.md) | Interface Flutter, núcleo Rust compartilhado, camadas nativas do notch e da bandeja, cofres de chaves, modelo de ameaças, pedidos assinados, assinaturas e versões |
| [Conta Vigil](account.md) | A conta opcional: login, chaves, a lista de servidores criptografada, adicionar um dispositivo, a caixa de correio da entrega, limites |
| [Design system](design-system.md) | Tokens de cor, tipografia, espaçamento, raio e movimento; o notch, os anéis, as fotos das máquinas, cards, botões e estados |
| [Protocolo de pareamento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês) | O contrato entre o Vigil e o XDC Keel (no repositório do Keel) |
| [Contribuir](CONTRIBUTING.md) | Ambiente Flutter e Rust, assinaturas dos arquivos, o CLA e a revisão |
| [Changelog](CHANGELOG.md) · [Segurança](SECURITY.md) | Versões, e como relatar uma vulnerabilidade em particular |

<a name="licence"></a>
<img src="../assets/v1/sec-08-br.svg" width="100%" alt="08 — Licença, source-available"/>

O código é **público para qualquer pessoa ler e usar de graça**, inclusive dentro de uma empresa, sob a [XDC Source-Available License 1.0](../../LICENSE). Não é open source: ele **não pode ser modificado, revendido, redistribuído nem oferecido como serviço**, e as assinaturas do autor não podem ser removidas.

- Cada arquivo de código leva uma linha de assinatura `XDC-SIG`, adicionada com `python scripts/sign.py` e verificada automaticamente.
- Quer propor uma melhoria? Abra um pull request: assine o [CLA](CLA.md) uma vez, as verificações rodam automaticamente e o PR fica pendente até o autor revisá-lo e aceitá-lo. Veja o [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» e «XDC Keel» e o logotipo identificam estes produtos e não podem ser usados para outro.
- As fotos das máquinas vêm do [Unsplash](https://unsplash.com), sob a Unsplash License; os fotógrafos são creditados em [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md).

<br/>

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · imagens geradas por <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
