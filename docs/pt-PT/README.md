<div align="center">

<img src="../assets/v1/header-pt.svg" width="100%" alt="XDC Vigil — app companheira do XDC Keel. Os teus servidores sempre à vista no computador e no telemóvel, adicionados só com um código mostrado no Keel. Em desenvolvimento."/>

<br/><br/>

<a href="#download"><img src="../assets/v1/btn-download-pt.svg" height="46" alt="Transferir"/></a>&nbsp;
<a href="#pairing"><img src="../assets/v1/btn-pairing-pt.svg" height="46" alt="Emparelhar"/></a>&nbsp;
<a href="#screens"><img src="../assets/v1/btn-screens-pt.svg" height="46" alt="Ecrãs"/></a>&nbsp;
<a href="#security-model"><img src="../assets/v1/btn-security-pt.svg" height="46" alt="Segurança"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **Estado: versão 0.2.0, um protótipo em desenvolvimento.** O Windows está compilado e a funcionar; a app Android está compilada mas ainda espera por um teste num telemóvel físico; o macOS está escrito mas nunca correu num Mac; o iOS vem depois. Cada alteração ao `main` publica automaticamente um protótipo sem assinatura, e as etiquetas `v0.1.5` e `v0.2.0` existem no repositório. O que muda em cada versão está no [CHANGELOG](CHANGELOG.md). As imagens animadas abaixo são **ecrãs reais da app, desenhados a partir do código da app com dados de demonstração** (servidores `demo-*.example`), não gravações de ecrã nem uma frota real; os cartões SVG são arte de conceito inicial.

<a name="download"></a>
<img src="../assets/v1/download-pt.svg" width="100%" alt="Transferir o protótipo do XDC Vigil: instalador para Windows 10 e 11, imagem de disco para macOS e APK para Android; a app para iPhone chega mais tarde pela App Store."/>

