<div align="center">

<img src="../assets/v1/header-pt.svg" width="100%" alt="XDC Vigil — app companheira do XDC Keel. Os teus servidores sempre à vista no computador e no telemóvel, adicionados só lendo um QR code. Em desenvolvimento."/>

<br/><br/>

<a href="#emparelhar"><img src="../assets/v1/btn-pairing-pt.svg" height="46" alt="Emparelhar"/></a>&nbsp;
<a href="#ecras"><img src="../assets/v1/btn-screens-pt.svg" height="46" alt="Ecrãs"/></a>&nbsp;
<a href="#modelo-de-seguranca"><img src="../assets/v1/btn-security-pt.svg" height="46" alt="Segurança"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **Estado: em desenvolvimento (0.1.0, por lançar).** Ainda não há nenhuma versão publicada nem nada para descarregar. Os ecrãs abaixo são **ilustrações de conceito com dados de demonstração**, desenhadas a partir da especificação do produto, e não capturas de uma app acabada. O que muda em cada versão está no [CHANGELOG](CHANGELOG.md).

<a name="o-que-e"></a>
<img src="../assets/v1/sec-01-pt.svg" width="100%" alt="01 — O que é"/>

**O Vigil é a app companheira do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** No computador (macOS e Windows) vive no notch da câmara, ou numa pequena cápsula preta no topo do ecrã, com um símbolo por servidor. No telemóvel (Android primeiro, iOS depois) é uma app com a frota, os alertas, os túneis e as ações rápidas. Os dois respondem à mesma pergunta, muitas vezes por dia: *está tudo bem com o que tenho em produção?*

É para quem gere um ou vários servidores com o XDC Keel, como programadores, agências e equipas de TI, e que hoje tem de abrir o browser, chegar ao painel e iniciar sessão só para saber se um servidor está bem.

**O que o Vigil não é.** Não é um painel web nem um serviço na nuvem com os dados dos teus servidores: os dados vão do servidor para o teu dispositivo e para mais nenhum sítio. Também não substitui o XDC Keel. O Keel continua a ser o painel completo; o Vigil é o comando à distância e abre o Keel quando precisas.

<a name="ecras"></a>
<img src="../assets/v1/sec-02-pt.svg" width="100%" alt="02 — Ecrãs, desenhados, ainda não construídos"/>

<sub>Ilustrações de conceito geradas a partir da especificação, com dados de demonstração (nomes como <code>prod-web-01</code> são exemplos). Mostram o desenho pretendido, não resultados medidos.</sub>

<img src="../assets/v1/screen-notch-pt.svg" width="100%" alt="O notch: um símbolo por máquina. Cinzento é tudo bem, âmbar é aviso, coral é crítico. Ao passar o rato aparece uma legenda com o nome e o estado de cada máquina numa linha."/>

<img src="../assets/v1/screen-ring-pt.svg" width="100%" alt="A gaveta da frota: cada máquina aparece como três anéis concêntricos (disco, memória, CPU) à volta da sua imagem. A que precisa de atenção aparece maior e ao centro. Um espaço tracejado emparelha outra."/>

<img src="../assets/v1/screen-server-pt.svg" width="100%" alt="A página da máquina: anéis e imagem, estado, sistema e tempo ligado; ações Abrir Keel, Túnel e Terminal; separadores Desempenho, Discos, Acessos, Serviços e Ações; uma confirmação que diz que a ação fica no registo de auditoria do Keel."/>

<img src="../assets/v1/screen-fleet-pt.svg" width="100%" alt="Análise da frota na janela principal: indicadores, tabela comparativa de todas as máquinas com barras de CPU, memória e disco, previsão de disco e tendência de CPU, em 24 horas, 7 ou 30 dias."/>

<img src="../assets/v1/screen-mobile-pt.svg" width="100%" alt="A app no telemóvel: o separador Frota com a máquina que precisa de atenção em anéis grandes, e o ecrã de emparelhamento com o código de seis dígitos a comparar com o do Keel."/>

