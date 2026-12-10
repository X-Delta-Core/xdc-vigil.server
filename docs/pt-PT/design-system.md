<p align="right">
<a href="../design-system.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/design-system.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/design-system.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/design-system.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/design-system.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-design-pt.svg" width="100%" alt="XDC Vigil · Design system — tokens e componentes. Cor, tipografia, espaço, movimento, o notch, anéis e fotografias das máquinas."/>

# Vigil · Design system

## Grafite, dourado e Liquid Glass

Os controlos flutuantes usam vidro translúcido com reflexos dourados e contorno quente. Os gráficos, tabelas e diagnóstico usam fundos sólidos para preservar a leitura. O dourado principal usa o tom `#E2C385` do Keel. A cor de cada estado mantém o seu significado.

No telemóvel, a marca aparece antes do teclado circular de PIN. Os pontos mostram quantos dígitos foram introduzidos. A preferência de movimento reduzido elimina a animação de entrada. No desktop, o vidro acompanha a navegação da cápsula e os separadores de diagnóstico.

A frota e as páginas de servidor só mostram identidades e dados após uma resposta assinada pela rede privada. Quando a prova deixa de estar disponível, a interface oculta os dados e permite voltar a verificar a ligação.

O Vigil partilha a identidade do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) e de xdeltacore.com: grafite quase preto, texto cor de marfim e dourado como único destaque. Acrescenta o que uma app de vigilância precisa: um conjunto calmo de estados, o notch, o anel do servidor e uma fotografia para cada máquina. Este documento é a referência para o tema Flutter (`app/lib/theme.dart`) e para as camadas nativas (`native/`). Os [requisitos de produto](prd.md) dizem o que cada ecrã faz.

**A calma é a regra.** Cinzento quando está tudo bem. A cor só aparece quando algo precisa do utilizador, e nada se mexe nem pisca sem motivo.

