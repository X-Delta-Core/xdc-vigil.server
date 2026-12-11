<p align="right">
<a href="../prd.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/prd.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/prd.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/prd.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/prd.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-prd-pt.svg" width="100%" alt="XDC Vigil · Requisitos de produto — o que o Vigil tem de fazer. Problema, utilizadores, objetivos, funcionalidades e marcos."/>

# Vigil · Requisitos de produto

| | |
|---|---|
| **Produto** | Vigil (XDC Vigil), da X Delta Core |
| **Companheiro de** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), o painel de gestão instalado em cada servidor Linux |
| **Estado** | Em desenvolvimento · versão 0.2.0 (pré-1.0). Os protótipos são publicados automaticamente nas GitHub Releases (instaladores sem assinatura para Windows, macOS e Android); as etiquetas `v0.1.5` e `v0.2.0` existem. Windows e Android são as plataformas em uso; o macOS está escrito mas ainda não correu num Mac; o iOS vem depois |
| **Fontes** | Especificação funcional e técnica do Vigil v2.2 (interna); [protocolo de emparelhamento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês; faz fé para o emparelhamento e a API de dispositivos) |
| **Relacionados** | [Arquitetura](architecture.md) · [Conta Vigil](account.md) (desenho, não está na app) · [Design system](design-system.md) |

Quando este documento e o protocolo de emparelhamento não coincidem, vale o protocolo: é o contrato que os dois repositórios implementam. Os itens marcados **v1** estão cobertos hoje por esse contrato; os itens marcados **precisa do protocolo v2** são requisitos de produto que o contrato ainda não suporta. As secções descrevem o produto como especificado; onde a app da versão 0.2.0 ainda não faz alguma coisa, o texto diz **previsto** ou indica o estado atual.

## 1. Problema

Para saber se um servidor está bem, o dono tem de abrir o browser, chegar ao painel Keel (muitas vezes por um túnel SSH) e iniciar sessão. Nada o avisa de imediato quando algo falha, e não há forma segura de agir sobre um servidor quando está longe do computador.

## 2. Utilizadores

| Quem | O que precisa do Vigil |
|---|---|
| Programadores com um ou poucos servidores | Ver num relance que a produção está bem; abrir o Keel depressa quando não está |
| Agências que gerem servidores de clientes | Muitos servidores numa só vista, agrupados por cliente; saber qual precisa de atenção primeiro |
| Equipas de TI | Alertas que chegam à pessoa certa, e ações que ficam auditadas no Keel |
| Clientes da X Delta Core com contrato de manutenção | Uma vista simples e de confiança dos servidores que a X Delta Core gere para eles |

Todos os utilizadores já usam o **XDC Keel** nos servidores que querem vigiar. Os computadores sem Keel ficam cobertos mais tarde pelo agente Vigil (secção 5.3).

## 3. Objetivos e não-objetivos

### Objetivos
1. **Responder a "está tudo bem?" num relance**, no computador e no telemóvel.
2. **Avisar o utilizador quando algo falha**, sem ele ter de ir ver.
3. **Deixá-lo agir depressa e em segurança**: abrir o Keel, abrir um túnel, reiniciar um serviço, sempre confirmado no dispositivo e auditado no Keel.
4. **Tornar impossível adicionar um servidor por engano ou por um atacante**: só com um código mostrado no Keel desse mesmo servidor (um QR code para um telemóvel, ou texto colado para um computador), com password, 2FA e uma aprovação humana.

### Não-objetivos
- **Não é um painel web nem um serviço na nuvem.** Os dados dos servidores vão do servidor para os dispositivos do utilizador. A X Delta Core não os guarda.
- **Não substitui o Keel.** O Keel continua a ser o painel completo; o Vigil abre-o quando é preciso.
- **Nenhuma forma manual de adicionar um servidor.** Nenhum campo de endereço, nenhuma introdução de token, nenhuma password partilhada, nunca.
- **Nenhuma configuração do servidor a partir do Vigil.** Definições, deploys, domínios e cópias de segurança ficam no Keel.

## 4. Princípios

