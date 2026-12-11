<p align="right">
<a href="../prd.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/prd.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/prd.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/prd.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/prd.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-prd-br.svg" width="100%" alt="XDC Vigil · Requisitos de produto — o que o Vigil precisa fazer. Problema, usuários, objetivos, recursos por plataforma e marcos."/>

# Vigil · Requisitos de produto

| | |
|---|---|
| **Produto** | Vigil (XDC Vigil), da X Delta Core |
| **Companheiro do** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), o painel de gerenciamento instalado em cada servidor Linux |
| **Status** | Em desenvolvimento · versão 0.2.0 (pré-1.0). Protótipos são publicados automaticamente nos GitHub Releases (instaladores sem assinatura para Windows, macOS e Android); as tags `v0.1.5` e `v0.2.0` existem. Windows e Android são as plataformas em uso; o macOS está escrito, mas ainda não foi executado num Mac; o iOS vem depois |
| **Fontes** | Especificação funcional e técnica do Vigil v2.2 (interna); [protocolo de pareamento v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês; é a referência para o pareamento e a API de dispositivos) |
| **Relacionados** | [Arquitetura](architecture.md) · [Conta Vigil](account.md) (design, não está no app) · [Design system](design-system.md) |

Quando este documento e o protocolo de pareamento discordam, vale o protocolo: ele é o contrato que os dois repositórios implementam. Os itens marcados **v1** são cobertos por esse contrato hoje; os itens marcados **precisa do protocolo v2** são requisitos de produto que o contrato ainda não suporta. As seções descrevem o produto como especificado; onde o app da versão 0.2.0 ainda não faz algo, o texto diz **previsto** ou informa o estado atual.

## 1. Problema

Para saber se um servidor está bem, o dono precisa abrir um navegador, chegar ao painel Keel (muitas vezes por um túnel SSH) e fazer login. Nada avisa na hora quando algo falha, e não existe um jeito seguro de agir sobre um servidor quando ele está longe do computador.

## 2. Usuários

| Quem | O que precisa do Vigil |
|---|---|
| Desenvolvedores com um ou poucos servidores | Ver num relance que a produção está bem; abrir o Keel rápido quando não está |
| Agências que gerenciam servidores de clientes | Muitos servidores numa só visão, agrupados por cliente; saber qual precisa de atenção primeiro |
| Equipes de TI | Alertas que chegam à pessoa certa, e ações que continuam auditadas no Keel |
| Clientes da X Delta Core com contrato de manutenção | Uma visão simples e confiável dos servidores que a X Delta Core opera para eles |

Todo usuário já roda o **XDC Keel** nos servidores que quer acompanhar. Computadores sem Keel serão cobertos depois pelo agente Vigil (seção 5.3).

## 3. Objetivos e não objetivos

### Objetivos
1. **Responder "está tudo bem?" num relance**, no computador e no celular.
2. **Avisar o usuário quando algo falha**, sem ele precisar olhar.
3. **Permitir agir rápido e com segurança**: abrir o Keel, abrir um túnel, reiniciar um serviço, sempre com confirmação no dispositivo e auditoria no Keel.
4. **Tornar impossível adicionar um servidor por engano ou por um atacante**: só com um código mostrado no Keel desse mesmo servidor (um QR code para um celular, ou texto colado para um computador), com senha, 2FA e uma aprovação humana.

### Não objetivos
- **Não é um painel web nem um serviço na nuvem.** Os dados dos servidores vão do servidor para os dispositivos do usuário. A X Delta Core não os guarda.
- **Não substitui o Keel.** O Keel continua sendo o painel completo; o Vigil o abre quando é preciso.
- **Nenhuma forma manual de adicionar um servidor.** Nenhum campo de endereço, nenhuma entrada de token, nenhuma senha compartilhada, nunca.
- **Nenhuma configuração do servidor a partir do Vigil.** Configurações, deploys, domínios e backups ficam no Keel.

## 4. Princípios