O desenho (cores, tipografia, os símbolos do notch, os anéis e as imagens das máquinas) está no [design system](../design-system.md) (em inglês).

<a name="emparelhar"></a>
<img src="../assets/v1/sec-03-pt.svg" width="100%" alt="03 — Emparelhar por QR code, só pelo telemóvel, confirmado no Keel"/>

**Um servidor só pode ser adicionado lendo, com o telemóvel, o QR code mostrado no XDC Keel desse mesmo servidor.** Não existe campo para escrever um endereço, um token ou uma password partilhada. Sem QR code não há emparelhamento.

<img src="../assets/v1/flow-pairing-pt.svg" width="100%" alt="Fluxo de emparelhamento: oferta no Keel, leitura e pedido no telemóvel, verificação da assinatura do Keel, aprovação humana no Keel, delegação ao computador."/>

1. **Oferta, no Keel.** Em **Definições → Vigil**, um administrador volta a escrever a password e, se estiver ativo, o código 2FA, e escolhe o papel do dispositivo (operador ou administrador). O Keel mostra um QR code válido durante **120 segundos** e de **uso único**.
2. **Ler e pedir, no telemóvel.** O QR code leva o endereço do painel, o token de uso único e a **chave pública de identidade do Keel**. O telemóvel fixa essa chave antes de qualquer tráfego de rede, para que um proxy no meio não se possa fazer passar pelo Keel. Envia a sua própria chave pública Ed25519, criada no telemóvel; a chave privada nunca sai do dispositivo.
3. **Verificar.** O Keel responde com um código de 6 dígitos e uma assinatura sobre toda a troca. O telemóvel confere a assinatura com a chave do QR code e para se não bater certo.
4. **Aprovação humana, no Keel.** O administrador compara o código do telemóvel com o do Keel e clica em **Aprovar**. Um pedido que ninguém aprova expira ao fim de 5 minutos.
5. **Computador, por delegação.** A app do computador não tem passo de câmara: mostra um QR code com a sua chave, o telemóvel emparelhado lê-o e regista o computador no Keel. Revogar um telemóvel no Keel revoga também os computadores que ele delegou.

O protocolo exato, partilhado com o XDC Keel, está em [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês). Os dois repositórios implementam exatamente esse documento.

<a name="modelo-de-seguranca"></a>
<img src="../assets/v1/sec-04-pt.svg" width="100%" alt="04 — Modelo de segurança, a segurança é a arquitetura"/>

A segurança não é uma funcionalidade do Vigil; é a forma como o Vigil é construído.

**Nenhuma porta nova no servidor.** O Vigil fala com o painel Keel que já tens. Não pede ao servidor para abrir nada.

**A confiança começa no Keel, à frente de uma pessoa.** Adicionar um servidor exige o QR code mostrado dentro do Keel, a password da conta, o código 2FA quando ativo, e um administrador que aprova o dispositivo comparando um código.

**As chaves ficam no dispositivo.** Cada dispositivo tem o seu par de chaves. A chave privada é protegida pelo cofre de chaves da plataforma (Keychain nos dispositivos Apple, Android Keystore, DPAPI no Windows) e nunca sai do dispositivo. O Keel guarda só chaves públicas.

**Não há tokens para roubar.** Depois do emparelhamento, cada pedido é assinado pela chave do dispositivo, leva a hora e um nonce de uso único, e é verificado pelo Keel.

**Nada muda sem confirmação.** As ações são confirmadas no dispositivo com biometria, executadas pelo Keel e registadas na auditoria do Keel.

| Camada | O que a protege |
|---|---|
| Emparelhamento | Só QR code do Keel, uso único, 120 s; chave do Keel fixada a partir do QR code; password e 2FA; código de 6 dígitos comparado e aprovado por uma pessoa no Keel |
| Pedidos | Assinatura Ed25519 sobre método, caminho, hora, nonce e hash do corpo; o Keel recusa um relógio com mais de 60 s de diferença, um nonce visto nos últimos 10 minutos, um dispositivo revogado ou uma assinatura inválida |
| Papéis | Escolhidos no Keel ao aprovar o dispositivo: **operador** (estado, alertas, abrir o painel) ou **administrador** (também túneis e delegar um computador) |
| Dispositivo | Chave privada no cofre de chaves da plataforma; bloqueio da app com biometria ou PIN; passwords e códigos 2FA nunca são guardados |
| Perder um dispositivo | Revogá-lo em **Definições → Vigil** no Keel; a chave deixa de ser aceite de imediato |
| Auditoria | Emparelhamento, revogação e cada ação ficam no registo de auditoria do Keel |