1. **Segurança primeiro.** A segurança é a arquitetura, não uma funcionalidade. Quando um requisito entra em conflito com a segurança, ganha a segurança e o requisito muda.
2. **Nenhuma porta nova no servidor.** O Vigil nunca pede ao servidor para abrir uma porta para ele, e só fala com ele através de uma rede privada (recomenda-se o Tailscale), nunca pela internet pública.
3. **Confiança só a partir do Keel, à frente de uma pessoa.** Um código mostrado dentro do Keel, password, 2FA, e um administrador que aprova o dispositivo. Nada fora do Keel, como a ligação entre o telemóvel e o computador, dá alguma vez acesso a um servidor por si só.
4. **As chaves ficam no dispositivo.** Cada dispositivo tem o seu par de chaves, protegido pelo cofre de chaves da plataforma. O Keel guarda só chaves públicas.
5. **Nada muda sem confirmação.** Cada ação é confirmada no dispositivo, executada pelo Keel e registada no registo de auditoria do Keel. Hoje a confirmação é um diálogo simples; confirmar cada ação com biometria está previsto.
6. **Calmo por omissão.** Cinzento quando está tudo bem. Nada pisca sem motivo.

## 5. Funcionalidades por plataforma

### 5.1 Computador: macOS e Windows

O Windows 10 e 11 estão compilados, a funcionar e testados. O código do macOS está escrito e é compilado pelo CI em runners macOS, mas nunca correu num Mac real. Não há versão de desktop para Linux.

O computador responde à pergunta principal a partir do notch da câmara, em três níveis de detalhe. **Não há uma janela normal da app**: a faixa é a app, e tudo abre a partir dela.

| Nível | O que o utilizador vê |
|---|---|
| **1 · Notch fechado** | Uma faixa preta prolonga o notch para os dois lados. À esquerda: um símbolo por cada coisa vigiada (ponto = servidor, quadrado pequeno = site publicado, ponto oco = sem contacto, ponto muito pequeno = manutenção). À direita: túneis abertos com o tempo restante, e o anel de disponibilidade da frota. Cinzento quando está tudo bem, âmbar para um aviso, coral para crítico |
| **2 · Passar o rato** | Desce uma legenda com cada símbolo, o seu nome e o seu estado numa linha ("admin.example.com · certificado expira em 6 d"). Rodapé: "Clica para abrir · clique direito para Definições" |
| **3 · Clique: a gaveta da frota** | Um clique, o ícone na área de notificação ou na barra de menus, ou `Ctrl+Alt+V` / `⌃⌥V` abre-a. Cabeçalho com um resumo numa linha, um seletor Completo / Leve, **Análise** e **Definições**; cada máquina como três anéis concêntricos (disco, memória, CPU) à volta da sua fotografia, a que precisa de atenção maior e ao centro; um espaço tracejado para emparelhar outra; em Completo, uma faixa de indicadores (objetivo: cartões para o alerta principal, o túnel ativo e a atividade mais recente); uma barra de pesquisa; a legenda dos anéis. A página do servidor, o emparelhamento, a ligação ao telemóvel, as definições e a análise abrem dentro da gaveta. Por baixo dos números da frota, uma linha de estado mostra quando os dados foram atualizados pela última vez, se há um telemóvel ligado, e a versão ou uma atualização pendente |

Comportamento dos estados na faixa:

| Estado | Comportamento |
|---|---|
| Tudo bem | Só símbolos cinzentos |
| Aviso (disco, memória, certificado a expirar) | O símbolo fica âmbar e a faixa mostra o motivo durante 4 s |
| Crítico (serviço parado, site em baixo) | Coral, a pulsar, e uma mensagem que fica até ser vista; enviá-la para o telemóvel está previsto (precisa de push, protocolo v2) |
| Sem contacto | Símbolo oco e o tempo desde o último contacto |

**Fotografias das máquinas.** Cada máquina tem uma fotografia do seu tipo para ser reconhecida num relance: Mac mini, Mac Studio, Mac Pro, iMac, MacBook, portátil, computador de secretária, mini PC, Raspberry Pi, NAS, VPS, nuvem, contentor, telemóvel, ou um servidor genérico quando o tipo é desconhecido. O Keel deteta o tipo (`server.hardware.kind`) e um administrador pode corrigi-lo no Keel; o Vigil segue o que o Keel indica e não tem escolha própria. As fotografias vêm com a app; nenhuma fotografia das máquinas do próprio utilizador é tirada ou enviada.

**Página do servidor** (dentro da gaveta, com "‹ Frota" para voltar): anéis e fotografia, nome, estado, modelo e sistema, tipo de ligação, tempo ligado e temperatura; ações principais **Abrir Keel** e **Túnel…** (o túnel de 15 minutos, administrador); o **Terminal** (administrador) está previsto.

Hoje a página do servidor tem quatro separadores: Desempenho, Diagnóstico, Alertas e Acesso. A tabela abaixo é o desenho-alvo, não o que a app mostra ainda:

| Separador | Conteúdo |
|---|---|
| Desempenho | Gráficos de CPU, memória e rede (24 h) e uma tabela do sistema |
| Discos | Cada volume com espaço usado e livre, uma previsão de quando enche ao ritmo atual, taxas de leitura e escrita, saúde SMART |
| Acessos | Resumo de hoje e os acessos mais recentes: sessões do Keel, ações feitas a partir do Vigil, SSH por chave, tentativas recusadas com o IP de origem e o bloqueio aplicado |
| Serviços | Serviços systemd e contentores Docker com estado, memória, tempo ligado e *Reiniciar* |
| Ações | Grelha de ações rápidas (secção 8) |

As confirmações aparecem na própria gaveta ("Reiniciar o nginx em prod-web-01? Fica no registo de auditoria do Keel."), e depois o resultado. As ações ao nível dos serviços precisam do protocolo v2; vê a secção 8.

**Análise**, aberta a partir da gaveta (hoje: uma tabela com os valores atuais de cada servidor), com o objetivo de um período de 24 h, 7 d ou 30 d: indicadores (disponibilidade, média e pico de CPU, tráfego, acessos bloqueados, alertas abertos), uma tabela comparativa de todas as máquinas, tendências de CPU das máquinas mais ocupadas, uma previsão de disco ordenada pela que enche primeiro, acessos por dia e os IPs com mais tentativas, alertas abertos e túneis em uso, e um relatório PDF do período. O histórico é guardado cifrado no dispositivo; nenhum servidor da X Delta Core o guarda.

**Outras superfícies no computador:**
- **Área de notificação e barra de menus:** um ícone na área de notificação do Windows e na barra de menus do macOS, com Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições e Sair do Vigil. Previsto no macOS: um painel na barra de menus com a frota numa frase, um anel pequeno por servidor, uma lista "Precisa de ti" e atalhos.
- **Windows e Macs sem notch:** a mesma fila de símbolos numa cápsula preta centrada no topo do ecrã, sempre visível, com a mesma legenda e a mesma gaveta. Atalho `Ctrl+Alt+V` (`⌃⌥V` no macOS).
- **Arrancar com o sistema:** opcional em Definições, desligado por predefinição.
- **Definições (hoje):** arrancar com o sistema, a ligação ao telemóvel, as atualizações e a licença. Previsto: alertas e limiares, aparência (cor de destaque, densidade, métricas dos anéis, o que o notch fechado mostra: todos os sinais, só alertas, ou nada), abrir ao passar o rato, som e atalho global, sempre com "repor predefinições".
- **Primeira utilização (prevista):** explica o emparelhamento por QR code, pede as permissões necessárias (notificações; a câmara só onde é usada uma câmara) e deixa o utilizador escolher Completo ou Leve.
- **Modo de demonstração** com dados fictícios, para apresentações e capturas de ecrã públicas sem expor servidores reais.

### 5.2 Telemóvel: Android primeiro, iOS depois

A app Android está compilada e em uso; falta ainda um teste num telemóvel Android físico. O iOS vem depois (precisa da versão 15.5 ou mais recente, TestFlight ou App Store; o CI compila-o sem assinatura).

O telemóvel tem três separadores (Frota, Alertas, Definições) numa barra flutuante, com destaque dourado e só tema escuro:

| Separador | Conteúdo |
|---|---|
| **Frota** (Frota) | Um campo de pesquisa, a frota numa frase, o servidor que precisa de atenção em anéis grandes, os outros em cartões pequenos, e contadores (sites publicados, alertas ativos, servidores em contacto) |
| **Alertas** (Alertas) | Lista cronológica dos alertas do Keel. *Tomar conhecimento* e *Silenciar* estão previstos (precisam do protocolo v2) |
| **Definições** (Definições) | Computadores (ligar um computador), Código e biometria (bloqueio da app), este dispositivo (impressão digital da chave), Rede privada (atalho para o Tailscale), Atualizações, Serviços de IA (atalhos que abrem o Claude, o ChatGPT, o Gemini e o Grok no navegador do sistema; o Vigil não trata de nenhum início de sessão nem dados deles) e Sobre |