1. **Segurança primeiro.** A segurança é a arquitetura, não um recurso. Quando um requisito entra em conflito com a segurança, a segurança vence e o requisito muda.
2. **Nenhuma porta nova no servidor.** O Vigil nunca pede ao servidor para abrir uma porta para ele, e só conversa com ele por uma rede privada (Tailscale recomendado), nunca pela internet pública.
3. **Confiança só a partir do Keel, na frente de uma pessoa.** Um código mostrado dentro do Keel, senha, 2FA e um administrador que aprova o dispositivo. Nada fora do Keel, como a ligação entre celular e computador, dá acesso a um servidor por si só.
4. **As chaves ficam no dispositivo.** Cada dispositivo tem seu próprio par de chaves, protegido pelo cofre de chaves da plataforma. O Keel guarda só chaves públicas.
5. **Nada muda sem confirmação.** Cada ação é confirmada no dispositivo, executada pelo Keel e registrada no log de auditoria do Keel. Hoje a confirmação é um diálogo simples; confirmar cada ação com biometria está previsto.
6. **Calmo por padrão.** Cinza quando está tudo bem. Nada pisca sem motivo.

## 5. Recursos por plataforma

### 5.1 Computador: macOS e Windows

O Windows 10 e 11 estão compilados, funcionando e testados. O código do macOS está escrito e é compilado pelo CI em runners macOS, mas nunca foi executado num Mac de verdade. Não há versão para desktop Linux.

O computador responde à pergunta principal a partir do notch da câmera, em três níveis de detalhe. **Não há uma janela comum do app**: a faixa é o app, e tudo abre a partir dela.

| Nível | O que o usuário vê |
|---|---|
| **1 · Notch fechado** | Uma faixa preta prolonga o notch para os dois lados. À esquerda: um símbolo por coisa acompanhada (ponto = servidor, quadradinho = site publicado, ponto vazado = sem contato, ponto bem pequeno = manutenção). À direita: os túneis abertos com o tempo restante e o anel de disponibilidade da frota. Cinza quando está tudo bem, âmbar para um aviso, coral para crítico |
| **2 · Passar o mouse** | Desce uma legenda com cada símbolo, seu nome e seu estado numa linha ("admin.example.com · certificado expira em 6 d"). Rodapé: "Clique para abrir · botão direito para Configurações" |
| **3 · Clique: a gaveta da frota** | Um clique, o ícone da bandeja ou da barra de menus, ou `Ctrl+Alt+V` / `⌃⌥V` a abre. Cabeçalho com um resumo de uma linha, uma chave Completo / Leve, **Análise** e **Definições**; cada máquina como três anéis concêntricos (disco, memória, CPU) em volta da sua foto, a que precisa de atenção maior e no centro; um espaço tracejado para parear outra; no modo Completo, uma faixa de indicadores (meta: cards para o alerta principal, o túnel ativo e a atividade mais recente); uma barra de busca; a legenda dos anéis. A página do servidor, o pareamento, a ligação com o celular, as configurações e a análise abrem dentro da gaveta. Abaixo dos números da frota, uma linha de estado mostra quando os dados foram atualizados pela última vez, se um celular está ligado, e a versão ou uma atualização pendente |

Comportamento dos estados na faixa:

| Estado | Comportamento |
|---|---|
| Tudo bem | Só símbolos cinza |
| Aviso (disco, memória, certificado expirando) | O símbolo fica âmbar e a faixa mostra o motivo por 4 s |
| Crítico (serviço parado, site fora do ar) | Coral, pulsando, e uma mensagem que fica até ser vista; enviá-la ao celular está previsto (precisa de push, protocolo v2) |
| Sem contato | Símbolo vazado e o tempo desde o último contato |

**Fotos das máquinas.** Cada máquina tem uma foto do seu tipo para ser reconhecida num relance: Mac mini, Mac Studio, Mac Pro, iMac, MacBook, notebook, desktop, mini PC, Raspberry Pi, NAS, VPS, nuvem, contêiner, celular, ou um servidor genérico quando o tipo é desconhecido. O Keel detecta o tipo (`server.hardware.kind`) e um administrador pode corrigi-lo no Keel; o Vigil segue o que o Keel informa e não tem seletor próprio. As fotos vêm com o app; nenhuma foto das máquinas do próprio usuário é tirada ou enviada.

**Página do servidor** (dentro da gaveta, com "‹ Frota" para voltar): anéis e foto, nome, estado, modelo e sistema, tipo de conexão, tempo ligado e temperatura; ações principais **Abrir Keel** e **Túnel…** (o túnel de 15 minutos, admin); o **Terminal** (admin) está previsto.

Hoje a página do servidor tem quatro abas: Desempenho, Diagnóstico, Alertas e Acesso. A tabela abaixo é o design-alvo, não o que o app mostra ainda:

| Aba | Conteúdo |
|---|---|
| Desempenho | Gráficos de CPU, memória e rede (24 h) e uma tabela do sistema |
| Discos | Cada volume com espaço usado e livre, uma previsão de quando enche no ritmo atual, taxas de leitura e escrita, saúde SMART |
| Acessos | Resumo do dia e os acessos mais recentes: sessões do Keel, ações feitas pelo Vigil, SSH por chave, tentativas recusadas com o IP de origem e o bloqueio aplicado |
| Serviços | Serviços systemd e containers Docker com estado, memória, tempo ligado e *Reiniciar* |
| Ações | Grade de ações rápidas (seção 8) |

As confirmações aparecem na própria gaveta ("Reiniciar nginx em prod-web-01? Fica no log de auditoria do Keel."), e depois o resultado. As ações no nível dos serviços precisam do protocolo v2; veja a seção 8.

**Análise**, aberta a partir da gaveta (hoje: uma tabela com os valores atuais de cada servidor), com a meta de um período de 24 h, 7 d ou 30 d: indicadores (disponibilidade, média e pico de CPU, tráfego, acessos bloqueados, alertas abertos), uma tabela comparativa de todas as máquinas, tendências de CPU das máquinas mais ocupadas, uma previsão de disco ordenada pela que enche primeiro, acessos por dia e os IPs com mais tentativas, alertas abertos e túneis em uso, e um relatório em PDF do período. O histórico fica criptografado no dispositivo; nenhum servidor da X Delta Core o guarda.

**Outras superfícies do computador:**
- **Bandeja e barra de menus:** um ícone na área de notificação do Windows e na barra de menus do macOS, com Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições e Sair do Vigil. Previsto no macOS: um painel na barra de menus com a frota numa frase, um pequeno anel por servidor, uma lista "Precisa de você" e atalhos.
- **Windows e Macs sem notch:** a mesma fileira de símbolos numa cápsula preta centralizada no topo da tela, sempre visível, com a mesma legenda e a mesma gaveta. Atalho `Ctrl+Alt+V` (`⌃⌥V` no macOS).
- **Iniciar com o sistema:** opcional em Definições, desativado por padrão.
- **Configurações (hoje):** iniciar com o sistema, a ligação com o celular, as atualizações e a licença. Previsto: alertas e limites, aparência (cor de destaque, densidade, métricas dos anéis, o que o notch fechado mostra: todos os sinais, só alertas, ou nada), abrir ao passar o mouse, som e atalho global, sempre com "restaurar padrões".
- **Primeira execução (previsto):** explica o pareamento por QR code, pede as permissões necessárias (notificações; a câmera só onde uma câmera é usada) e deixa o usuário escolher Completo ou Leve.
- **Modo demonstração** com dados fictícios, para apresentações e capturas de tela públicas sem expor servidores reais.

### 5.2 Celular: Android primeiro, iOS depois

O app Android está compilado e em uso; um teste num celular Android físico ainda está pendente. O iOS vem depois (precisa da versão 15.5 ou mais recente, TestFlight ou a App Store; o CI o compila sem assinatura).

O celular tem três abas (Frota, Alertas, Definições) numa barra flutuante, destaque dourado, só tema escuro:

| Aba | Conteúdo |
|---|---|
| **Frota** (Frota) | Um campo de busca, a frota numa frase, o servidor que precisa de atenção em anéis grandes, os outros em cards pequenos, e contadores (sites publicados, alertas ativos, servidores em contato) |
| **Alertas** (Alertas) | Lista cronológica de alertas do Keel. *Reconhecer* e *Silenciar* estão previstos (precisam do protocolo v2) |
| **Configurações** (Definições) | Computadores (ligar um computador), Código e biometria (bloqueio do app), este dispositivo (impressão digital da chave), Rede privada (atalho do Tailscale), Atualizações, Serviços de IA (atalhos que abrem Claude, ChatGPT, Gemini e Grok no navegador do sistema; o Vigil não trata login nem dados deles) e Sobre |

