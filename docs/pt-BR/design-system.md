<p align="right">
<a href="../design-system.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/design-system.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/design-system.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/design-system.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/design-system.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-design-br.svg" width="100%" alt="XDC Vigil · Design system — tokens e componentes. Cor, tipografia, espaçamento, movimento, o notch, os anéis e as fotos das máquinas."/>

# Vigil · Design system

O Vigil compartilha a identidade do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) e do xdeltacore.com: grafite quase preto, texto marfim e dourado como único destaque. Ele acrescenta o que um app de vigilância precisa: um conjunto calmo de estados, o notch, o anel do servidor e uma foto para cada máquina. Este documento é a referência para o tema Flutter (`app/lib/theme.dart`) e as camadas nativas (`native/`). Os [requisitos de produto](prd.md) dizem o que cada tela faz.

**A calma é a regra.** Cinza quando está tudo bem. A cor só aparece quando algo precisa do usuário, e nada se mexe nem pisca sem motivo.

Onde o app ainda não segue uma parte deste documento, a seção [No app hoje](#in-the-app-today) diz isso.

## Marca

<img src="../assets/v1/ds-brand-br.svg" width="100%" alt="A marca do XDC Vigil, um olho cuja pupila é uma pilha de servidores de duas unidades: dourado sobre quase preto, dourado escuro sobre marfim, a sua área de proteção, e a marca em 64, 32, 24 e 16 px."/>

**A marca** é um olho cuja pupila é uma pilha de servidores de duas unidades, cada unidade com a sua luz de estado: vigiar os servidores. Ela é desenhada no gradiente dourado da X Delta Core (`#F3DFA9` → `#CFA95F` → `#9A7532`). A fonte é `docs/assets/brand/vigil-mark.svg`: caminhos feitos só de linhas retas e arcos de círculo, para que ela possa ser renderizada sem uma biblioteca SVG.

| Arquivo | Uso |
|---|---|
| `vigil-mark.svg` | A marca sobre fundo transparente (mestre) |
| `vigil-mark-dark.svg` | Sobre `#07090A`, gradiente dourado |
| `vigil-mark-light.svg` | Sobre marfim `#F4F1EA`, dourado escuro sólido `#8A6420` (4.74:1) |
| `vigil-logo.svg`, `vigil-logo-dark.svg`, `vigil-logo-light.svg` | A marca e o logotipo "Vigil" em Fraunces itálico 500 |

- **Área de proteção:** a margem do próprio arquivo mestre, 152 de 1024 unidades (cerca de 15 %) de cada lado do olho. Mantenha-a livre de texto e de outras formas; num bloco de ícone de app, a marca fica dentro dessa margem.
- **Tamanho mínimo:** 16 px (o menor ícone do Windows). Em 24 px ou menos, o script de ícones desenha o olho 18 % maior para que a pupila continue visível.
- **Cor:** o gradiente dourado sobre fundos escuros (a sua parada mais escura dá 4.72:1 sobre `bg`); `#8A6420` sólido sobre fundos claros. Não a recolora numa cor de estado e não a desenhe sobre uma foto.
- **Onde é gerada:** `python tools/app_icons.py` gera todas as variantes a partir de `vigil-mark.svg`: os SVGs escuro e claro, os PNGs do cabeçalho dentro do app, o `.ico` do Windows (16 a 256 px, usado também pela bandeja e pelo instalador), os ícones de app do macOS e do iOS, o ícone de volume do DMG, a imagem de abertura do iOS e o ícone de launcher e a splash do Android. Edite o SVG mestre e depois rode o script. Os cartões da documentação desenham os mesmos caminhos (`docs/assets/tools/build_docs_assets.py`).
- **XDC Vigil e X Delta Core:** a marca do Vigil identifica o app; a marca da X Delta Core fica nas páginas da própria X Delta Core.

## Cor

<img src="../assets/v1/ds-palette-br.svg" width="100%" alt="Tokens de cor do Vigil: superfícies, texto e destaque dourado, e os cinco estados."/>

### Escuro (padrão)

A segunda coluna é a constante em `VigilColors` (`app/lib/theme.dart`); um traço quer dizer que o app ainda não usa o token.

| Token | `VigilColors` | Valor | Uso |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Fundo da janela e do app |
| `surface` | `surface` | `#0D1113` | Cards, sheets, botões secundários, painéis de informação |
| `surface-2` | `surface2` | `#12171A` | Cards elevados, campos, a tela atrás do notch nas ilustrações |
| `line` | `line` | `#1E2529` | Bordas, divisórias, grade dos gráficos, trilhos dos anéis no app |
| `line-strong` | `line2` | `#2B3338` | Bordas dos botões secundários, caixas do código de pareamento |
| `notch` | `notch` | `#000000` | A faixa do notch, a cápsula e a gaveta. Sempre preto puro, em todos os temas, para se fundirem com o notch do hardware |
| `text` | `text` | `#ECEFEC` | Texto principal |
| `ivory` | `ivory` | `#C9CED0` | O anel da memória |
| `text-soft` | (literal em `InfoPanel`) | `#C6CCC8` | Texto corrido em cards e painéis de informação |
| `text-2` | `muted` | `#8C9699` | Texto secundário, símbolos em repouso |
| `gold` | `gold` | `#DFBD72` | Destaque: botão principal, rótulos de etapas, anel da CPU, links, progresso, anel de foco |
| `gold-light` | - | `#F0D69F` | Texto dourado sobre superfícies escuras, realces (imagens da documentação) |
| `gold-deep` | - | `#A58D62` | Pontas de gradientes, rótulos dourados discretos (imagens da documentação) |
| `on-gold` | `goldInk` | `#14110A` | Texto sobre preenchimento dourado |

### Estados

| Token | `VigilColors` | Escuro | Claro (previsto) | Significado |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` sálvia | `#087A52` | Operacional; o anel do disco |
| `warn` | `warn` | `#E7B75F` âmbar | `#8F5F00` | Aviso: disco, memória, certificado expirando. Substitui qualquer cor de anel a partir de 85 % |
| `crit` | `critical` | `#F4AFA3` coral | `#B3412F` | Crítico: serviço parado, site fora do ar, servidor inalcançável |
| `maint` | `maintenance` | `#8FA8C8` azul ardósia | `#3F6390` | Manutenção, alertas silenciados |
| `idle` | `muted` | `#8C9699` | `#5D6678` | Tudo bem no notch: os símbolos são cinza, não verdes. Também "sem contato" (vazado) |

A faixa e a gaveta do desktop (`app/lib/desktop/notch_style.dart`) usam os mesmos valores de estado e acrescentam algumas superfícies escuras próprias:

| Token | `NotchColors` | Valor | Uso |
|---|---|---|---|
| `notch-border` | `border` | `#1A2024` | Borda da legenda, da gaveta e da gaveta da cápsula |
| `notch-card` | `card` | `#0B0E10` | Cards dentro da gaveta e da página do servidor |
| `notch-divider` | `divider` | `#14191C` | Divisórias dentro da gaveta |
| `notch-row` | `rowLine` | `#12171A` | Linhas entre as linhas da tabela (Análise) |
| `notch-dim` | `dim` | `#5E686C` | Dicas e teclas: o rodapé da legenda, "Ctrl Alt V" |
| `notch-ring-track` | `uptimeTrack` | `#1F262A` | Trilho do anel da frota na faixa |

`notch-dim` sobre preto tem 3.67:1: é usado só para dicas de 11 px ou mais que repetem algo dito em outro lugar, nunca para informação de que o usuário precisa.

No notch, **tudo bem é cinza**. O verde é usado para "operacional" em páginas e chips, nunca como sinal constante na faixa.

### Claro (previsto)

Hoje o app traz só o tema escuro (`vigilTheme()` é construído com `Brightness.dark`). Estes são os valores para o tema claro quando ele for adicionado: no celular como opção, e no computador seguindo o sistema. A faixa do notch, a cápsula e a gaveta continuam pretas em todos os temas.

| Token | Valor | Origem |
|---|---|---|
| `bg` | `#F2F4F7` | Tema claro do Keel |
| `surface` | `#FFFFFF` | |
| `surface-2` | `#F7F8FA` | |
| `line` | `#DDE2E7` | |
| `text` | `#12171A` | |
| `text-2` | `#5D6678` | Texto secundário claro do Keel |
| `gold` | `#8A6A2C` | Destaque X Delta Core do Keel no modo claro |
| `on-gold` | `#FFFFFF` | |

### Contraste

Verificado com a fórmula da WCAG 2.1 contra cada fundo sobre o qual a cor é desenhada. Todas as cores de texto, ícone e estado acima alcançam pelo menos **4.5:1** (WCAG AA para texto normal; 3:1 é o mínimo para texto grande e ícones).

| Par (escuro) | Razão |
|---|---|
| `text` sobre `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` sobre `surface` | 11.63 |
| `text-2` sobre `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` sobre `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` sobre `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` sobre `gold` | 10.46 |
| `ok` / `warn` / `crit` / `maint` sobre `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` sobre `notch` | 11.43 / 11.34 / 11.51 |
| Texto do chip de status sobre o seu próprio preenchimento de 10 % (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Par (claro, previsto) | Razão |
|---|---|
| `text` sobre `bg` / `surface` | 16.38 / 18.05 |
| `text-2` sobre `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` sobre `bg` / `surface` (o mais baixo do tema claro) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) sobre `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` sobre `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` e `line-strong` são decorativas (1.2:1 a 1.6:1): nenhuma informação pode depender só delas. O valor de um anel é dado pelo seu arco colorido e pelo número embaixo dele, não pelo trilho; um botão é identificado pelo seu rótulo, não pela sua borda.

O texto dos botões desativados usa `text-2` (`disabledForegroundColor` no tema `OutlinedButton` do app), 6.59:1 sobre `bg`. O padrão do Flutter, 38 % de `text`, tem só cerca de 3.2:1 e não é usado.

## Tipografia

<img src="../assets/v1/ds-type-br.svg" width="100%" alt="Tipografia do Vigil: Manrope para a interface, Fraunces itálico para palavras de destaque, JetBrains Mono para valores técnicos, e a escala de tamanhos."/>

| Família | Uso | Pesos |
|---|---|---|
| **Manrope** | Tudo na interface | 800 títulos, 700 rótulos e botões, 600 secundário, 400 corpo |
| **Fraunces itálico** | Uma palavra de destaque num título, em dourado ("Cada máquina, *um anel*"). Nunca para texto corrido | 500 |
| **JetBrains Mono** | Valores técnicos: porcentagens, IPs, versões, portas, o código de pareamento, contagens regressivas | 600, 400 |

| Nível | Tamanho / altura de linha | Uso |
|---|---|---|
| Display | 34 / 40 | Títulos de janela, a frase da frota no celular |
| Título | 28 / 34 | Títulos de página |
| Cabeçalho | 20 / 26 | Nome da máquina na sua página, títulos de cards |
| Corpo | 15 / 22 | Texto |
| Legenda | 13 / 18 | Legendas, células de tabela, linhas da legenda do notch |
| Kicker | 11.5 / 14, maiúsculas, espaçamento 2.6 px, 700 | Rótulos de seção e de etapa acima dos títulos (`Eyebrow` no app) |

Nada menor que **11 px**. Os números em tabelas e anéis usam algarismos tabulares.

As três famílias são usadas hoje nas imagens da documentação. O app ainda não as inclui: ele usa a fonte padrão da plataforma e a família genérica `monospace`, com os pesos e tamanhos acima.

## Espaçamento, raio, tamanho

| Token | Valores |
|---|---|
| Espaço (base de 4 px) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Raio | `6` chips dentro de linhas · `10` botões do cabeçalho da gaveta · `12` controles, blocos · `14` painéis de informação, linhas de lista, cards na gaveta, caixas do código de pareamento · `16` botões no celular · `18` os cantos inferiores da barra do notch · `20` cards grandes no celular (o `Card` do app) · `22` a legenda ao passar o mouse · `24` a gaveta no modo cápsula · `36` os cantos inferiores da gaveta sob um notch · `pill` a cápsula, chaves, pills de status |
| Altura de controle | `28` compacto · `36` padrão · `44` toque (alvo de toque mínimo no celular e em telas sensíveis ao toque) · `54` botões de largura total no celular |
| Faixa do desktop | Sob um notch: tão alta quanto o notch do hardware e com pelo menos 440 px de largura, com a largura da câmera vazia no meio (alternativa: 34 px de altura, vão de 190 px). Cápsula (Windows, Macs sem notch): 30 px de altura, 10 px abaixo da borda superior. Um símbolo de 7 px por servidor, a cerca de 6 px uns dos outros; quadrados de site de 6 px; um anel da frota de 14 px |
| Painéis do desktop | Legenda com 420 px de largura; gaveta com 960 px de largura; página do servidor com até 786 px de altura; sheets com 660 px de altura |
| Ícones | 16 px com traço de 1.6 px, pontas e junções arredondadas |

## Movimento

| Token | Valor | Uso |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Padrão para toda transição |
| `notch-resize` | 260 ms, ease out (cúbica) | O painel mudando de tamanho entre a gaveta, a página do servidor e as sheets (no app, a própria gaveta aparece sem transição a partir da faixa) |
| `notch-switch` | 180 ms de fusão cruzada | Mudar o que o painel mostra |
| `hover-delay` | 250 ms | Antes de a legenda abrir embaixo da faixa |
| `leave-collapse` | 450 ms | Depois que o ponteiro sai, a gaveta ou a página do servidor se recolhe de volta na faixa (não enquanto o campo de busca tem o foco; as sheets continuam abertas) |
| `fast` | 150 ms | Passar o mouse, pressionar, trocar de aba |
| `ring-draw` | 1.2 a 1.6 s, `ease` | Os anéis se desenhando na primeira exibição; as atualizações seguintes animam até o novo valor em 700 ms |
| `warn-hold` | 4 s | Por quanto tempo a faixa mostra o motivo de um aviso novo ou de uma perda de contato; um motivo crítico fica até a gaveta abrir |
| `crit-pulse` | 1.2 s em cada sentido na faixa (1.1 s no `StatusDot` do celular) | Um símbolo crítico esmaece até 55 % e o seu halo cresce 1.5 px, até ser visto |

Com **reduzir movimento** ativado, o símbolo crítico para de pulsar e fica totalmente coral (a faixa e o celular leem a configuração do sistema). Previsto para a mesma configuração: a gaveta abrindo com um esmaecimento de 150 ms e os anéis aparecendo já no seu valor.

## Componentes

<img src="../assets/v1/ds-components-br.svg" width="100%" alt="Componentes do Vigil: símbolos do notch, o anel do servidor, a faixa do notch, botões e chips de status."/>

### Símbolos do notch

| Símbolo | Significa | Na faixa do desktop hoje |
|---|---|---|
| Ponto, 7 px, `idle` | Um servidor, tudo bem | Sim |
| Triângulo, 7 px, `warn`, com um halo de 22 % | Um servidor com um aviso | Sim |
| Losango, 7 px, `crit`, com um halo, pulsando | Um servidor crítico | Sim |
| Ponto vazado, 7 px, traço de 1.5 px, `idle` | Um servidor sem contato | Sim |
| Quadrado arredondado, 6 px, raio 1.5, `idle` | Um site publicado (no máximo 12) | Sim, sempre cinza: a saúde por site está prevista |
| Anel pequeno, 14 px, traço de 2.6 px | Parte dos servidores em contato agora: `ok` em 100 %, `warn` a partir de 50 %, `crit` abaixo | Sim |
| Ponto pequeno, 3.6 px | Em manutenção, alertas silenciados | Previsto |
| Cadeado dourado + contagem regressiva (mono) | Um túnel aberto e o tempo restante | Previsto |

A **forma** do símbolo diz o que ele é e a sua **cor** diz como ele está, então um estado nunca é indicado só pela cor: cada estado tem a sua própria forma (`NotchGlyph` em `app/lib/desktop/notch_style.dart`; o `StatusDot` do celular em `app/lib/widgets/rings.dart` usa as mesmas formas). Os leitores de tela recebem o estado em palavras ("Tudo bem", "Aviso", "Crítico", "Sem contacto"). A legenda ao passar o mouse repete cada servidor com o seu nome e o motivo em palavras. A faixa não mostra fotos; as fotos ficam na gaveta.

### Faixa do desktop, legenda e gaveta

No computador, o Vigil não tem uma janela comum: ele é esta faixa, sempre visível no topo da tela, ao centro, e tudo abre a partir dela.

- **Faixa sob um notch (macOS):** preto `notch`, em volta do notch do hardware, tão alta quanto o notch, com pelo menos 440 px de largura e cantos inferiores arredondados de 18 px. Símbolos de servidor e quadrados de site à esquerda da câmera, o anel da frota à direita.
- **Cápsula (Windows, Macs sem notch):** uma pill preta de 30 px de altura, 10 px abaixo da borda superior, centralizada, com uma borda `line` de 1 px e espaçamento interno de 16 px; símbolos de servidor, uma divisória fina, quadrados de site e o anel da frota. Sem servidores: a marca do Vigil e "Vigil · sem servidores".
- **Mensagem de motivo:** quando um servidor passa para aviso, crítico ou sem contato, o nome e o motivo aparecem na faixa ("api-eu-01 · disco 86 %") em 11.5 px 700, em `warn`, `crit` (800) ou `text-soft`. Ela some depois de 4 s; uma crítica fica, com um contorno coral na faixa, até a gaveta abrir.
- **Legenda:** depois de 250 ms com o mouse em cima, um painel preto de 420 px de largura, 10 px abaixo da faixa, raio 22, borda `notch-border`, sem sombra. Uma linha por servidor: símbolo, nome (13 px 700), motivo (em `warn` ou `crit` quando precisa de atenção). Rodapé em `notch-dim`: "Clique para abrir · clique direito para Definições". Clicar nela abre a gaveta.
- **Abertura:** um clique na faixa, o ícone da bandeja ou da barra de menus, ou **Ctrl+Alt+V** (**⌃⌥V** no macOS) abre a gaveta; o atalho também põe o cursor no campo de busca. Um clique com o botão direito abre Definições. **Esc**, um clique na faixa ou o ponteiro saindo por 450 ms a recolhem.
- **Gaveta:** 960 px de largura, preta, borda `notch-border`, sem sombra; cantos inferiores de 36 sob um notch, 24 em volta toda no modo cápsula (os símbolos da cápsula, a tecla "Ctrl Alt V" e o anel ficam na linha de cima dela). Conteúdo, de cima para baixo:
  - cabeçalho: "Frota", "N máquinas · N sites" e o número de avisos em `warn`; uma chave segmentada **Completo / Leve** (Completo por padrão, não memorizada); botões **Análise** e **Definições** (34 px, raio 10, ícone `gold`);
  - até cinco servidores como anéis em volta das suas fotos, o mais urgente maior (anel de 196 px) no meio e os outros com 120 px; no modo Completo cada bloco acrescenta os três valores, uma linha com tempo ligado, sites e tipo de máquina, e uma pill de motivo; um bloco tracejado **Emparelhar** (círculo de 84 px) abre "Adicionar servidor";
  - no modo Completo, quatro números ao vivo: sites publicados, alertas ativos, servidores em contato, CPU média;
  - um campo de busca (44 px, raio 15) pelo nome ou endereço de um servidor, com a tecla "Ctrl Alt V"; Enter abre o primeiro resultado;
  - rodapé: a legenda dos anéis (Disco, Memória, CPU, de fora para dentro) e "Pedidos assinados · rede privada".
- **Página do servidor (na gaveta):** "‹ Frota", um anel de 132 px, o nome (28 px), uma pill de status, hardware e sistema, versão do Keel, host, tempo ligado e papel; **Abrir Keel**, **Túnel 15 min** (só Administrador) e **Remover** (com uma barra de confirmação); abas **Desempenho**, **Alertas** e **Acesso**.
- **Sheets (na gaveta, 660 px de altura, "‹ Frota" para voltar):** **Adicionar servidor** (a verificação da rede privada e dois cards, "Receber de um telemóvel" e "Adicionar com código"), **Conta Vigil**, **Definições** e **Análise da frota**.
- **Definições:** "Iniciar com o Windows" / "Abrir o Vigil ao iniciar sessão" (desativado por padrão), Conta Vigil, a versão e **Atualizações**, e **Sair do Vigil** em `crit`.
- **Análise da frota:** uma tabela com os valores atuais de cada servidor (estado, CPU, memória, disco, sites) e a frase da frota. Períodos, gráficos, histórico e um relatório em PDF estão previstos.
- **Bandeja e barra de menus:** o Windows mostra o ícone do app na área de notificação (um clique abre a gaveta; o tooltip é a frase da frota; um balão genérico num novo alerta crítico). O macOS mostra a marca do Vigil na barra de menus. Os dois menus: **Abrir a frota**, **Adicionar servidor (código)**, **Conta Vigil**, **Definições**, **Sair do Vigil**.

### Anel do servidor

<img src="../assets/v1/screen-ring-br.svg" width="100%" alt="A gaveta da frota com os anéis dos servidores (ilustração de conceito com dados de demonstração)."/>

- Três anéis concêntricos, de fora para dentro: **disco** (`ok` sálvia), **memória** (`ivory`), **CPU** (`gold`). Cada um começa às 12 horas e corre no sentido horário.
- Qualquer anel com **85 % ou mais fica `warn` âmbar**. Uma máquina crítica ou sem contato mostra um tratamento `crit` ou vazado na sua foto e no seu rótulo; os anéis continuam mostrando os últimos valores conhecidos.
- Trilho: `line` no app (as ilustrações da documentação o desenham em `line-strong` com 55 % de opacidade). Pontas arredondadas no arco do valor.
- Tamanhos no app (`ServerRings`): uma caixa quadrada, 132 px por padrão; traço de 4.5 % da caixa; cada anel 1.7 traços para dentro do anterior; a foto da máquina, recortada em círculo, com 56 % da largura da caixa. As ilustrações usam raio 46 com traço de 4.6 px para os anéis pequenos e raio 70 com 6 px para a máquina que precisa de atenção.
- A **foto da máquina** fica no centro, recortada sobre um fundo transparente com uma sombra de contato suave. Embaixo do anel: nome (700), sistema (`text-2`), os três valores em mono, e o motivo de um aviso em `warn`.

### Fotos das máquinas

Cada máquina aparece com uma **foto do seu tipo**, o `server.hardware.kind` que o Keel informa: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, e `unknown` para qualquer outro. O Keel detecta o tipo e um administrador pode corrigi-lo no Keel; o Vigil não tem seletor próprio. As fotos são recortes em PNG transparente em `app/assets/servers/<kind>.png`, de 1024 px, gerados por `tools/server_photos.py` a partir de fotos do Unsplash (Unsplash License, créditos em `app/assets/servers/CREDITS.md`): o fundo é removido com rembg, os buracos são preenchidos e a imagem é cortada. `vps`, `cloud` e `unknown` são recortes arredondados e com bordas suavizadas de uma foto de data center, já que a máquina real não pode ser vista, e `container` usa a imagem de `vps`.

- A foto é a mesma para todos os estados; o estado é dado pelo anel e pelo rótulo em volta dela.
- Ela fica dentro dos anéis e na página do servidor, sobre qualquer fundo, e é decodificada no tamanho em que é mostrada. A faixa do desktop mostra símbolos, não fotos.
- Ao lado dela, uma linha identifica a máquina: o tipo e o provedor, ou o fabricante e o modelo ("VPS · Hetzner", "Mac mini · Macmini9,1").
- Se uma foto não puder ser carregada, uma forma vazia do mesmo tamanho ocupa o lugar dela.

<img src="../assets/v1/ds-devices-br.svg" width="100%" alt="Biblioteca de imagens de máquinas: notebook, Mac mini, desktop, servidor rack, VPS e placa."/>

As imagens da documentação não incluem as fotos: elas usam seis desenhos de linha de uma só cor no lugar delas (notebook, Mac mini, desktop, servidor rack, VPS, placa), traço de 1.4 px, pontas e junções arredondadas, em `gold`, ou `warn` quando a máquina tem um aviso.

### Cards e blocos

- **Card:** `surface`, `line` de 1 px, raio 20 (o `CardTheme` do app), sem elevação. Espaçamento interno de 18 a 24.
- **Painel de informação:** `surface`, `line` de 1 px, raio 14, espaçamento interno 14; um ícone de 18 px numa cor de estado e texto `text-soft` de 12.5 px (`InfoPanel`).
- **Bloco de indicador:** `surface`, raio 12; rótulo em legenda 700 `text-2`, qualificador ("30 d", "hoje") em `gold-deep`, valor em cabeçalho 800. Um valor numa cor de estado só quando precisa de atenção.
- **Etiqueta de conceito e demonstração:** uma pill dourada "CONCEITO · DADOS DE DEMONSTRAÇÃO" em toda ilustração e no modo demonstração.

### Botões

| Tipo | Aparência | Uso |
|---|---|---|
| Principal | Preenchimento `gold`, texto `on-gold` 15 px 800, raio 16, 54 px de altura e largura total no celular (`FilledButton`) | Um por visualização: **Abrir Keel**, **Continuar**, **Parear** |
| Secundário | Preenchimento `surface`, borda `line-strong`, `text` 15 px 700, mesma forma (`OutlinedButton`) | Túnel…, Terminal, Cancelar |
| Discreto | Só texto, `gold` (ou `text-2` para "‹ Frota") | "‹ Frota", links |
| Destrutivo | Aparência secundária com texto `crit`; nunca o foco padrão. Nos diálogos, um botão de texto em `crit` (10.40:1 sobre `surface`) | Reiniciar servidor, Revogar, Remover (desparear) |

No computador, os botões compactos são pills de 36 px de altura, como nas ilustrações.

Numa confirmação destrutiva o foco começa em **Cancelar**, para que um Enter acidental não confirme.

### Chips de status

Pill, 20 px de altura, texto 10.5 px 700 com espaçamento de 0.8 px, cor do estado com preenchimento de 10 % e borda de 35 %: **Operacional**, **Aviso**, **Crítico**, **Manutenção**.

### Abas e chaves

Abas em pill: a ativa com texto `gold` sobre preenchimento dourado de 14 % e borda dourada de 40 %; as inativas em `text-2`. As chaves Completo / Leve e de período (24 h · 7 d · 30 d) usam a mesma aparência segmentada.

### Código de pareamento

O código de 6 dígitos é mostrado em dois grupos de três. No app (`pair_screen.dart`) cada dígito tem sua própria caixa: 46 por 62 px, preenchimento `surface`, borda `line-strong`, raio 14, o dígito em mono 28 px 500 em `text`, com um espaço de 14 px entre os grupos e a instrução acima: compare o código com o que aparece no Keel e depois aprove lá. As ilustrações mostram a aparência prevista: `042 917` em JetBrains Mono 600, `gold`, num só card com borda dourada.

### Conta Vigil, aprovação de dispositivos e código do computador

Três telas adicionadas com a conta opcional e o código do computador (`account_screen.dart`, `desktop_code_screen.dart`). Elas usam os mesmos tokens e componentes do resto do app; o que é próprio delas:

- **Código da conta (`SasCode`).** O código de 6 dígitos que o novo dispositivo e o dispositivo que aprova mostram, numa linha em dois grupos (`123 456`), mono 44 px 800, `gold`, espaçamento entre letras 6 (10.54:1 sobre `surface`). Embaixo dele, uma instrução: confira se o outro dispositivo mostra exatamente o mesmo código antes de aprovar lá. O dispositivo que aprova oferece **Os códigos são iguais · Aprovar** (principal) e **Recusar** (secundário). O código de pareamento do Keel mantém os dígitos em caixas descritos acima, porque o usuário o compara com a tela do Keel, não com outro dispositivo Vigil.
- **Botões de login.** O botão do Google segue o próprio botão escuro do Google: preenchimento `#131314`, borda `#8E918F`, texto `#E3E3E3` 16 px 600 (14.47:1), a marca do Google em quatro cores, a altura de 54 px do app e raio 16. O botão da X Delta Core é um botão secundário. Não há outro provedor.
- **Ícone da conta** na barra superior da lista de servidores, com um selo `gold` quando um novo dispositivo está esperando aprovação.
- **Estado da sincronização:** um card com um ícone de nuvem em `ok` (sincronizado, com o horário) ou `warn` (ainda não sincronizado).
- **Em outros dispositivos:** embaixo dos servidores pareados, um eyebrow "Noutros dispositivos" (em outros dispositivos) e uma linha por servidor que só outros dispositivos da conta têm: um ícone de servidor em `text-2`, o nome, "host · em <devices>" e um cadeado. Num computador, a linha acrescenta "a chegar do telemóvel" (chegando do celular) quando o celular é administrador, ou "abrir no telemóvel para autorizar" (abrir no celular para autorizar) quando não é. Essas linhas não têm estado e não fazem nada quando tocadas.
- **Entregas aos computadores** (celular): uma linha por servidor e computador, com um ícone de estado: check em `ok` (entregue), relógio em `gold` (esperando), bloqueio em `text-2` (só operador), erro em `crit` (falhou), e o motivo em palavras.
- **Tela do código do computador:** eyebrow, título, as etapas para criar o código no Keel, um campo de texto para o código (`vigil://pair?...`) com um botão **Colar**, o nome do dispositivo e **Continuar**; depois o código de pareamento do Keel descrito acima enquanto se espera a aprovação do Keel; depois "Servidor adicionado." com uma nota de que este computador não pode autorizar outros dispositivos.
- **Avisos** usam um painel de informação em `warn` (perder todos os dispositivos perde a lista criptografada); as ações destrutivas da conta (remover um dispositivo, apagar a conta, começar do zero) usam texto `crit` e um diálogo de confirmação.

### Rede privada

- **Lista de verificação antes do pareamento:** antes de ler o QR code do Keel ou colar o código dele, uma bottom sheet com o eyebrow "Antes de começar", o título "Mesma rede privada que o servidor", quatro linhas de verificação (o Keel só responde por uma rede privada; Tailscale recomendado, ligado com a mesma conta; NetBird, ZeroTier, outra VPN ou a mesma rede local também funcionam; o endereço no código do Keel é o endereço privado do servidor), o principal **Está ligado, continuar** e o secundário **Abrir o Tailscale**.
- **Fora da rede:** na página do servidor, um painel de informação em `warn` com um ícone de cadeado de VPN e "Fora da rede privada. Ligue o Tailscale…", seguido de **Abrir o Tailscale** (abre o app Tailscale quando está instalado, senão a página de download dele). Na lista de servidores, a linha mostra a mesma mensagem numa linha, em `warn`.

### Confirmação

Previsto: uma sheet embutida na gaveta ou uma bottom sheet no celular: o que vai acontecer ("Reiniciar nginx em prod-web-01?"), onde fica registrado ("Fica no log de auditoria do Keel"), e depois o pedido de biometria. Ações críticas acrescentam o código 2FA e, para reiniciar um servidor, digitar o nome dele. Hoje o app pede uma caixa de confirmação antes de desparear um servidor e antes das ações destrutivas da conta.

## Iconografia

Ícones de 16 px com traço de 1.6 px e pontas arredondadas, centralizados, em `gold` ou na cor do texto atual: QR, celular, notebook, escudo, cadeado, chave, grade, check, servidor, documento, olho. Nenhum ícone preenchido, exceto a marca do Vigil e a marca X Delta Core.

## Escrita

- Frases curtas e simples. Diga o que aconteceu e o que fazer: "api-eu-01 · disco 86 %", não "Limite de uso de disco excedido".
- A frota numa frase: "Tudo bem, exceto api-eu-01 com o disco em 86 %."
- Diga onde uma ação fica registrada: "Fica no log de auditoria do Keel."
- Sem pontos de exclamação, sem emojis.

<a name="in-the-app-today"></a>
## No app hoje

A versão 0.1.0 segue exatamente os tokens de cor (`app/lib/theme.dart` e `app/lib/desktop/notch_style.dart` guardam os valores das tabelas acima). Estas partes deste documento ainda não estão construídas:

- o tema claro (o app é só escuro);
- as fontes Manrope, Fraunces e JetBrains Mono (o app usa a fonte da plataforma e `monospace`);
- no celular: as abas, os chips de status, os blocos de indicadores e a sheet de confirmação;
- na faixa do desktop: os símbolos de manutenção e túnel e a saúde por site; a abertura animada a partir da faixa e as sombras na legenda e na gaveta; o painel na barra de menus com mini anéis;
- na gaveta: os períodos da análise, os gráficos e um relatório em PDF; as abas Discos, Serviços e Ações e o Terminal; mais configurações (limites, aparência, som, atalho);
- o estado `maint`, que está definido mas ainda não aparece em lugar nenhum.

Correções de acessibilidade já no app: texto dos botões desativados em `text-2` (6.59:1 em vez de cerca de 3.2:1), o botão destrutivo do diálogo de despareamento em `crit`, e uma forma para cada estado (ponto, triângulo, losango, ponto vazado) na faixa do notch e nas marcas de estado do app, para que nenhum estado seja indicado só pela cor.

## Origem das imagens

Os quadros desta página e todas as imagens do README são gerados por `docs/assets/tools/build_docs_assets.py` a partir dos mesmos valores listados aqui (veja `docs/assets/tools/xdc_style.py`), em todos os idiomas da documentação. Quando um token muda, mude-o em `xdc_style.py`, em `app/lib/theme.dart` e em `app/lib/desktop/notch_style.dart` juntos.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