**Detalhe do servidor:** anéis e fotografia; CPU, memória, disco e rede; processos em execução; **Abrir Keel** (só pelo túnel do próprio servidor); ações rápidas: *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (põe um reinício em fila no Keel, depois de uma confirmação) e *Copiar resumo*; um gráfico do histórico de CPU, memória e disco quando o Keel o fornece; a lista de sites; alertas; o último deploy e o estado do reinício dos projetos (Keel 0.9.2 ou mais recente); *Remover deste dispositivo*. Previsto: gráficos de 1 h, 24 h e 7 d, serviços systemd e contentores Docker, dias do certificado HTTPS e última cópia de segurança.

**Extras da plataforma:** bloqueio da app com PIN e, opcionalmente, biometria (implementado nos telemóveis; secção 10). Previsto: widgets no ecrã principal (só leitura: estado e número de alertas); notificações push sem dados sensíveis no texto por omissão (**precisa do protocolo v2**).

O telemóvel é o dispositivo que lê o QR code do Keel e que partilha servidores com os computadores do utilizador (secção 6.3). Um computador sem telemóvel pode emparelhar diretamente com um código colado a partir do Keel (secção 6.3).

### 5.3 Agente Vigil: Macs e PCs sem Keel (previsto)

Um agente leve, assinado e notarizado (`.pkg` no macOS, `.msi` no Windows) para computadores de trabalho. Emparelha da mesma forma (o agente mostra um QR code de uso único), envia só métricas (CPU, GPU, memória, temperatura, discos, dispositivos ligados, apps que mais consomem) e permite uma lista curta e fixa de ações seguras com pré-visualização e confirmação (limpar caches que se reconstroem sozinhas, esvaziar o lixo, ejetar um disco, reiniciar uma app). Sem túneis, sem terminal, sem acesso a ficheiros. O seu protocolo ainda não está definido.

## 6. Emparelhamento

### 6.1 Requisitos (v1)

| # | Requisito |
|---|---|
| P1 | Um servidor é adicionado **só com um código mostrado no Keel desse mesmo servidor**: lido como QR code por um telemóvel, ou colado como texto num computador sem telemóvel (secção 1.1 do contrato). Não há campo para endereço, IP, token ou password, nem outro caminho |
| P2 | O Keel só mostra o código a um administrador com sessão iniciada que acabou de voltar a escrever a password e o código 2FA, e que escolheu o papel do dispositivo. O Keel recusa criar uma oferta enquanto o 2FA estiver desativado nessa conta |
| P3 | O código é de **uso único** e válido durante **120 segundos** (um código para um computador: **5 minutos**). Leva o endereço do painel, o token e a **chave pública de identidade do Keel** |
| P4 | O dispositivo **fixa a chave do Keel a partir do código** antes de qualquer tráfego de rede e verifica a assinatura do Keel sobre a transcrição do emparelhamento. Uma diferença para o emparelhamento, sem forma de continuar |
| P5 | O dispositivo cria o seu próprio par de chaves **Ed25519**; a chave privada é protegida pelo cofre de chaves da plataforma e nunca sai do dispositivo |
| P6 | Os dois ecrãs mostram o mesmo **código de 6 dígitos**. O emparelhamento só termina depois de o administrador o comparar e clicar em **Aprovar** no Keel. Os pedidos não aprovados expiram ao fim de **5 minutos** |
| P7 | O Keel guarda a chave pública do dispositivo, o nome, a plataforma e o papel, a conta que o emparelhou, o telemóvel que o delegou (no caso de um computador), o endereço do painel e quando e a partir de que IP foi visto pela última vez. Nunca uma chave privada |
| P8 | Cada pedido seguinte é **assinado**, limitado no tempo e de uso único (secção 10) |
| P9 | **Só rede privada.** O Vigil só chega ao Keel através de uma rede privada partilhada pelo servidor e pelos dispositivos do utilizador: Tailscale (recomendado), NetBird, ZeroTier, a rede local ou outra VPN. O endereço no código do Keel é o endereço privado do servidor; o Keel recusa criar um código enquanto a rede não estiver pronta e recusa pedidos do Vigil vindos de fora das gamas privadas. A app mostra uma lista de verificação antes de emparelhar e, quando um dispositivo está fora da rede, di-lo e oferece abrir ou instalar o Tailscale |

### 6.2 O que o utilizador faz

1. Uma vez: no Keel, **Definições → Vigil → Rede privada da aplicação**, configurar o Tailscale (ou outra rede privada); instalar o Tailscale no telemóvel e iniciar sessão com a mesma conta.
2. No Keel: **Definições → Vigil → Emparelhar**, password e 2FA, escolher o papel. Aparece um QR code.
3. No telemóvel: em **Frota**, adicionar um servidor, confirmar a lista de verificação da rede privada, ler o código.
4. O telemóvel mostra um código de 6 dígitos. No Keel, o administrador confirma que coincide e aprova.
5. O servidor aparece na frota do telemóvel.