**Detalhe do servidor:** anéis e foto; CPU, memória, disco e rede; processos em execução; **Abrir Keel** (só pelo túnel do próprio servidor); ações rápidas: *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (coloca um reinício na fila do Keel, após uma confirmação) e *Copiar resumo*; um gráfico de histórico de CPU, memória e disco onde o Keel o fornece; a lista de sites; alertas; o último deploy e o estado de reinício dos projetos (Keel 0.9.2 ou mais recente); *Remover deste dispositivo*. Previsto: gráficos de 1 h, 24 h e 7 d, serviços systemd e containers Docker, dias dos certificados HTTPS e último backup.

**Extras da plataforma:** bloqueio do app com PIN e, opcionalmente, biometria (implementado nos celulares; seção 10). Previsto: widgets na tela inicial (só leitura: estado e número de alertas); notificações push sem dados sensíveis no texto por padrão (**precisa do protocolo v2**).

O celular é o dispositivo que lê o QR code do Keel e que compartilha servidores com os computadores do usuário (seção 6.3). Um computador sem celular pode parear diretamente com um código colado do Keel (seção 6.3).

### 5.3 Agente Vigil: Macs e PCs sem Keel (previsto)

Um agente leve, assinado e notarizado (`.pkg` no macOS, `.msi` no Windows) para computadores de trabalho. Ele pareia do mesmo jeito (o agente mostra um QR code de uso único), envia só métricas (CPU, GPU, memória, temperatura, discos, dispositivos conectados, apps que mais consomem) e permite uma lista curta e fixa de ações seguras com prévia e confirmação (limpar caches que se reconstroem sozinhos, esvaziar a lixeira, ejetar um disco, reiniciar um app). Sem túneis, sem terminal, sem acesso a arquivos. Seu protocolo ainda não está definido.

## 6. Pareamento

### 6.1 Requisitos (v1)

| # | Requisito |
|---|---|
| P1 | Um servidor é adicionado **só com um código mostrado no Keel desse mesmo servidor**: lido como QR code por um celular, ou colado como texto num computador sem celular (seção 1.1 do contrato). Não há campo para endereço, IP, token ou senha, nem outro caminho |
| P2 | O Keel mostra o código só a um administrador logado que acabou de digitar de novo a senha e o código 2FA, e que escolheu o papel do dispositivo. O Keel se recusa a criar uma oferta enquanto o 2FA estiver desativado nessa conta |
| P3 | O código é de **uso único** e vale por **120 segundos** (um código para um computador: **5 minutos**). Ele leva o endereço do painel, o token e a **chave pública de identidade do Keel** |
| P4 | O dispositivo **fixa a chave do Keel a partir do código** antes de qualquer tráfego de rede e verifica a assinatura do Keel sobre a transcrição do pareamento. Uma divergência interrompe o pareamento, sem como continuar |
| P5 | O dispositivo cria seu próprio par de chaves **Ed25519**; a chave privada é protegida pelo cofre de chaves da plataforma e nunca sai do dispositivo |
| P6 | As duas telas mostram o mesmo **código de 6 dígitos**. O pareamento só termina depois que o administrador o compara e clica em **Aprovar** no Keel. Pedidos não aprovados expiram depois de **5 minutos** |
| P7 | O Keel guarda a chave pública do dispositivo, o nome, a plataforma e o papel, a conta que o pareou, o celular que o delegou (para um computador), o endereço do painel e quando e de qual IP ele foi visto pela última vez. Nunca uma chave privada |
| P8 | Todo pedido seguinte é **assinado**, limitado no tempo e de uso único (seção 10) |
| P9 | **Só rede privada.** O Vigil só chega ao Keel por uma rede privada compartilhada pelo servidor e pelos dispositivos do usuário: Tailscale (recomendado), NetBird, ZeroTier, a rede local ou outra VPN. O endereço no código do Keel é o endereço privado do servidor; o Keel se recusa a criar um código enquanto a rede não estiver pronta e recusa pedidos do Vigil vindos de fora das faixas privadas. O app mostra uma lista de verificação antes do pareamento e, quando um dispositivo está fora da rede, avisa e oferece abrir ou instalar o Tailscale |

### 6.2 O que o usuário faz

1. Uma vez: no Keel, **Configurações → Vigil → Rede privada da aplicação**, configurar o Tailscale (ou outra rede privada); instalar o Tailscale no celular e fazer login com a mesma conta.
2. No Keel: **Configurações → Vigil → Parear**, senha e 2FA, escolher o papel. Aparece um QR code.
3. No celular: em **Frota**, adicionar um servidor, confirmar a lista de verificação da rede privada, ler o código.
4. O celular mostra um código de 6 dígitos. No Keel, o administrador confere se é igual e aprova.
5. O servidor aparece na frota do celular.