**Estas ligações apontam sempre para a versão mais recente.** Se alguma não abrir, a [página de versões](https://github.com/X-Delta-Core/xdc-vigil.server/releases) mostra o que está publicado. A imagem de disco do macOS nunca foi testada num Mac.

| Plataforma | Transferir | Primeira instalação |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Instala só para o teu utilizador, sem permissões de administrador, com entrada no menu Iniciar e desinstalador. Se o SmartScreen mostrar «O Windows protegeu o computador», clica em **Mais informações** e depois em **Executar mesmo assim** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Abre-o e arrasta o **Vigil** para **Aplicações**. Na primeira vez, no macOS 14 ou anterior: clica no Vigil com o botão direito, escolhe **Abrir** e confirma. No macOS 15: tenta abri-lo uma vez e depois vai a **Definições do Sistema → Privacidade e segurança** e clica em **Abrir mesmo assim** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Transfere-o no telemóvel e abre-o. Se o Android pedir, permite instalar apps a partir do navegador (ou de Ficheiros) e toca em **Instalar** |
| **iPhone** | Ainda não | Fase 2, pela App Store |

- **O caminho mais simples** é pelo [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Abre **Definições → Vigil** e clica em **Instalar a aplicação**. O Keel mostra um código QR que transfere o APK diretamente para o telemóvel, e as ligações para o computador.
- **Protótipo, ainda sem assinatura de código.** É por isso que o Windows, o macOS e o Android avisam na primeira instalação. O SHA-256 de cada ficheiro está em `vigil-update.json`, publicado com cada versão e assinado pela X Delta Core.
- **As atualizações chegam dentro da app, assinadas.** O Windows instala-as sozinho (e volta à versão anterior se a nova não arrancar em 60 s) e o Android entrega-as ao instalador do sistema. Instalar automaticamente é opcional. No macOS, o Vigil abre a página da versão, porque a app corre na sandbox da Apple. A app para iPhone vai atualizar-se pela App Store. Os detalhes estão na [arquitetura](architecture.md#updates).
- **Por agora a app está em português.** Os documentos estão traduzidos; os ecrãs da própria app ainda não.

<a name="before-you-start"></a>
### Antes de começar: Tailscale

O Vigil fala com os teus servidores **só através de uma rede privada**, nunca pela internet pública: o Keel recusa pedidos do Vigil que não venham de uma, mesmo quando estão corretamente assinados. O teu telemóvel e o teu computador têm de estar na mesma rede privada que o servidor. O **Tailscale** é a recomendada:

1. **No servidor**, no Keel: abre **Definições → Vigil** e depois **Rede privada da aplicação**, escolhe **Tailscale** e cola uma chave de autenticação da tua conta Tailscale. O Keel instala o Tailscale, junta-se à tua tailnet e ativa o HTTPS dentro dela. O instalador do servidor Keel pode fazer o mesmo quando recebe uma chave.
2. **No telemóvel e no computador**: instala o [Tailscale](https://tailscale.com/download) e inicia sessão com a **mesma conta** (a mesma tailnet).
3. **Emparelha como de costume.** O endereço no código do Keel passa a ser o endereço privado do servidor (por exemplo `https://server.your-tailnet.ts.net`).

O NetBird, o ZeroTier, a mesma rede local ou outra VPN (WireGuard, Headscale) também funcionam; escolhe-a na mesma definição do Keel. Antes de leres ou colares um código, o Vigil mostra uma pequena lista de verificação. Se um dispositivo estiver fora da rede, a app diz «Fora da rede privada. Ligue o Tailscale…» e oferece um botão para abrir o Tailscale, ou para o transferir.

<a name="what-it-is"></a>
<img src="../assets/v1/sec-01-pt.svg" width="100%" alt="01 — O que é"/>

**O Vigil é a app companheira do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** No computador (macOS e Windows) não tem uma janela normal: vive no notch da câmara, ou numa pequena cápsula preta no topo do ecrã, com um símbolo por servidor; passa o rato por cima para ver a legenda, clica ou carrega em Ctrl+Alt+V para abrir a gaveta da frota. No telemóvel (Android primeiro, iOS depois) é uma app com a frota, os alertas, os túneis e as ações rápidas. Os dois respondem à mesma pergunta, muitas vezes por dia: *está tudo bem com o que tenho em produção?*

É para quem gere um ou vários servidores com o XDC Keel, como programadores, agências e equipas de TI, e que hoje tem de abrir o browser, chegar ao painel e iniciar sessão só para saber se um servidor está bem.

**O que o Vigil não é.** Não é um painel web nem um serviço na nuvem com os dados dos teus servidores: os dados vão do servidor para o teu dispositivo e para mais nenhum sítio. Também não substitui o XDC Keel. O Keel continua a ser o painel completo; o Vigil é o comando à distância e abre o Keel quando precisas.

<a name="screens"></a>
<img src="../assets/v1/sec-02-pt.svg" width="100%" alt="02 — Ecrãs, desenhados, ainda não construídos"/>

<sub>Os cinco cartões SVG abaixo são arte de conceito inicial, gerada a partir da especificação, com dados de demonstração (nomes de máquinas como <code>prod-web-01</code> são exemplos). Entretanto a app foi redesenhada (identidade dourada, barra de separadores em vidro, uma imagem para cada tipo de máquina); as imagens animadas a seguir mostram os ecrãs reais.</sub>

<img src="../assets/v1/screen-notch-pt.svg" width="100%" alt="O notch: um símbolo por máquina. Cinzento é tudo bem, âmbar é aviso, coral é crítico. Ao passar o rato aparece uma legenda com o nome e o estado de cada máquina numa linha."/>

<img src="../assets/v1/screen-ring-pt.svg" width="100%" alt="A gaveta da frota: cada máquina aparece como três anéis concêntricos (disco, memória, CPU) à volta da sua imagem. A que precisa de atenção aparece maior e ao centro. Um espaço tracejado emparelha outra."/>

<img src="../assets/v1/screen-server-pt.svg" width="100%" alt="A página da máquina: anéis e imagem, estado, sistema e tempo ligado; ações Abrir Keel, Túnel e Terminal; separadores Desempenho, Discos, Acessos, Serviços e Ações; uma confirmação que diz que a ação fica no registo de auditoria do Keel."/>

<img src="../assets/v1/screen-fleet-pt.svg" width="100%" alt="Análise da frota, aberta a partir da gaveta: indicadores, tabela comparativa de todas as máquinas com barras de CPU, memória e disco, previsão de disco e tendência de CPU, em 24 horas, 7 ou 30 dias (os períodos estão previstos)."/>

<img src="../assets/v1/screen-mobile-pt.svg" width="100%" alt="A app no telemóvel: o separador Frota com a máquina que precisa de atenção em anéis grandes, e o ecrã de emparelhamento com o código de seis dígitos a comparar com o do Keel."/>

#### Como se vê e como funciona

<sub>Ecrãs reais da app, desenhados a partir do código da app com dados de demonstração, não gravações de ecrã. O que acontece no Keel (criar o código, aprovar) está descrito no texto, não desenhado. O texto da app está em português.</sub>

<table>
<tr>
<td align="center" valign="top"><img src="../assets/v1/flows/pairing-phone.gif" width="300" alt="Emparelhar um telemóvel, com dados de demonstração: o ecrã de boas-vindas, o servidor encontrado a partir do QR code do Keel com o nome do dispositivo, o código de seis dígitos à espera de aprovação no Keel, e o servidor adicionado."/><br/><sub><b>Emparelhar um telemóvel</b>: QR code do Keel, código de seis dígitos, aprovação no Keel.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/fleet-alerts-phone.gif" width="300" alt="Frota e alertas no telemóvel, com dados de demonstração: a frase da frota e os anéis, o separador Alertas, a página de um servidor com CPU, memória, disco e rede, o gráfico de desempenho, os sites e os seus alertas."/><br/><sub><b>Frota e alertas</b>: primeiro o que precisa de atenção, depois a página do servidor.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/update-phone.gif" width="300" alt="Atualização assinada no telemóvel, com dados de demonstração: há uma atualização disponível, é transferida com o progresso, e depois a app mostra que foi atualizada."/><br/><sub><b>Atualização assinada</b>: verificar, transferir, validar, instalar.</sub></td>
</tr>
</table>

<img src="../assets/v1/flows/desktop-fleet.gif" width="100%" alt="A app no computador, com dados de demonstração: a cápsula no topo do ecrã, a gaveta da frota com anéis e números da frota, a página de um servidor com os seus separadores, os diagnósticos e a tabela de análise da frota."/>

<sub><b>O computador</b> (Windows; a versão para macOS está escrita mas por testar num Mac): a cápsula, a gaveta aberta com um clique ou Ctrl+Alt+V, a página de um servidor e a análise da frota.</sub>

<img src="../assets/v1/flows/desktop-add-code.gif" width="100%" alt="Adicionar um servidor num computador com um código, com dados de demonstração: uma gaveta vazia, a folha de adicionar servidor, o ecrã Adicionar com código, o código colado, o código de seis dígitos à espera de aprovação no Keel, e o servidor adicionado."/>

<sub><b>Adicionar um computador com um código</b>: sem telemóvel. O código é criado no Keel (válido 5 minutos, de uso único) e colado aqui; depois o código de seis dígitos é aprovado no Keel.</sub>

O desenho (cores, tipografia, os símbolos do notch, os anéis e as imagens das máquinas) está no [design system](design-system.md). Cada máquina aparece com uma imagem do seu tipo (Mac mini, VPS, Raspberry Pi e outros), escolhida a partir do que o XDC Keel deteta no servidor.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-pt.svg" width="100%" alt="03 — Emparelhar, pelo telemóvel ou por código, confirmado no Keel"/>

**Um servidor só pode ser adicionado com um código mostrado no XDC Keel desse mesmo servidor:** lido como QR code com o telemóvel ou, num computador sem telemóvel, colado como texto. Não existe campo para escrever um endereço, um token ou uma password partilhada. Sem um código do Keel não há emparelhamento.

<img src="../assets/v1/flow-pairing-pt.svg" width="100%" alt="Fluxo de emparelhamento: oferta no Keel, leitura e pedido no telemóvel, verificação da assinatura do Keel, aprovação humana no Keel, delegação ao computador ou um código colado nele."/>

1. **Oferta, no Keel.** Depois de configurada a rede privada (vê [Antes de começar](#before-you-start)), em **Definições → Vigil** um administrador volta a escrever a password e o código 2FA (o Keel exige que o 2FA esteja ativo para isto), e escolhe o papel do dispositivo (operador ou administrador). O Keel mostra um QR code válido durante **120 segundos** e de **uso único**.
2. **Ler e pedir, no telemóvel.** O QR code leva o endereço do painel, o token de uso único e a **chave pública de identidade do Keel**. O telemóvel fixa essa chave antes de qualquer tráfego de rede, para que um proxy no meio não se possa fazer passar pelo Keel. Envia a sua própria chave pública Ed25519, criada no telemóvel; a chave privada nunca sai do dispositivo.
3. **Verificar.** O Keel responde com um código de 6 dígitos e uma assinatura sobre toda a troca. O telemóvel confere a assinatura com a chave do QR code e para se não bater certo.
4. **Aprovação humana, no Keel.** O administrador compara o código do telemóvel com o do Keel e clica em **Aprovar**. Um pedido que ninguém aprova expira ao fim de 5 minutos.
5. **Computador, por ligação a um telemóvel ou por código.** O computador não tem passo de câmara próprio. Ou fica **ligado uma vez a um telemóvel**: o Vigil no computador (Definições, «Ligar telemóvel») mostra um QR code e o telemóvel lê-o (Definições, «Computadores»); a partir daí, cada servidor onde esse telemóvel é **administrador** é entregue ao computador, selado e assinado pelo Keel, pelo Tailscale, sem conta e sem relay. Ou, sem telemóvel nenhum, o computador usa **Adicionar com código**: no Keel, o administrador cria um código para um computador (válido **5 minutos**, de uso único) e cola-o no Vigil, que depois segue ele próprio os passos 3 e 4. Um computador emparelhado assim não pode autorizar outros dispositivos. Revogar um telemóvel no Keel revoga também os computadores a quem ele entregou servidores.

O protocolo exato, partilhado com o XDC Keel, está em [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês). Os dois repositórios implementam exatamente esse documento.

<a name="account"></a>
## 04 · Telemóvel e computador, ligados diretamente

**Não há conta Vigil na versão 0.2.0.** Uma conta online (início de sessão com Google ou X Delta Core, lista de servidores cifrada) foi desenhada e construída do lado do servidor, e foi retirada da app e do núcleo Rust a 9 de dezembro de 2026; a app não inicia sessão em lado nenhum e nada sobre ti ou os teus servidores é guardado nos servidores da X Delta Core. O desenho mantém-se em [docs/account.md](account.md) como especificação. O que a app faz hoje:

<img src="../assets/v1/flows/phone-computer-link.gif" width="100%" alt="Ligar um computador e um telemóvel, com dados de demonstração: o computador mostra um QR code na página Ligar telemóvel e o telemóvel mostra a sua página Computadores com o botão Ligar computador."/>

<sub>Ecrãs reais da app, desenhados a partir do código da app com dados de demonstração, não uma gravação de ecrã. Nesta demonstração a página do computador diz «Indisponível» porque não há um recetor real.</sub>

- **Ligar uma vez.** O computador mostra um QR code (Definições, «Ligar telemóvel»); o telemóvel lê-o (Definições, «Computadores», «Ligar computador»). O computador escuta na porta TCP 47390 (ou nas nove seguintes) enquanto o Vigil corre, e os dois têm de estar na mesma rede Tailscale.
- **Os servidores seguem o telemóvel.** Sempre que o telemóvel tem um servidor onde é **Administrador** e o computador ainda não o tem, o telemóvel pede ao Keel desse servidor que registe a chave do próprio computador, sela o que o Keel assinou e entrega-o ao computador, que verifica cada assinatura do Keel. Corre depois de cada emparelhamento, quando a app volta ao primeiro plano e a cada 2 minutos enquanto está aberta. Os servidores onde o telemóvel é só Operador não podem ser entregues: adiciona-os no computador com um código do Keel.
- **Remover também acompanha.** Um servidor removido no telemóvel é revogado pelo computador no Keel e esquecido aí.
- **Firewall do Windows.** A página da ligação oferece «Permitir na firewall»: um pedido de administrador acrescenta uma regra de entrada para o Vigil nas portas 47390-47399, só para origens privadas e Tailscale.
- **Cada dispositivo tem a sua própria chave e o seu próprio acesso**, revogável no Keel. A ligação nunca dá acesso por si só.
<a name="security-model"></a>
<img src="../assets/v1/sec-05-pt.svg" width="100%" alt="05 — Modelo de segurança, a segurança é a arquitetura"/>

A segurança não é uma funcionalidade do Vigil; é a forma como o Vigil é construído.

**Nenhuma porta nova no servidor, e nenhuma na internet.** O Vigil fala com o painel Keel que já tens, só através da tua rede privada (recomenda-se o Tailscale). Não pede ao servidor para abrir nada para a internet, e o Keel recusa pedidos do Vigil vindos da internet pública.

**A confiança começa no Keel, à frente de uma pessoa.** Adicionar um servidor exige um código mostrado dentro do Keel (como QR code, ou colado num computador), a password da conta, o código 2FA, e um administrador que aprova o dispositivo comparando um código. Uma ligação entre um telemóvel e um computador nunca substitui isto: cada dispositivo continua a precisar da sua própria chave aprovada no Keel.

**As chaves ficam no dispositivo.** Cada dispositivo tem o seu par de chaves. A chave privada é protegida pelo cofre de chaves da plataforma (Keychain nos dispositivos Apple, Android Keystore, DPAPI no Windows) e nunca sai do dispositivo. O Keel guarda só chaves públicas.

**Não há tokens para roubar.** Depois do emparelhamento, cada pedido é assinado pela chave do dispositivo, leva a hora e um nonce de uso único, e é verificado pelo Keel.

**Nada corre nas costas do Keel.** As ações são executadas pelo Keel e registadas no registo de auditoria do Keel. As ações que alteram alguma coisa (reiniciar um projeto, abrir um túnel) pedem uma confirmação no dispositivo. Confirmar cada ação com biometria está previsto, não construído.

| Camada | O que a protege |
|---|---|
| Emparelhamento | Só código do Keel (QR code para um telemóvel, 120 s; código colado para um computador, 5 min), uso único; chave do Keel fixada a partir do código; password e 2FA; código de 6 dígitos comparado e aprovado por uma pessoa no Keel |
| Ligação | Só rede privada (recomenda-se o Tailscale; NetBird, ZeroTier, a rede local ou outra VPN): o Keel só responde ao Vigil a partir de gamas de endereços privados. HTTPS dentro da tailnet com o Tailscale Serve; caso contrário, HTTP simples na rede privada, com um aviso na app, e os pedidos continuam assinados |
| Pedidos | Assinatura Ed25519 sobre método, caminho, hora, nonce e hash do corpo; o Keel recusa um relógio com mais de 60 s de diferença, um nonce visto nos últimos 10 minutos, um dispositivo revogado ou uma assinatura inválida |
| Papéis | Escolhidos no Keel quando o QR code é criado: **operador** (estado, alertas, abrir o painel) ou **administrador** (também túneis, reiniciar um projeto e entregar servidores a um computador) |
| Dispositivo | Chave privada selada pelo cofre de chaves da plataforma; ecrãs escondidos das capturas de ecrã no Android; passwords e códigos 2FA nunca são guardados. Nos telemóveis, um bloqueio da app com um PIN (o Keel define o comprimento mínimo) e biometria opcional; a app do computador não tem bloqueio |
| Perder um dispositivo | Revogá-lo em **Definições → Vigil** no Keel; a chave deixa de ser aceite de imediato |
| Atualizações | Só uma versão assinada com a chave de lançamento da X Delta Core, cuja metade pública está incorporada na app; nunca uma versão mais antiga; cada ficheiro é verificado contra a lista assinada antes de ser instalado. No Android o instalador do sistema pergunta primeiro; no iOS é a App Store que instala as atualizações |
| Ligação telemóvel-computador | Direta pelo Tailscale, sem conta e sem relay; a concessão é assinada pelo Keel e selada com um segredo mostrado só no computador; o Keel só é consultado por um telemóvel Administrador |
| Auditoria | Emparelhamento, revogação e cada ação ficam no registo de auditoria do Keel |

O modelo de ameaças e o formato dos pedidos assinados estão na [arquitetura](architecture.md). Encontraste uma vulnerabilidade? Não abras um issue público; vê o [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-pt.svg" width="100%" alt="06 — Plataformas, estado"/>

| Plataforma | Forma prevista | Estado |
|---|---|---|
| **macOS** | Faixa do notch com legenda ao passar o rato e gaveta da frota (uma cápsula em ecrãs sem notch); item na barra de menus; sem ícone na Dock nem janela da app | Escrito (faixa, gaveta, item na barra de menus, ⌃⌥V, arranque ao iniciar sessão) e compilado pelo CI num runner macOS, mas nunca executado nem testado num Mac; imagem de disco do fluxo de lançamento |
| **Windows** | Cápsula preta no topo do ecrã, ao centro, com legenda ao passar o rato e gaveta da frota; ícone e menu na área de notificação; sem janela na barra de tarefas | Compilado e a funcionar: cápsula, gaveta, área de notificação, Ctrl+Alt+V, arranque opcional com o Windows, instalador, emparelhamento com um código do Keel, servidores a partir de um telemóvel ligado, análise da frota, atualizações assinadas com reversão |
| **Android** | App com os separadores Frota, Alertas e Definições; lê o QR code do Keel | App compilada; falta testá-la num telemóvel físico: emparelhamento por QR code, frota e página do servidor, túnel, reiniciar um projeto, bloqueio por PIN e biometria, ligação a um computador, atualizações assinadas |
| **iOS** | Igual ao Android; iOS 15.5 ou mais recente | Depois |
| **Agente Vigil** (Mac ou PC sem Keel) | Só métricas, uma lista curta de ações seguras | Previsto |
| **Relay e notificações push** | Para servidores sem endereço público; push cifrado | Previsto para o protocolo de emparelhamento v2 |

O Vigil precisa de um servidor com o **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) e o módulo Vigil** (**Definições → Vigil**), e de uma rede privada partilhada pelo servidor e pelos teus dispositivos ([Antes de começar](#before-you-start)).

<a name="documents"></a>
<img src="../assets/v1/sec-07-pt.svg" width="100%" alt="07 — Documentos, onde ler mais"/>

| Documento | O que cobre |
|---|---|
| [Requisitos de produto](prd.md) | Problema, utilizadores, objetivos e não-objetivos, funcionalidades por plataforma, emparelhamento, túneis, ações rápidas, papéis, indicadores de sucesso, marcos |
| [Arquitetura](architecture.md) | Interface Flutter, núcleo Rust partilhado, camadas nativas do notch e da área de notificação, cofres de chaves, modelo de ameaças, pedidos assinados, assinaturas e versões |
| [Conta Vigil](account.md) | Especificação do módulo da conta, do lado do servidor (não usado pela app desde a 0.2.0): chaves, cifra, caixa de correio, limites |
| [Design system](design-system.md) | Tokens de cor, tipografia, espaço, raios e movimento; o notch, os anéis, as imagens das máquinas, cartões, botões e estados |
| [Protocolo de emparelhamento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (inglês) | O contrato entre o Vigil e o XDC Keel (no repositório do Keel) |
| [Contribuir](CONTRIBUTING.md) | Ambiente Flutter e Rust, assinaturas dos ficheiros, o CLA e a revisão |
| [Changelog](CHANGELOG.md) · [Segurança](SECURITY.md) | Versões, e como reportar uma vulnerabilidade em privado |

<a name="licence"></a>
<img src="../assets/v1/sec-08-pt.svg" width="100%" alt="08 — Licença, source-available"/>

O código é **público para qualquer pessoa ler e usar gratuitamente**, incluindo dentro de uma empresa, sob a [XDC Source-Available License 1.0](../../LICENSE). Não é open source: **não pode ser modificado, revendido, redistribuído nem oferecido como serviço**, e as assinaturas do autor não podem ser removidas.

- Cada ficheiro de código leva uma linha de assinatura `XDC-SIG`, acrescentada com `python scripts/sign.py` e verificada automaticamente.
- Queres propor uma melhoria? Abre um pull request: assina o [CLA](CLA.md) uma vez, as verificações correm sozinhas e o PR fica pendente até o autor o rever e aceitar. Vê [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» e «XDC Keel» e o logótipo identificam estes produtos e não podem ser usados para outro.
- As 15 imagens de máquinas foram geradas para o Vigil com um modelo de imagem; vê [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md), que também credita o conjunto anterior do Unsplash.

<br/>

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · imagens geradas por <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