Objetivo: do QR code ao primeiro gráfico em **menos de 60 segundos** (secção 12).

### 6.3 Computador: por ligação ao telemóvel ou por código

**Por ligação direta ao telemóvel (implementado).** Não há relay nem conta online: nada fica guardado nos servidores da X Delta Core. No computador, **Ligar telemóvel** mostra uma vez um QR code com a sua chave pública, os seus endereços Tailscale e um segredo; o computador escuta depois permanentemente enquanto o Vigil corre (porta TCP 47390, ou uma das nove seguintes). O telemóvel lê-o uma vez (**Definições › Computadores**) e guarda-o no cofre de chaves do sistema. Sempre que o telemóvel tem um emparelhamento de Administrador que falta ao computador e o computador está alcançável (mesma rede Tailscale), o telemóvel pede ao Keel desse servidor que registe a chave do computador (`POST /api/vigil/v1/devices`, papel de administrador); o Keel decide e assina a concessão. O telemóvel sela as concessões com o segredo e envia-as ao computador, que verifica cada assinatura do Keel (secção 6.1 do contrato) e adiciona os servidores, fazendo depois o seu primeiro pedido assinado a cada um. Isto corre depois de cada emparelhamento, quando a app volta ao primeiro plano e a cada 2 minutos enquanto está aberta. Os emparelhamentos de Operador não podem ser partilhados. Remover um servidor no telemóvel remove-o também no computador, e revoga no Keel o acesso do próprio computador; o computador indica o que tem. No Windows, a página da ligação oferece **Permitir na firewall** (um pedido de administrador). O Keel aceita no máximo 5 computadores por telemóvel.

**Por código («Adicionar com código»).** Para quem não tem telemóvel. No Keel, o administrador escolhe um código para um computador (password e 2FA como sempre) e copia-o; é válido durante **5 minutos** e de uso único, e é um segredo durante esse tempo. O computador cola-o, fixa a chave do Keel a partir dele, faz o pedido como computador e mostra o código de 6 dígitos; o administrador aprova-o no Keel. Um computador emparelhado assim é um dispositivo de primeiro nível: não pode delegar servidores noutros dispositivos.
Revogar um telemóvel no Keel revoga também todos os computadores que ele delegou.

### 6.4 Perder um dispositivo

O utilizador revoga-o em **Definições → Vigil** no Keel (ou a partir de outro dispositivo emparelhado, **precisa do protocolo v2**). A sua chave deixa de ser aceite de imediato. Um dispositivo também se pode desemparelhar de um servidor (`DELETE /api/vigil/v1/devices/self`), e depois apaga a ligação a esse servidor. A chave do dispositivo é partilhada por todos os servidores com que o dispositivo está emparelhado, por isso fica até os dados da app serem apagados.

### 6.5 Conta Vigil (opcional)

**Estado: não está na app.** A conta Vigil online foi retirada da app e do núcleo Rust na 0.2.0; nada na app inicia sessão nem sincroniza, e a ligação direta ao telemóvel (secção 6.3) substituiu a caixa de correio da conta. Resta o módulo do lado do servidor (`Xdc.Modules.Vigil` no xdc-api) e o desenho em [account.md](account.md), mantidos como especificação e para um possível regresso. Os requisitos abaixo descrevem esse desenho.

A conta Vigil manteria a mesma lista de servidores em todos os dispositivos de um utilizador e levaria a entrega do telemóvel ao computador sem rede partilhada. O desenho completo está em [account.md](account.md).

| # | Requisito |
|---|---|
| A1 | A conta é **opcional**; todas as funcionalidades do Vigil funcionam sem ela |
| A2 | Início de sessão com **Google** (navegador do sistema) ou com a **conta X Delta Core** (e-mail, password e o código de verificação em dois passos quando está ativo). Nenhum outro fornecedor |
| A3 | **Conhecimento zero:** a lista de servidores é cifrada nos dispositivos com uma chave do cofre que o servidor da conta nunca vê |
| A4 | Um novo dispositivo fica **pendente** até um dispositivo de confiança o aprovar, depois de o utilizador comparar o mesmo **código de 6 dígitos** nos dois ecrãs |
| A5 | A conta **nunca dá acesso a um servidor**: cada dispositivo mantém o seu próprio emparelhamento e chave do Keel, e as chaves do Keel nunca são sincronizadas |
| A6 | Com a app aberta, um telemóvel que é **Administrador** num servidor delega-o aos computadores da conta e envia-o pela caixa de correio da conta; os servidores onde é só Operador aparecem no computador como «abrir no telemóvel para autorizar» |
| A7 | Revogar um dispositivo da conta roda a chave do cofre; perder todos os dispositivos é perder o cofre, e a app avisa antes de começar um novo, vazio |