Meta: do QR code ao primeiro gráfico em **menos de 60 segundos** (seção 12).

### 6.3 Computador: por ligação com o celular ou por código

**Por ligação direta com o celular (implementado).** Não há relay nem conta online: nada é guardado nos servidores da X Delta Core. No computador, **Ligar telemóvel** mostra uma vez um QR code com a sua chave pública, os seus endereços Tailscale e um segredo; o computador então escuta permanentemente enquanto o Vigil roda (porta TCP 47390, ou uma das nove seguintes). O celular o lê uma vez (**Definições › Computadores**) e o guarda no cofre de chaves do sistema. Sempre que o celular tem um pareamento de Administrador que falta ao computador e o computador está alcançável (mesma rede Tailscale), o celular pede ao Keel desse servidor que registre a chave do computador (`POST /api/vigil/v1/devices`, papel admin); o Keel decide e assina a concessão. O celular sela as concessões com o segredo e as envia ao computador, que confere cada assinatura do Keel (seção 6.1 do contrato) e adiciona os servidores, e então faz seu primeiro pedido assinado a cada um. Isso roda depois de cada pareamento, quando o app volta para o primeiro plano e a cada 2 minutos enquanto está aberto. Os pareamentos de operador não podem ser compartilhados. Remover um servidor no celular o remove também no computador, e revoga no Keel o acesso do próprio computador; o computador informa o que tem. No Windows, a página da ligação oferece **Permitir na firewall** (um pedido de administrador). O Keel aceita no máximo 5 computadores por celular.

**Por código ("Adicionar com código").** Para quem não tem celular. No Keel, o administrador escolhe um código para um computador (senha e 2FA, como sempre) e o copia; ele vale por **5 minutos**, é de uso único e é um segredo durante esse tempo. O computador cola o código, fixa a chave do Keel a partir dele, faz a solicitação como computador e mostra o código de 6 dígitos; o administrador o aprova no Keel. Um computador pareado assim é um dispositivo de primeiro nível: ele não pode delegar servidores a outros dispositivos.

Revogar um celular no Keel revoga também todos os computadores a que ele entregou servidores.

### 6.4 Perder um dispositivo

O usuário o revoga em **Configurações → Vigil** no Keel (ou a partir de outro dispositivo pareado, **precisa do protocolo v2**). A chave dele deixa de ser aceita na hora. Um dispositivo também pode se desparear de um servidor (`DELETE /api/vigil/v1/devices/self`), e depois disso apaga a vinculação a esse servidor. A chave do dispositivo é compartilhada por todos os servidores com que ele está pareado, então ela fica até os dados do app serem apagados.

### 6.5 Conta Vigil (opcional)

**Status: não está no app.** A conta Vigil online foi retirada do app e do núcleo Rust na 0.2.0; nada no app faz login nem sincroniza, e a ligação direta com o celular (seção 6.3) substituiu a caixa de correio da conta. O que resta é o módulo do lado do servidor (`Xdc.Modules.Vigil` no xdc-api) e o design em [account.md](account.md), mantidos como especificação e para um possível retorno. Os requisitos abaixo descrevem esse design.

A conta Vigil manteria a mesma lista de servidores em todos os dispositivos de um usuário e levaria a entrega do celular ao computador sem uma rede compartilhada. O design completo está em [account.md](account.md).

| # | Requisito |
|---|---|
| A1 | A conta é **opcional**; todos os recursos do Vigil funcionam sem ela |
| A2 | Login com o **Google** (navegador do sistema) ou com a **conta X Delta Core** (e-mail, senha e o código de verificação em duas etapas quando ativado). Nenhum outro provedor |
| A3 | **Conhecimento zero:** a lista de servidores é criptografada nos dispositivos com uma chave do cofre que o servidor da conta nunca vê |
| A4 | Um novo dispositivo fica **pendente** até que um dispositivo confiável o aprove, depois que o usuário compara o mesmo **código de 6 dígitos** nas duas telas |
| A5 | A conta **nunca dá acesso a um servidor**: cada dispositivo mantém seu próprio pareamento e sua própria chave do Keel, e as chaves do Keel nunca são sincronizadas |
| A6 | Com o app aberto, um celular que é **administrador** num servidor o delega aos computadores da conta e o envia pela caixa de correio da conta; os servidores em que ele é só operador aparecem no computador como "abrir no telemóvel para autorizar" |
| A7 | Revogar um dispositivo da conta troca a chave do cofre; perder todos os dispositivos perde o cofre, e o app avisa antes de começar um novo, vazio |