O modelo de ameaças e o formato dos pedidos assinados estão na [arquitetura](../architecture.md) (em inglês). Encontraste uma vulnerabilidade? Não abras um issue público; vê o [SECURITY.md](SECURITY.md).

<a name="plataformas"></a>
<img src="../assets/v1/sec-05-pt.svg" width="100%" alt="05 — Plataformas, estado"/>

| Plataforma | Forma | Estado |
|---|---|---|
| **macOS** | Faixa do notch, legenda ao passar o rato e gaveta da frota; cápsula em ecrãs sem notch; painel na barra de menus; janela principal | Em desenvolvimento |
| **Windows** | Cápsula preta no topo do ecrã, ícone e painel na área de notificação; janela principal | Em desenvolvimento |
| **Android** | App com os separadores Frota, Alertas, Túneis e Conta; lê o QR code do Keel | Em desenvolvimento |
| **iOS** | Igual ao Android | Depois |
| **Agente Vigil** (Mac ou PC sem Keel) | Só métricas, uma lista curta de ações seguras | Previsto |
| **Relay e notificações push** | Para servidores sem endereço público; push cifrado | Previsto para o protocolo v2 |

O Vigil precisa de um servidor com o **XDC Keel e o módulo Vigil** (**Definições → Vigil**), que está a ser acrescentado ao Keel em paralelo com esta app.

<a name="documentos"></a>
<img src="../assets/v1/sec-06-pt.svg" width="100%" alt="06 — Documentos, onde ler mais"/>

| Documento | O que cobre |
|---|---|
| [Requisitos de produto](../prd.md) (inglês) | Problema, utilizadores, objetivos, funcionalidades por plataforma, emparelhamento, túneis, ações rápidas, papéis, indicadores, marcos |
| [Arquitetura](../architecture.md) (inglês) | Interface Flutter, núcleo Rust partilhado, notch e área de notificação nativos, cofres de chaves, ameaças, pedidos assinados, assinaturas e versões |
| [Design system](../design-system.md) (inglês) | Tokens de cor, tipografia, espaço, raios e movimento; o notch, os anéis, as imagens das máquinas, cartões, botões e estados |
| [Protocolo de emparelhamento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (inglês) | O contrato entre o Vigil e o XDC Keel (no repositório do Keel) |
| [Contribuir](CONTRIBUTING.md) | Ambiente Flutter e Rust, assinaturas dos ficheiros, o CLA e a revisão |
| [Changelog](CHANGELOG.md) · [Segurança](SECURITY.md) | Versões, e como reportar uma vulnerabilidade em privado |

<a name="licenca"></a>
<img src="../assets/v1/sec-07-pt.svg" width="100%" alt="07 — Licença, source-available"/>

O código é **público para qualquer pessoa ler e usar gratuitamente**, incluindo dentro de uma empresa, sob a [XDC Source-Available License 1.0](../../LICENSE). Não é open source: **não pode ser modificado, revendido, redistribuído nem oferecido como serviço**, e as assinaturas do autor não podem ser removidas.

- Cada ficheiro de código leva uma linha de assinatura `XDC-SIG`, acrescentada com `python scripts/sign.py` e verificada automaticamente.
- Queres propor uma melhoria? Abre um pull request: assina o [CLA](CLA.md) uma vez, as verificações correm sozinhas e o PR fica pendente até o autor o rever e aceitar. Vê [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» e «XDC Keel» e o logótipo identificam estes produtos e não podem ser usados para outro.

<br/>

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · imagens geradas por <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