## 7. Túneis

| Requisito | Estado |
|---|---|
| **Abrir Keel** obtém do Keel uma ligação de uso único que inicia a sessão do utilizador no painel (válida 60 s, uso único). Na 0.2.0 abre só pelo túnel do próprio servidor (precisa do Keel 0.9.2 ou mais recente): um dispositivo administrador abre primeiro o túnel de 15 minutos; um dispositivo operador não o pode abrir. A ligação abre no navegador do sistema | v1 (`POST /api/vigil/v1/dashboard`, operador; túnel: administrador) |
| **Túnel temporário de acesso ao Keel** para servidores só alcançáveis pelo próprio túnel do Keel: 5 a 120 minutos, endereço e expiração devolvidos pelo Keel, pode ser fechado antes | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, administrador) |
| Cada túnel aberto é visível na faixa do notch e na gaveta, com a contagem decrescente e um botão *Fechar* | v1 (lado do cliente) |
| No computador, portas locais só em `127.0.0.1`, nunca noutra interface | Requisito para qualquer reencaminhamento local |
| Túneis para outros destinos permitidos (site de staging, base de dados, cache), com a lista permitida guardada no Keel por servidor e um papel mínimo por destino | Precisa do protocolo v2 |
| No telemóvel, o Keel abre numa vista segura dentro da app, não no browser do sistema | Precisa do protocolo v2 (a ligação da v1 é pensada para um browser) |

## 8. Ações rápidas

Todas as ações são **executadas pelo Keel**; o Vigil só pede. O Keel mostra e regista o resultado. Na coluna *Confirmação*, "Biometria" é o objetivo: hoje as ações que existem pedem um diálogo de confirmação simples, e a biometria por ação está prevista. O telemóvel tem também *Reiniciar projeto*, que põe em fila no Keel o reinício de um projeto (Keel 0.9.2) depois de uma confirmação.

| Ação | Computador | Telemóvel | Papel | Confirmação | Estado |
|---|:-:|:-:|---|---|---|
| Abrir Keel (painel completo) | Sim | Sim | Operador | Biometria | v1 |
| Abrir túnel de acesso ao Keel | Sim | Limitado | Administrador | Biometria + 2FA | v1 |
| Reiniciar um serviço systemd | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Reiniciar ou parar um contentor Docker | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Registos recentes (200 linhas) | Sim | Sim | Operador | Nenhuma | Precisa do protocolo v2 |
| Cópia de segurança agora | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Renovar um certificado HTTPS | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Modo de manutenção | Sim | Sim | Administrador | Biometria + 2FA | Precisa do protocolo v2 |
| Terminal | Sim | Não | Administrador | Biometria + 2FA | Precisa do protocolo v2 |
| Reiniciar o servidor | Sim | Sim | Administrador | Biometria + 2FA + escrever o nome do servidor | Precisa do protocolo v2 |

## 9. Papéis

O papel é escolhido no Keel quando é feita a oferta de emparelhamento, e o dispositivo pode ser revogado aí a qualquer momento. O Keel não tem forma de mudar o papel de um dispositivo emparelhado: para o mudar, revoga o dispositivo e emparelha-o de novo.

| Capacidade | Operador | Administrador |
|---|:-:|:-:|
| Ver estado, métricas e alertas | Sim | Sim |
| Abrir o painel do Keel (ligação de uso único) | Sim | Sim |
| Abrir e fechar o túnel de acesso ao Keel | Não | Sim |
| Delegar um computador | Não | Sim |
| Desemparelhar-se | Sim | Sim |

A especificação descreve também um papel **só de leitura** (só estado e alertas). O protocolo v1 tem apenas operador e administrador; um papel só de leitura precisa do protocolo v2.

## 10. Requisitos não funcionais