## 7. Túneis

| Requisito | Status |
|---|---|
| **Abrir Keel** obtém do Keel um link de uso único que faz login do usuário no painel (vale 60 s, uso único). Na 0.2.0 ele abre só pelo túnel do próprio servidor (precisa do Keel 0.9.2 ou mais recente): um dispositivo administrador abre primeiro o túnel de 15 minutos; um dispositivo operador não pode abri-lo. O link abre no navegador do sistema | v1 (`POST /api/vigil/v1/dashboard`, operador; túnel: admin) |
| **Túnel temporário de acesso ao Keel** para servidores só alcançáveis pelo próprio túnel do Keel: de 5 a 120 minutos, endereço e expiração devolvidos pelo Keel, pode ser fechado antes | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, admin) |
| Todo túnel aberto aparece na faixa do notch e na gaveta, com a contagem regressiva e um botão *Fechar* | v1 (lado do cliente) |
| No computador, portas locais só em `127.0.0.1`, nunca em outra interface | Requisito para qualquer encaminhamento local |
| Túneis para outros destinos permitidos (site de staging, banco de dados, cache), com a lista permitida mantida no Keel por servidor e um papel mínimo por destino | Precisa do protocolo v2 |
| No celular, o Keel abre numa visualização segura dentro do app, não no navegador do sistema | Precisa do protocolo v2 (o link da v1 é feito para um navegador) |

## 8. Ações rápidas

Todas as ações são **executadas pelo Keel**; o Vigil só pede. O Keel mostra e registra o resultado. Na coluna *Confirmação*, "Biometria" é a meta: hoje as ações que existem pedem um diálogo de confirmação simples, e a biometria por ação está prevista. O celular também tem *Reiniciar projeto*, que coloca na fila do Keel o reinício de um projeto (Keel 0.9.2) após uma confirmação.

| Ação | Computador | Celular | Papel | Confirmação | Status |
|---|:-:|:-:|---|---|---|
| Abrir Keel (painel completo) | Sim | Sim | Operador | Biometria | v1 |
| Abrir túnel de acesso ao Keel | Sim | Limitado | Admin | Biometria + 2FA | v1 |
| Reiniciar um serviço systemd | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Reiniciar ou parar um container Docker | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Logs recentes (200 linhas) | Sim | Sim | Operador | Nenhuma | Precisa do protocolo v2 |
| Backup agora | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Renovar um certificado HTTPS | Sim | Sim | Operador | Biometria | Precisa do protocolo v2 |
| Modo manutenção | Sim | Sim | Admin | Biometria + 2FA | Precisa do protocolo v2 |
| Terminal | Sim | Não | Admin | Biometria + 2FA | Precisa do protocolo v2 |
| Reiniciar o servidor | Sim | Sim | Admin | Biometria + 2FA + digitar o nome do servidor | Precisa do protocolo v2 |

## 9. Papéis

O papel é escolhido no Keel quando a oferta de pareamento é feita, e o dispositivo pode ser revogado lá a qualquer momento. O Keel não tem como mudar o papel de um dispositivo pareado: para mudá-lo, revogue o dispositivo e pareie de novo.

| Capacidade | Operador | Admin |
|---|:-:|:-:|
| Ver estado, métricas e alertas | Sim | Sim |
| Abrir o painel do Keel (link de uso único) | Sim | Sim |
| Abrir e fechar o túnel de acesso ao Keel | Não | Sim |
| Delegar um computador | Não | Sim |
| Desparear a si mesmo | Sim | Sim |

A especificação também descreve um papel **somente leitura** (só estado e alertas). O protocolo v1 tem só operador e admin; um papel somente leitura precisa do protocolo v2.

## 10. Requisitos não funcionais