Onde a app ainda não segue uma parte deste documento, a secção [Na app hoje](#in-the-app-today) di-lo.

## Marca

<img src="../assets/v1/ds-brand-pt.svg" width="100%" alt="A marca XDC Vigil, um olho cuja pupila é um bastidor de servidores com duas unidades: dourado sobre quase preto, dourado escuro sobre marfim, a sua área de proteção, e a marca a 64, 32, 24 e 16 px."/>

**A marca** é um olho cuja pupila é um bastidor de servidores com duas unidades, cada uma com a sua luz de estado: vigiar os servidores. É desenhada no gradiente dourado da X Delta Core (`#F3DFA9` → `#CFA95F` → `#9A7532`). A origem é `docs/assets/brand/vigil-mark.svg`: caminhos feitos só de linhas retas e arcos de circunferência, para poder ser desenhada sem uma biblioteca SVG.

| Ficheiro | Uso |
|---|---|
| `vigil-mark.svg` | A marca sobre fundo transparente (mestre) |
| `vigil-mark-dark.svg` | Sobre `#07090A`, gradiente dourado |
| `vigil-mark-light.svg` | Sobre marfim `#F4F1EA`, dourado escuro sólido `#8A6420` (4.74:1) |
| `vigil-logo.svg`, `vigil-logo-dark.svg`, `vigil-logo-light.svg` | A marca e o logótipo "Vigil" em Fraunces itálico 500 |

- **Área de proteção:** a própria margem do ficheiro mestre, 152 de 1024 unidades (cerca de 15 %) de cada lado do olho. Mantém-na livre de texto e de outras formas; num mosaico de ícone da app, a marca fica dentro dessa margem.
- **Tamanho mínimo:** 16 px (o ícone mais pequeno do Windows). A 24 px e abaixo, o script dos ícones desenha o olho 18 % maior para que a pupila continue visível.
- **Cor:** o gradiente dourado sobre fundos escuros (a sua paragem mais escura dá 4.72:1 sobre `bg`); `#8A6420` sólido sobre fundos claros. Não a recolores numa cor de estado, nem a desenhes sobre uma fotografia.
- **Onde é gerada:** `python tools/app_icons.py` gera todas as variantes a partir de `vigil-mark.svg`: os SVG escuro e claro, os PNG do cabeçalho dentro da app, o `.ico` do Windows (de 16 a 256 px, também usado pela área de notificação e pelo instalador), os ícones da app para macOS e iOS, o ícone do volume DMG, a imagem de arranque do iOS e o ícone e o ecrã de arranque do Android. Edita o SVG mestre e depois corre o script. Os cartões da documentação desenham os mesmos caminhos (`docs/assets/tools/build_docs_assets.py`).
- **XDC Vigil e X Delta Core:** a marca Vigil identifica a app; a marca X Delta Core fica nas páginas da própria X Delta Core.

## Cor

<img src="../assets/v1/ds-palette-pt.svg" width="100%" alt="Tokens de cor do Vigil: superfícies, texto e destaque dourado, e os cinco estados."/>

### Escuro (por omissão)

A segunda coluna é a constante em `VigilColors` (`app/lib/theme.dart`); um traço significa que a app ainda não usa o token.

| Token | `VigilColors` | Valor | Uso |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Fundo da janela e da app |
| `surface` | `surface` | `#0D1113` | Cartões, folhas, botões secundários, painéis de informação |
| `surface-2` | `surface2` | `#12171A` | Cartões elevados, campos de texto, o ecrã por trás do notch nas ilustrações |
| `line` | `line` | `#1E2529` | Contornos, divisores, grelha dos gráficos, pistas dos anéis na app |
| `line-strong` | `line2` | `#2B3338` | Contornos dos botões secundários, caixas do código de emparelhamento |
| `notch` | `notch` | `#000000` | A faixa do notch, a cápsula e a gaveta. Sempre preto puro, em todos os temas, para se fundirem com o notch físico |
| `text` | `text` | `#ECEFEC` | Texto principal |
| `ivory` | `ivory` | `#C9CED0` | O anel da memória |
| `text-soft` | (literal em `InfoPanel`) | `#C6CCC8` | Texto corrido em cartões e painéis de informação |
| `text-2` | `muted` | `#8C9699` | Texto secundário, símbolos em repouso |
| `gold` | `gold` | `#DFBD72` | Destaque: botão principal, rótulos de passos, anel do CPU, ligações, progresso, anel de foco |
| `gold-light` | - | `#F0D69F` | Texto dourado sobre superfícies escuras, realces (imagens da documentação) |
| `gold-deep` | - | `#A58D62` | Extremos de gradientes, rótulos dourados discretos (imagens da documentação) |
| `on-gold` | `goldInk` | `#14110A` | Texto sobre um preenchimento dourado |

### Estados

| Token | `VigilColors` | Escuro | Claro (previsto) | Significado |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` salva | `#087A52` | Operacional; o anel do disco |
| `warn` | `warn` | `#E7B75F` âmbar | `#8F5F00` | Aviso: disco, memória, certificado a expirar. Substitui a cor de qualquer anel a partir de 85 % |
| `crit` | `critical` | `#F4AFA3` coral | `#B3412F` | Crítico: serviço parado, site em baixo, servidor inalcançável |
| `maint` | `maintenance` | `#8FA8C8` azul ardósia | `#3F6390` | Manutenção, alertas silenciados |
| `idle` | `muted` | `#8C9699` | `#5D6678` | Tudo bem no notch: os símbolos são cinzentos, não verdes. Também "sem contacto" (oco) |

A faixa e a gaveta do computador (`app/lib/desktop/notch_style.dart`) usam os mesmos valores de estado e acrescentam algumas superfícies escuras próprias:

| Token | `NotchColors` | Valor | Uso |
|---|---|---|---|
| `notch-border` | `border` | `#1A2024` | Contorno da legenda, da gaveta e da gaveta da cápsula |
| `notch-card` | `card` | `#0B0E10` | Cartões dentro da gaveta e da página do servidor |
| `notch-divider` | `divider` | `#14191C` | Divisórias dentro da gaveta |
| `notch-row` | `rowLine` | `#12171A` | Linhas entre as filas das tabelas (Análise) |
| `notch-dim` | `dim` | `#5E686C` | Dicas e teclas: o rodapé da legenda, "Ctrl Alt V" |
| `notch-ring-track` | `uptimeTrack` | `#1F262A` | Pista do anel da frota na faixa |

`notch-dim` sobre preto dá 3.67:1: só é usado em dicas de 11 px ou mais que repetem algo dito noutro sítio, nunca para informação de que o utilizador precisa.

No notch, **tudo bem é cinzento**. O verde é usado para "operacional" nas páginas e nas etiquetas, nunca como sinal constante na faixa.

### Claro (previsto)

Hoje a app só traz o tema escuro (`vigilTheme()` é construído com `Brightness.dark`). Estes são os valores do tema claro quando for acrescentado: no telemóvel como opção, e no computador a seguir o sistema. A faixa do notch, a cápsula e a gaveta ficam pretas em todos os temas.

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

Verificado com a fórmula WCAG 2.1 contra cada fundo sobre o qual a cor é desenhada. Todas as cores de texto, ícones e estados acima atingem pelo menos **4.5:1** (WCAG AA para texto normal; 3:1 é o mínimo para texto grande e ícones).

| Par (escuro) | Rácio |
|---|---|
| `text` sobre `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` sobre `surface` | 11.63 |
| `text-2` sobre `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` sobre `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` sobre `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` sobre `gold` | 10.46 |
| `ok` / `warn` / `crit` / `maint` sobre `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` sobre `notch` | 11.43 / 11.34 / 11.51 |
| Texto da etiqueta de estado sobre o seu próprio preenchimento a 10 % (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Par (claro, previsto) | Rácio |
|---|---|
| `text` sobre `bg` / `surface` | 16.38 / 18.05 |
| `text-2` sobre `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` sobre `bg` / `surface` (o mais baixo do tema claro) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) sobre `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` sobre `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` e `line-strong` são decorativas (1.2:1 a 1.6:1): nenhuma informação pode depender só delas. O valor de um anel é dado pelo seu arco colorido e pelo número por baixo, não pela pista; um botão é identificado pelo seu rótulo, não pelo contorno.

O texto dos botões desativados usa `text-2` (`disabledForegroundColor` no tema `OutlinedButton` da app), 6.59:1 sobre `bg`. A predefinição do Flutter, 38 % de `text`, fica só em cerca de 3.2:1 e não é usada.

## Tipografia

<img src="../assets/v1/ds-type-pt.svg" width="100%" alt="Tipografia do Vigil: Manrope para a interface, Fraunces itálico para palavras em destaque, JetBrains Mono para valores técnicos, e a escala de tamanhos."/>

| Família | Uso | Pesos |
|---|---|---|
| **Manrope** | Tudo na interface | 800 títulos, 700 rótulos e botões, 600 secundário, 400 texto corrido |
| **Fraunces itálico** | Uma palavra em destaque num título, a dourado ("Cada máquina, *um anel*"). Nunca para texto corrido | 500 |
| **JetBrains Mono** | Valores técnicos: percentagens, IPs, versões, portas, o código de emparelhamento, contagens decrescentes | 600, 400 |

| Nível | Tamanho / altura de linha | Uso |
|---|---|---|
| Display | 34 / 40 | Títulos de janelas, a frase da frota no telemóvel |
| Título | 28 / 34 | Títulos de páginas |
| Cabeçalho | 20 / 26 | Nome da máquina na sua página, títulos de cartões |
| Corpo | 15 / 22 | Texto |
| Legenda | 13 / 18 | Legendas, células de tabelas, linhas da legenda do notch |
| Kicker | 11.5 / 14, maiúsculas, espaçamento 2.6 px, 700 | Rótulos de secção e de passo acima dos títulos (`Eyebrow` na app) |

Nada abaixo de **11 px**. Os números em tabelas e anéis usam algarismos tabulares.

As três famílias são usadas hoje nas imagens da documentação. A app ainda não as inclui: usa a letra por omissão da plataforma e a família genérica `monospace`, com os pesos e tamanhos acima.

## Espaço, raios, tamanhos

| Token | Valores |
|---|---|
| Espaço (base 4 px) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Raio | `6` etiquetas dentro de linhas · `10` botões do cabeçalho da gaveta · `12` controlos, mosaicos · `14` painéis de informação, linhas de lista, cartões na gaveta, caixas do código de emparelhamento · `16` botões no telemóvel · `18` os cantos inferiores da barra do notch · `20` cartões grandes no telemóvel (o `Card` da app) · `22` a legenda ao passar o rato · `24` a gaveta no modo cápsula · `36` os cantos inferiores da gaveta sob um notch · `pill` a cápsula, seletores, etiquetas de estado |
| Altura dos controlos | `28` compacto · `36` por omissão · `44` toque (área de toque mínima no telemóvel e em ecrãs táteis) · `54` botões de largura total no telemóvel |
| Faixa do computador | Sob um notch: tão alta como o notch físico e com pelo menos 440 px de largura, com a largura da câmara deixada vazia ao meio (alternativa: 34 px de altura, intervalo de 190 px). Cápsula (Windows, Macs sem notch): 30 px de altura, 10 px abaixo do limite superior. Um símbolo de 7 px por servidor, a cerca de 6 px uns dos outros; quadrados de site de 6 px; um anel da frota de 14 px |
| Painéis do computador | Legenda com 420 px de largura; gaveta com 960 px de largura; página do servidor até 786 px de altura; folhas com 660 px de altura |
| Ícones | 16 px com traço de 1.6 px, pontas e junções arredondadas |

## Movimento

| Token | Valor | Uso |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Por omissão em todas as transições |
| `notch-resize` | 260 ms, ease out (cúbica) | O painel a mudar de tamanho entre a gaveta, a página do servidor e as folhas (na app, a gaveta em si aparece sem transição a partir da faixa) |
| `notch-switch` | desvanecimento cruzado de 180 ms | Mudar o que o painel mostra |
| `hover-delay` | 250 ms | Antes de a legenda abrir por baixo da faixa |
| `leave-collapse` | 450 ms | Depois de o ponteiro sair, a gaveta ou a página do servidor recolhem-se de volta à faixa (não enquanto o campo de pesquisa tem o foco; as folhas ficam abertas) |
| `fast` | 150 ms | Passar o rato, pressionar, mudar de separador |
| `ring-draw` | 1.2 a 1.6 s, `ease` | Os anéis a desenharem-se quando aparecem pela primeira vez; as atualizações seguintes animam até ao novo valor em 700 ms |
| `warn-hold` | 4 s | Quanto tempo a faixa mostra o motivo de um aviso novo ou de uma perda de contacto; o motivo de um crítico fica até a gaveta abrir |
| `crit-pulse` | 1.2 s em cada sentido na faixa (1.1 s no `StatusDot` do telemóvel) | Um símbolo crítico esbate-se até 55 % e o seu halo cresce 1.5 px, até ser visto |

Com **reduzir movimento** ativo, o símbolo crítico para de pulsar e fica totalmente coral (a faixa e o telemóvel leem a definição do sistema). Previsto para a mesma definição: a gaveta a abrir com um desvanecimento de 150 ms e os anéis a aparecerem já no seu valor.

## Componentes

<img src="../assets/v1/ds-components-pt.svg" width="100%" alt="Componentes do Vigil: símbolos do notch, o anel do servidor, a faixa do notch, botões e etiquetas de estado."/>

### Símbolos do notch

| Símbolo | Significa | Na faixa do computador hoje |
|---|---|---|
| Ponto, 7 px, `idle` | Um servidor, tudo bem | Sim |
| Triângulo, 7 px, `warn`, com um halo a 22 % | Um servidor com um aviso | Sim |
| Losango, 7 px, `crit`, com um halo, a pulsar | Um servidor crítico | Sim |
| Ponto oco, 7 px, traço de 1.5 px, `idle` | Um servidor sem contacto | Sim |
| Quadrado arredondado, 6 px, raio 1.5, `idle` | Um site publicado (no máximo 12) | Sim, sempre cinzento: a saúde por site está prevista |
| Anel pequeno, 14 px, traço de 2.6 px | Proporção dos servidores em contacto agora: `ok` a 100 %, `warn` a partir de 50 %, `crit` abaixo | Sim |
| Ponto pequeno, 3.6 px | Em manutenção, alertas silenciados | Previsto |
| Cadeado dourado + contagem decrescente (mono) | Um túnel aberto e o tempo restante | Previsto |

A **forma** do símbolo diz o que é e a sua **cor** diz como está, por isso um estado nunca é indicado só pela cor: cada estado tem a sua própria forma (`NotchGlyph` em `app/lib/desktop/notch_style.dart`; o `StatusDot` do telemóvel em `app/lib/widgets/rings.dart` usa as mesmas formas). Os leitores de ecrã recebem o estado por extenso ("Tudo bem", "Aviso", "Crítico", "Sem contacto"). A legenda ao passar o rato repete cada servidor com o seu nome e o motivo por extenso. A faixa não mostra fotografias; as fotografias estão na gaveta.

### Faixa do computador, legenda e gaveta

No computador, o Vigil não tem uma janela normal: é esta faixa, sempre visível no topo do ecrã, ao centro, e tudo abre a partir dela.

- **Faixa sob um notch (macOS):** preto `notch`, à volta do notch físico, tão alta como o notch, com pelo menos 440 px de largura, e cantos inferiores arredondados de 18 px. Símbolos dos servidores e quadrados dos sites à esquerda da câmara, o anel da frota à direita.
- **Cápsula (Windows, Macs sem notch):** uma pílula preta com 30 px de altura, 10 px abaixo do limite superior, centrada, com contorno `line` de 1 px e 16 px de margem interior; símbolos dos servidores, uma divisória fina, quadrados dos sites e o anel da frota. Sem servidores: o símbolo do Vigil e "Vigil · sem servidores".
- **Mensagem de motivo:** quando um servidor passa a aviso, crítico ou sem contacto, o seu nome e o motivo aparecem na faixa ("api-eu-01 · disco 86 %") em 11.5 px 700, em `warn`, `crit` (800) ou `text-soft`. Desaparece ao fim de 4 s; uma crítica fica, com um contorno coral na faixa, até a gaveta abrir.
- **Legenda:** ao fim de 250 ms com o rato por cima, um painel preto com 420 px de largura, 10 px abaixo da faixa, raio 22, contorno `notch-border`, sem sombra. Uma linha por servidor: símbolo, nome (13 px 700), motivo (em `warn` ou `crit` quando precisa de atenção). Rodapé em `notch-dim`: "Clique para abrir · clique direito para Definições". Clicar nela abre a gaveta.
- **Abertura:** um clique na faixa, o ícone na área de notificação ou na barra de menus, ou **Ctrl+Alt+V** (**⌃⌥V** no macOS) abre a gaveta; o atalho também põe o cursor no campo de pesquisa. Um clique direito abre Definições. **Esc**, um clique na faixa, ou o ponteiro sair durante 450 ms recolhe-a.
- **Gaveta:** 960 px de largura, preta, contorno `notch-border`, sem sombra; cantos inferiores de 36 sob um notch, 24 em toda a volta no modo cápsula (os símbolos da cápsula, a tecla "Ctrl Alt V" e o anel ficam na sua linha de cima). Conteúdo, de cima para baixo:
  - cabeçalho: "Frota", "N máquinas · N sites" e o número de avisos em `warn`; um seletor segmentado **Completo / Leve** (Completo por omissão, não memorizado); botões **Análise** e **Definições** (34 px, raio 10, ícone `gold`);
  - até cinco servidores como anéis à volta das suas fotografias, o mais urgente maior (anel de 196 px) ao centro e os outros a 120 px; em Completo cada mosaico acrescenta os três valores, uma linha com o tempo ligado, os sites e o tipo de máquina, e uma etiqueta com o motivo; um mosaico tracejado **Emparelhar** (círculo de 84 px) abre "Adicionar servidor";
  - em Completo, quatro números em tempo real: sites publicados, alertas ativos, servidores em contacto, CPU média;
  - um campo de pesquisa (44 px, raio 15) para o nome ou o endereço de um servidor, com a tecla "Ctrl Alt V"; Enter abre o primeiro resultado;
  - rodapé: a legenda dos anéis (Disco, Memória, CPU, de fora para dentro) e "Pedidos assinados · rede privada".
- **Página do servidor (na gaveta):** "‹ Frota", um anel de 132 px, o nome (28 px), uma etiqueta de estado, hardware e sistema, versão do Keel, host, tempo ligado e papel; **Abrir Keel**, **Túnel 15 min** (só Administrador) e **Remover** (com uma barra de confirmação); separadores **Desempenho**, **Alertas** e **Acesso**.
- **Folhas (na gaveta, 660 px de altura, "‹ Frota" para voltar):** **Adicionar servidor** (a verificação da rede privada e dois cartões, "Receber de um telemóvel" e "Adicionar com código"), **Conta Vigil**, **Definições** e **Análise da frota**.
- **Definições:** "Iniciar com o Windows" / "Abrir o Vigil ao iniciar sessão" (desligado por omissão), Conta Vigil, a versão e **Atualizações**, e **Sair do Vigil** em `crit`.
- **Análise da frota:** uma tabela com os valores atuais de cada servidor (estado, CPU, memória, disco, sites) e a frase da frota. Os períodos, os gráficos, o histórico e um relatório PDF estão previstos.
- **Área de notificação e barra de menus:** o Windows mostra o ícone da app na área de notificação (um clique abre a gaveta; a dica é a frase da frota; um balão genérico num novo alerta crítico). O macOS mostra o símbolo do Vigil na barra de menus. Os dois menus: **Abrir a frota**, **Adicionar servidor (código)**, **Conta Vigil**, **Definições**, **Sair do Vigil**.

### Anel do servidor

<img src="../assets/v1/screen-ring-pt.svg" width="100%" alt="A gaveta da frota com os anéis dos servidores (ilustração de conceito com dados de demonstração)."/>

- Três anéis concêntricos, de fora para dentro: **disco** (`ok` salva), **memória** (`ivory`), **CPU** (`gold`). Cada um começa às 12 horas e corre no sentido dos ponteiros do relógio.
- Qualquer anel a **85 % ou mais passa a âmbar `warn`**. Uma máquina crítica ou sem contacto mostra um tratamento `crit` ou oco na sua fotografia e no seu rótulo; os anéis continuam a mostrar os últimos valores conhecidos.
- Pista: `line` na app (as ilustrações da documentação desenham-na em `line-strong` com 55 % de opacidade). Pontas arredondadas no arco do valor.
- Tamanhos na app (`ServerRings`): uma caixa quadrada, 132 px por omissão; traço de 4.5 % da caixa; cada anel 1.7 traços para dentro do anterior; a fotografia da máquina, recortada num círculo, com 56 % da largura da caixa. As ilustrações usam raio 46 com traço de 4.6 px para os anéis pequenos e raio 70 com 6 px para a máquina que precisa de atenção.
- A **fotografia da máquina** fica ao centro, recortada sobre um fundo transparente com uma sombra de contacto suave. Por baixo do anel: nome (700), sistema (`text-2`), os três valores em mono, e o motivo de um aviso em `warn`.

### Fotografias das máquinas

Cada máquina aparece com uma ilustração do tipo que o Keel indica em `server.hardware.kind`. O administrador pode corrigir o tipo no Keel. As 15 imagens em `app/assets/servers/<kind>.png` mantêm o recorte transparente e pesam menos de 300 KiB cada. As cinco máquinas com ecrã mostram a visão geral de demonstração do Keel em dourado e grafite, com o logotipo atual. Os [créditos das imagens](../../app/assets/servers/CREDITS.md) identificam as referências usadas.

- A fotografia é a mesma em todos os estados; o estado é dado pelo anel e pelo rótulo à volta.
- Fica dentro dos anéis e na página do servidor, sobre qualquer fundo, e é descodificada ao tamanho em que é mostrada. A faixa do computador mostra símbolos, não fotografias.
- Ao lado, uma linha identifica a máquina: o tipo e o fornecedor, ou o fabricante e o modelo ("VPS · Hetzner", "Mac mini · Macmini9,1").
- Se uma fotografia não puder ser carregada, uma forma vazia com o mesmo tamanho fica no seu lugar.

<img src="../assets/v1/ds-devices-pt.svg" width="100%" alt="Biblioteca de imagens de máquinas: portátil, Mac mini, computador de secretária, servidor de rack, VPS e placa."/>

As imagens da documentação não incluem as fotografias: usam no seu lugar seis desenhos de linha numa só cor (portátil, Mac mini, computador de secretária, servidor de rack, VPS, placa), traço de 1.4 px, pontas e junções arredondadas, `gold`, ou `warn` quando a máquina tem um aviso.

### Cartões e mosaicos

- **Cartão:** `surface`, `line` de 1 px, raio 20 (o `CardTheme` da app), sem elevação. Margem interior de 18 a 24.
- **Painel de informação:** `surface`, `line` de 1 px, raio 14, margem interior 14; um ícone de 18 px numa cor de estado e texto `text-soft` de 12.5 px (`InfoPanel`).
- **Mosaico de indicador:** `surface`, raio 12; rótulo em legenda 700 `text-2`, qualificador ("30 d", "hoje") em `gold-deep`, valor em cabeçalho 800. Um valor numa cor de estado só quando precisa de atenção.
- **Etiqueta de conceito e demonstração:** uma pílula dourada "CONCEITO · DADOS DE DEMONSTRAÇÃO" em cada ilustração e no modo de demonstração.

### Botões

| Tipo | Aspeto | Uso |
|---|---|---|
| Principal | Preenchimento `gold`, texto `on-gold` 15 px 800, raio 16, 54 px de altura e largura total no telemóvel (`FilledButton`) | Um por vista: **Abrir Keel**, **Continuar**, **Emparelhar** |
| Secundário | Preenchimento `surface`, contorno `line-strong`, `text` 15 px 700, a mesma forma (`OutlinedButton`) | Túnel…, Terminal, Cancelar |
| Discreto | Só texto, `gold` (ou `text-2` para "‹ Frota") | "‹ Frota", ligações |
| Destrutivo | Aspeto secundário com texto `crit`; nunca o foco por omissão. Nos diálogos, um botão de texto em `crit` (10.40:1 sobre `surface`) | Reiniciar servidor, Revogar, Remover (desemparelhar) |

No computador, os botões compactos são pílulas de 36 px de altura, como nas ilustrações.

Numa confirmação destrutiva o foco começa em **Cancelar**, para que um Enter perdido não confirme.

### Etiquetas de estado

Pílula, 20 px de altura, texto de 10.5 px 700 com espaçamento de 0.8 px, cor do estado com preenchimento a 10 % e contorno a 35 %: **Operacional**, **Aviso**, **Crítico**, **Manutenção**.

### Separadores e seletores

Separadores em pílula: o ativo com texto `gold` sobre um preenchimento dourado a 14 % e contorno dourado a 40 %; os inativos em `text-2`. Os seletores Completo / Leve e de período (24 h · 7 d · 30 d) usam o mesmo aspeto segmentado.

### Código de emparelhamento

O código de 6 dígitos é mostrado em dois grupos de três. Na app (`pair_screen.dart`) cada dígito tem a sua caixa: 46 por 62 px, preenchimento `surface`, contorno `line-strong`, raio 14, o dígito em mono 28 px 500 em `text`, com um intervalo de 14 px entre os grupos e a instrução por cima: comparar o código com o mostrado no Keel e depois aprovar lá. As ilustrações mostram o aspeto previsto: `042 917` em JetBrains Mono 600, `gold`, num só cartão com contorno dourado.

### Conta Vigil, aprovação de dispositivos e código do computador

Três ecrãs acrescentados com a conta opcional e o código do computador (`account_screen.dart`, `desktop_code_screen.dart`). Usam os mesmos tokens e componentes que o resto da app; o que lhes é próprio:

- **Código da conta (`SasCode`).** O código de 6 dígitos que o novo dispositivo e o dispositivo que aprova mostram os dois, numa linha em dois grupos (`123 456`), mono 44 px 800, `gold`, espaçamento entre letras 6 (10.54:1 sobre `surface`). Por baixo, uma instrução: confirmar que o outro dispositivo mostra exatamente o mesmo código antes de aprovar lá. O dispositivo que aprova oferece **Os códigos são iguais · Aprovar** (principal) e **Recusar** (secundário). O código de emparelhamento do Keel mantém os dígitos em caixas descritos acima, porque o utilizador o compara com o ecrã do Keel, não com outro dispositivo Vigil.
- **Botões de início de sessão.** O botão Google segue o botão escuro da própria Google: preenchimento `#131314`, contorno `#8E918F`, texto `#E3E3E3` 16 px 600 (14.47:1), a marca Google de quatro cores, os 54 px de altura e o raio 16 da app. O botão X Delta Core é um botão secundário. Não há outro fornecedor.
- **Ícone da conta** na barra superior da lista de servidores, com um distintivo `gold` quando um novo dispositivo está à espera de aprovação.
- **Estado da sincronização:** um cartão com um ícone de nuvem em `ok` (sincronizado, com a hora) ou `warn` (ainda não sincronizado).
- **Noutros dispositivos:** por baixo dos servidores emparelhados, um sobretítulo «Noutros dispositivos» e uma linha por cada servidor que só outros dispositivos da conta têm: um ícone de servidor em `text-2`, o nome, «host · em <dispositivos>», e um cadeado. Num computador, a linha acrescenta «a chegar do telemóvel» quando o telemóvel é Administrador, ou «abrir no telemóvel para autorizar» quando não é. Estas linhas não têm estado e não fazem nada quando se toca nelas.
- **Entregas aos computadores** (telemóvel): uma linha por servidor e computador, com um ícone de estado: visto em `ok` (entregue), relógio em `gold` (à espera), bloqueio em `text-2` (só Operador), erro em `crit` (falhou), e o motivo por palavras.
- **Ecrã do código do computador:** sobretítulo, título, os passos para criar o código no Keel, um campo de texto para o código (`vigil://pair?...`) com um botão **Colar**, o nome do dispositivo, e **Continuar**; depois o código de emparelhamento do Keel descrito acima enquanto se espera pela aprovação do Keel; depois «Servidor adicionado.» com uma nota a dizer que este computador não pode autorizar outros dispositivos.
- **Os avisos** usam um painel de informação em `warn` (perder todos os dispositivos é perder a lista cifrada); as ações destrutivas da conta (remover um dispositivo, apagar a conta, começar do zero) usam texto `crit` e uma caixa de confirmação.

### Rede privada

- **Lista de verificação antes de emparelhar:** antes de ler o QR code do Keel ou de colar o seu código, uma folha inferior com o sobretítulo "Antes de começar", o título "Mesma rede privada que o servidor", quatro linhas de verificação (o Keel só responde através de uma rede privada; recomenda-se o Tailscale, ligado com a mesma conta; o NetBird, o ZeroTier, outra VPN ou a mesma rede local também funcionam; o endereço no código do Keel é o endereço privado do servidor), o principal **Está ligado, continuar** e o secundário **Abrir o Tailscale**.
- **Fora da rede:** na página do servidor, um painel de informação em `warn` com um ícone de cadeado de VPN e "Fora da rede privada. Ligue o Tailscale…", seguido de **Abrir o Tailscale** (abre a app do Tailscale quando está instalada, caso contrário a sua página de transferência). Na lista de servidores, a linha mostra a mesma mensagem numa só linha, em `warn`.

### Confirmação

Previsto: uma folha dentro da gaveta ou uma folha inferior no telemóvel: o que vai acontecer ("Reiniciar o nginx em prod-web-01?"), onde fica registado ("Fica no registo de auditoria do Keel"), e depois o pedido de biometria. As ações críticas acrescentam o código 2FA e, para reiniciar um servidor, escrever o seu nome. Hoje a app pede uma caixa de confirmação antes de desemparelhar um servidor e antes das ações destrutivas da conta.

## Iconografia

Ícones de 16 px com traço de 1.6 px e pontas arredondadas, centrados, em `gold` ou na cor do texto atual: QR, telemóvel, portátil, escudo, cadeado, chave, grelha, visto, servidor, documento, olho. Sem ícones preenchidos, exceto a marca Vigil e a marca X Delta Core.

## Escrita

- Frases curtas e simples. Diz o que aconteceu e o que fazer: "api-eu-01 · disco 86 %", não "Limiar de utilização de disco excedido".
- A frota numa frase: "Tudo bem, exceto api-eu-01 com o disco a 86 %."
- Diz onde fica registada uma ação: "Fica no registo de auditoria do Keel."
- Sem pontos de exclamação, sem emojis.

<a name="in-the-app-today"></a>
## Na app hoje

A versão 0.1.0 segue exatamente os tokens de cor (`app/lib/theme.dart` e `app/lib/desktop/notch_style.dart` têm os valores das tabelas acima). Estas partes deste documento ainda não estão construídas:

- o tema claro (a app é só escura);
- as letras Manrope, Fraunces e JetBrains Mono (a app usa a letra da plataforma e `monospace`);
- no telemóvel: os separadores, as etiquetas de estado, os mosaicos de indicador e a folha de confirmação;
- na faixa do computador: os símbolos de manutenção e túnel e a saúde por site; a abertura animada a partir da faixa e as sombras na legenda e na gaveta; o painel na barra de menus com mini-anéis;
- na gaveta: os períodos da análise, os gráficos e um relatório PDF; os separadores Discos, Serviços e Ações e o Terminal; mais definições (limiares, aparência, som, atalho);
- o estado `maint`, que está definido mas ainda não aparece em lado nenhum.

Correções de acessibilidade já na app: texto dos botões desativados em `text-2` (6.59:1 em vez de cerca de 3.2:1), o botão destrutivo do diálogo de desemparelhar em `crit`, e uma forma para cada estado (ponto, triângulo, losango, ponto oco) na faixa do notch e nas marcas de estado da app, para que nenhum estado seja indicado só pela cor.

## Origem das imagens

Os quadros desta página e todas as imagens do README são gerados por `docs/assets/tools/build_docs_assets.py` a partir dos mesmos valores aqui listados (vê `docs/assets/tools/xdc_style.py`), em todas as línguas da documentação. Quando um token muda, muda-o em `xdc_style.py`, em `app/lib/theme.dart` e em `app/lib/desktop/notch_style.dart` ao mesmo tempo.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