### Segurança (primeiro)
- Emparelhamento exatamente como na secção 6. Qualquer verificação falhada para o fluxo; não há "continuar mesmo assim".
- Cada pedido depois do emparelhamento leva `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` e uma `X-Vigil-Signature` Ed25519 sobre método, caminho, hora, nonce e hash do corpo. Sem bearer tokens.
- Só rede privada (P9): o Keel só responde ao Vigil a partir de gamas de endereços privados. HTTPS quando a rede o oferece (Tailscale Serve), caso contrário HTTP simples na rede privada com um aviso visível; nenhum redirecionamento seguido; respostas com tamanho limitado.
- As passwords e os códigos 2FA seguem para o Keel e nunca são guardados pelo Vigil.
- Guardado no dispositivo, selado pelo cofre de chaves da plataforma: a chave do dispositivo e os servidores emparelhados (endereço, chave do Keel fixada, id do dispositivo, papel). Previsto: preferências e uma cache de métricas recentes. Nunca guardado: passwords, códigos 2FA, conteúdo de ficheiros, variáveis de ambiente, credenciais de bases de dados.
- Bloqueio da app (implementado só nos telemóveis, não no computador): um PIN cujo comprimento mínimo é dado pelo Keel e, opcionalmente, biometria; a app bloqueia quando passa para segundo plano, com um atraso crescente depois de tentativas erradas. Previsto: confirmação biométrica de cada ação e um atraso de bloqueio configurável.
- Ecrãs escondidos do seletor de apps e capturas de ecrã bloqueadas no Android (`FLAG_SECURE`); cópias de segurança desativadas.
- Previsto: um dispositivo com root ou jailbreak recebe um aviso e, por omissão, não pode executar ações de administrador.
- Cada decisão de confiança vive no núcleo Rust partilhado e está coberta por testes e por vetores de verificação cruzada com o Keel.

### Privacidade
- Sem analítica nem rastreio dos dados dos servidores. Os dados dos servidores só vão para os dispositivos do utilizador.
- Modo de demonstração para qualquer captura de ecrã ou apresentação pública.

### Desempenho e calma
- Custo quase nulo em repouso no computador: só redesenha quando chegam dados novos.
- Métricas a cada 2 s enquanto uma gaveta ou uma página de servidor está aberta, a cada 60 s em segundo plano (objetivo; a API v1 é consultada periodicamente, e ainda não há sincronização em segundo plano).

### Acessibilidade
- Cada estado é indicado pela forma além da cor (ponto, quadrado, oco, ponto pequeno; texto na legenda).
- "Reduzir movimento" transforma a transformação da gaveta num desvanecimento rápido e para a animação não essencial.
- Acesso por teclado à gaveta e à barra de comandos no computador.