### Segurança (primeiro)
- Pareamento exatamente como na seção 6. Qualquer verificação que falhe interrompe o fluxo; não existe "continuar mesmo assim".
- Todo pedido depois do pareamento leva `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` e uma `X-Vigil-Signature` Ed25519 sobre método, caminho, hora, nonce e hash do corpo. Nenhum bearer token.
- Só rede privada (P9): o Keel só responde ao Vigil a partir de faixas de endereços privados. HTTPS onde a rede o oferece (Tailscale Serve), senão HTTP simples na rede privada com um aviso visível; nenhum redirecionamento seguido; respostas com tamanho limitado.
- Senhas e códigos 2FA vão para o Keel e nunca são guardados pelo Vigil.
- Guardado no dispositivo, selado pelo cofre de chaves da plataforma: a chave do dispositivo e os servidores pareados (endereço, chave do Keel fixada, id do dispositivo, papel). Previsto: preferências e um cache de métricas recentes. Nunca guardado: senhas, códigos 2FA, conteúdo de arquivos, variáveis de ambiente, credenciais de banco de dados.
- Bloqueio do app (implementado só nos celulares, não no computador): um PIN cujo tamanho mínimo o Keel fornece e, opcionalmente, biometria; o app bloqueia quando vai para segundo plano, com um intervalo crescente depois de tentativas erradas. Previsto: confirmação biométrica de cada ação e um tempo de bloqueio configurável.
- Telas ocultas no alternador de apps e capturas de tela bloqueadas no Android (`FLAG_SECURE`); backups desativados.
- Previsto: um dispositivo com root ou jailbreak recebe um aviso e, por padrão, não pode executar ações de admin.
- Toda decisão de confiança fica no núcleo Rust compartilhado e é coberta por testes e por vetores de verificação cruzada com o Keel.

### Privacidade
- Nenhuma análise nem rastreamento dos dados dos servidores. Os dados dos servidores vão só para os dispositivos do usuário.
- Modo demonstração para qualquer captura de tela ou apresentação pública.

### Desempenho e calma
- Custo quase zero em repouso no computador: redesenhar só quando chegam dados novos.
- Métricas a cada 2 s enquanto uma gaveta ou página de servidor está aberta, a cada 60 s em segundo plano (meta; a API v1 é consultada por polling, e ainda não há sincronização em segundo plano).

### Acessibilidade
- Todo estado é indicado pela forma além da cor (ponto, quadrado, vazado, ponto pequeno; texto na legenda).
- "Reduzir movimento" troca a transformação da gaveta por um esmaecimento rápido e para as animações não essenciais.
- Acesso por teclado à gaveta e à barra de comandos no computador.