### Integridade do código
- Cada ficheiro de código leva uma linha de assinatura `XDC-SIG` (`python scripts/sign.py`), verificada no CI. Os instaladores **ainda não** têm assinatura de código (sem certificado Windows nem conta Apple Developer), por isso o SmartScreen e o Gatekeeper avisam na primeira instalação; as compilações Android usam a chave de assinatura dos segredos do CI.
- As **atualizações** só são instaladas quando estão assinadas com a chave de lançamento da X Delta Core fixada na app (fixada desde 2026-12-08, por isso as atualizações dentro da app estão ativas), nunca para uma versão mais antiga, e só depois de cada ficheiro ser verificado contra o manifesto assinado. O utilizador escolhe quando instalar, ou liga a instalação automática onde a plataforma o permite; uma atualização no computador que não arranque volta sozinha à versão anterior. O Android usa o instalador do sistema; no iOS as atualizações virão da App Store ([arquitetura](architecture.md#updates)).

## 11. Alertas

As regras de alerta são **avaliadas pelo Keel**, por isso não dependem de o Vigil estar aberto. Valores por omissão da especificação:

| Regra | Condição | Gravidade |
|---|---|---|
| Servidor sem contacto | Sem contacto durante 90 s | Crítica |
| Serviço parado | Um serviço monitorizado está inativo | Crítica |
| Site em baixo | Um site publicado não responde 3 vezes seguidas | Crítica |
| Disco quase cheio | Acima de 90 % durante 10 min | Alta |
| Memória esgotada | Acima de 95 % durante 5 min | Alta |
| Certificado a expirar | Menos de 7 dias | Alta |
| Cópia de segurança falhada | A última cópia falhou ou tem mais de 26 h | Média |
| CPU alta | Acima de 90 % durante 15 min | Média |
| Keel desatualizado | Mais de 2 versões atrás | Baixa |

Na v1, o Vigil lê os alertas recentes com `GET /api/vigil/v1/alerts`. A entrega por push (cifrada de ponta a ponta, através de um relay) e tomar conhecimento ou silenciar um alerta a partir do Vigil **precisam do protocolo v2**. Um horário de "não incomodar" com exceção para alertas críticos é uma definição do lado do cliente.

## 12. Indicadores de sucesso

Objetivos da especificação. São metas para medir quando a app estiver a correr, não resultados.

| Indicador | Objetivo |
|---|---|
| Do QR code ao primeiro gráfico | Menos de 60 s |
| Alerta crítico no dispositivo depois de o Keel o detetar | Menos de 10 s (precisa de push, v2) |
| Abrir o Keel a partir do computador | Menos de 3 s |
| Portas abertas nos servidores por causa do Vigil | Zero |
| Ações executadas sem confirmação e sem registo de auditoria | Zero |

## 13. Marcos

Adaptados do plano de entregas da especificação à tecnologia escolhida (Flutter e um núcleo Rust partilhado). Cada marco termina com uma verificação que pode ser demonstrada. Estado na 0.2.0: o marco 0 está concluído; os marcos 1 e 3 estão em grande parte construídos (o Windows corre; a app Android está compilada e espera um teste num telemóvel físico); o marco 2 está escrito mas nunca correu num Mac; os marcos 4 a 7 não foram iniciados.

| Marco | Entrega | Concluído quando |
|---|---|---|
| **0 · Núcleo e protocolo** | `vigil-core` (QR, emparelhamento, chaves, pedidos assinados, cliente do Keel), vetores de verificação cruzada, módulo Vigil do Keel | Um dispositivo emparelha com um servidor Keel de teste e lê o seu resumo, e o registo de auditoria do Keel mostra-o |
| **1 · Android** | App no telemóvel: emparelhamento por QR code, Frota, Alertas, Definições, cofre de chaves, bloqueio da app com PIN e biometria, ligação aos computadores do utilizador | Emparelhar um servidor a partir do telemóvel e abrir o Keel a partir dele |
| **2 · macOS** | Faixa do notch, legenda, gaveta com anéis, página do servidor, item e painel na barra de menus, ligação ao telemóvel | Abrir o Keel de um servidor remoto em 2 cliques, sem nenhuma porta aberta nele |
| **3 · Windows** | Cápsula, legenda, gaveta, menu na área de notificação, Windows Hello | Paridade com o macOS |
| **4 · Revisão de segurança** | Revisão de segurança externa e teste de intrusão do protocolo e das apps | Nenhuma falha crítica ou alta em aberto |
| **5 · Protocolo v2** | Relay para servidores sem endereço público, push cifrado, ações rápidas além da v1, papel só de leitura, respostas assinadas | Acordado e implementado no Vigil e no Keel ao mesmo tempo |
| **6 · iOS** | App iOS e widgets | Paridade com o Android |
| **7 · Agente Vigil** | Agente para Macs e PCs sem Keel | Emparelhar um computador de trabalho e ver as suas métricas |

## 14. Riscos e decisões em aberto

| Tema | Risco ou pergunta | Resposta atual |
|---|---|---|
| Notch no macOS | A Apple não tem API oficial para o notch | A própria janela da app, sem moldura, acima da barra de menus, posicionada com as áreas superiores auxiliares do ecrã, deixando passar os cliques fora da faixa; uma cápsula em ecrãs sem notch |
| Ed25519 e cofres de chaves de hardware | O Secure Enclave só assina com P-256; o Ed25519 no Android Keystore depende do dispositivo | A semente Ed25519 é selada pelo cofre de chaves da plataforma e usada só dentro do núcleo Rust para assinar (vê a [arquitetura](architecture.md#keys-and-keystores)) |
| Ligação ao computador sem rede partilhada | A ligação telemóvel-computador precisa de os dois dispositivos se alcançarem, na prática na mesma rede Tailscale | O contrato 6.1 cobre a delegação; a caixa de correio da conta que a levaria a outro lado não está na app; um computador sem telemóvel pode emparelhar com um código do Keel |
| Autenticidade das respostas depois do emparelhamento | A v1 assina pedidos, não respostas; as respostas dependem do TLS | Proposto para a v2: o Keel assina as respostas com a sua chave de identidade |
| Painéis com certificado autoassinado | Um painel com um certificado autoassinado não pode ser alcançado | Opção para a v2: levar um hash da chave TLS no QR code |
| Revisão nas lojas de apps | Apps com terminal e túneis podem ser questionadas | Terminal só no computador; no iOS, túneis só para a vista do Keel dentro da app |
| Perder o acesso | O utilizador perde o único dispositivo emparelhado e a password | O Keel continua acessível no browser; a recuperação faz-se aí |

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