### Integridade do código
- Cada arquivo de código leva uma linha de assinatura `XDC-SIG` (`python scripts/sign.py`), verificada no CI. Os instaladores **ainda não** são assinados com certificado de código (sem certificado do Windows e sem conta Apple Developer), então o SmartScreen e o Gatekeeper avisam na primeira instalação; os builds do Android usam a chave de assinatura dos secrets do CI.
- As **atualizações** só são instaladas quando assinadas com a chave de release da X Delta Core fixada no app (fixada desde 2026-12-08, então as atualizações no app estão ativas), nunca para uma versão mais antiga, e só depois de cada arquivo ser conferido com o manifesto assinado. O usuário escolhe quando instalar, ou ativa a instalação automática onde a plataforma permite; uma atualização no computador que não inicia volta sozinha à versão anterior. O Android usa o instalador do sistema; no iOS, as atualizações virão da App Store ([arquitetura](architecture.md#updates)).

## 11. Alertas

As regras de alerta são **avaliadas pelo Keel**, então não dependem de o Vigil estar aberto. Padrões da especificação:

| Regra | Condição | Gravidade |
|---|---|---|
| Servidor sem contato | Sem contato por 90 s | Crítica |
| Serviço parado | Um serviço monitorado está inativo | Crítica |
| Site fora do ar | Um site publicado não responde 3 vezes seguidas | Crítica |
| Disco quase cheio | Acima de 90 % por 10 min | Alta |
| Memória esgotada | Acima de 95 % por 5 min | Alta |
| Certificado expirando | Menos de 7 dias | Alta |
| Backup falhou | O último backup falhou ou tem mais de 26 h | Média |
| CPU alta | Acima de 90 % por 15 min | Média |
| Keel desatualizado | Mais de 2 versões atrás | Baixa |

Na v1, o Vigil lê os alertas recentes com `GET /api/vigil/v1/alerts`. A entrega por push (criptografada de ponta a ponta, através de um relay) e reconhecer ou silenciar um alerta pelo Vigil **precisam do protocolo v2**. Um horário de "não perturbe" com exceção para alertas críticos é uma configuração do lado do cliente.

## 12. Métricas de sucesso

Metas da especificação. São objetivos para medir quando o app estiver rodando, não resultados.

| Métrica | Meta |
|---|---|
| Do QR code ao primeiro gráfico | Menos de 60 s |
| Alerta crítico no dispositivo depois que o Keel o detecta | Menos de 10 s (precisa de push, v2) |
| Abrir o Keel a partir do computador | Menos de 3 s |
| Portas abertas nos servidores por causa do Vigil | Zero |
| Ações executadas sem confirmação e sem registro de auditoria | Zero |

## 13. Marcos

Adaptados do plano de entregas da especificação à stack escolhida (Flutter e um núcleo Rust compartilhado). Cada marco termina com uma verificação que pode ser demonstrada. Estado na 0.2.0: o marco 0 está concluído; os marcos 1 e 3 estão em grande parte construídos (o Windows roda; o app Android está compilado e espera um teste num celular físico); o marco 2 está escrito, mas nunca foi executado num Mac; os marcos 4 a 7 não foram iniciados.

| Marco | Entrega | Concluído quando |
|---|---|---|
| **0 · Núcleo e protocolo** | `vigil-core` (QR, pareamento, chaves, pedidos assinados, cliente do Keel), vetores de verificação cruzada, módulo Vigil do Keel | Um dispositivo pareia com um servidor Keel de teste e lê o resumo dele, e o log de auditoria do Keel mostra isso |
| **1 · Android** | App no celular: pareamento por QR code, Frota, Alertas, Configurações, cofre de chaves, bloqueio do app com PIN e biometria, ligação com os computadores do usuário | Parear um servidor a partir do celular e abrir o Keel por ele |
| **2 · macOS** | Faixa do notch, legenda, gaveta com anéis, página do servidor, item e painel na barra de menus, ligação com o celular | Abrir o Keel de um servidor remoto em 2 cliques, sem nenhuma porta aberta nele |
| **3 · Windows** | Cápsula, legenda, gaveta, menu da bandeja, Windows Hello | Paridade com o macOS |
| **4 · Revisão de segurança** | Revisão de segurança externa e teste de intrusão do protocolo e dos apps | Nenhuma descoberta crítica ou alta em aberto |
| **5 · Protocolo v2** | Relay para servidores sem endereço público, push criptografado, ações rápidas além da v1, papel somente leitura, respostas assinadas | Acordado e implementado no Vigil e no Keel juntos |
| **6 · iOS** | App iOS e widgets | Paridade com o Android |
| **7 · Agente Vigil** | Agente para Macs e PCs sem Keel | Parear um computador de trabalho e ver suas métricas |

## 14. Riscos e decisões em aberto

| Tema | Risco ou pergunta | Resposta atual |
|---|---|---|
| Notch no macOS | A Apple não tem API oficial para o notch | A própria janela sem bordas do app acima da barra de menus, posicionada com as áreas superiores auxiliares da tela, deixando passar os cliques fora da faixa; uma cápsula em telas sem notch |
| Ed25519 e cofres de chaves em hardware | O Secure Enclave só assina com P-256; Ed25519 no Android Keystore depende do aparelho | A semente Ed25519 é selada pelo cofre de chaves da plataforma e usada só dentro do núcleo Rust para assinar (veja a [arquitetura](architecture.md#keys-and-keystores)) |
| Ligação com o computador sem rede em comum | A ligação entre celular e computador precisa que os dois dispositivos se alcancem, na prática na mesma rede Tailscale | O contrato 6.1 cobre a delegação; a caixa de correio da conta que a levaria a outros lugares não está no app; um computador sem celular pode parear com um código do Keel |
| Autenticidade das respostas depois do pareamento | A v1 assina os pedidos, não as respostas; as respostas dependem do TLS | Proposto para a v2: o Keel assina as respostas com sua chave de identidade |
| Painéis autoassinados | Um painel com certificado autoassinado não pode ser alcançado | Opção para a v2: levar um hash da chave TLS no QR code |
| Revisão nas lojas de apps | Apps com terminal e túneis podem ser questionados | Terminal só no computador; no iOS, túneis só para a visualização do Keel dentro do app |
| Perder o acesso | O usuário perde o único dispositivo pareado e a senha | O Keel continua acessível no navegador; a recuperação acontece lá |

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
