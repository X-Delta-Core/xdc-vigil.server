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

O Vigil partilha a identidade do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) e de xdeltacore.com: grafite quase preto, texto cor de marfim e dourado como único destaque. Acrescenta o que uma app de vigilância precisa: um conjunto calmo de estados, o notch, o anel do servidor e uma fotografia para cada máquina. Este documento é a referência para o tema Flutter (`app/lib/theme.dart`) e para as camadas nativas (`native/`). Os [requisitos de produto](prd.md) dizem o que cada ecrã faz.

**A calma é a regra.** Cinzento quando está tudo bem. A cor só aparece quando algo precisa do utilizador, e nada se mexe nem pisca sem motivo.

Onde a app ainda não segue uma parte deste documento, a secção [Na app hoje](#in-the-app-today) di-lo.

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

A faixa do notch no macOS (`native/macos/NotchPanel.swift`) repete estes valores em Swift: `idle` `#8C9699` para "ok" e "desconhecido", `warn` `#E7B75F`, `crit` `#F4AFA3`, e `gold` `#DFBD72` para o anel da frota.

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
| Raio | `6` etiquetas dentro de linhas · `12` controlos, mosaicos, os cantos inferiores da faixa do notch · `14` painéis de informação, linhas de lista, caixas do código de emparelhamento · `16` botões na app, cartões · `20` janelas e cartões grandes (o `Card` da app) · `28` cantos inferiores da gaveta · `pill` seletores, etiquetas de estado |
| Altura dos controlos | `28` compacto · `36` por omissão · `44` toque (área de toque mínima no telemóvel e em ecrãs táteis) · `54` botões de largura total no telemóvel |
| Faixa do notch | Tão alta como o notch físico (32 px para a cápsula em ecrãs sem notch); cada máquina com uma fotografia de 18 px e uma marca de estado de 9 px, a 6 px umas das outras |
| Ícones | 16 px com traço de 1.6 px, pontas e junções arredondadas |

## Movimento

| Token | Valor | Uso |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Por omissão em todas as transições |
| `spring-open` | cerca de 320 ms, ligeiro excesso | A gaveta a abrir a partir do notch; Completo e Leve a transformarem-se um no outro |
| `fast` | 150 ms | Passar o rato, pressionar, mudar de separador |
| `ring-draw` | 1.2 a 1.6 s, `ease` | Os anéis a desenharem-se quando aparecem pela primeira vez; as atualizações seguintes animam até ao novo valor em 700 ms |
| `warn-hold` | 4 s | Quanto tempo a faixa mostra o motivo de um aviso novo |
| `crit-pulse` | 1.1 s em cada sentido, ease in and out | Um símbolo crítico oscila entre opacidade total e 45 % até ser visto (`NotchPanel.swift`, `StatusDot`) |

Com **reduzir movimento** ativo: a gaveta e o seletor Completo / Leve passam a um desvanecimento de 150 ms, os anéis aparecem já no seu valor, e o símbolo crítico para de pulsar e fica totalmente coral (a faixa do notch já lê a definição do sistema). Os gráficos atualizam sem deslizar.

## Componentes

<img src="../assets/v1/ds-components-pt.svg" width="100%" alt="Componentes do Vigil: símbolos do notch, o anel do servidor, a faixa do notch, botões e etiquetas de estado."/>

### Símbolos do notch

| Símbolo | Significa | Na faixa do notch hoje |
|---|---|---|
| Fotografia redonda do tipo da máquina, 18 px, com um anel de 1.2 px na cor do estado, seguida, 3 px depois, pela sua marca de estado | Um servidor | Sim; a fotografia esbate-se para 55 % quando está sem contacto |
| Marca de estado, caixa de 9 px: ponto cheio (7 px) | Tudo bem, em `idle` | Sim |
| Marca de estado: triângulo | Aviso, em `warn` | Sim |
| Marca de estado: losango, a pulsar | Crítico, em `crit` | Sim |
| Marca de estado: ponto oco (7 px, traço de 1.2 px) | Sem contacto, em `idle` | Sim |
| Quadrado arredondado, 6 px | Um site publicado (resposta HTTP e certificado) | Previsto |
| Ponto pequeno, 3.6 px | Em manutenção, alertas silenciados | Previsto |
| Cadeado dourado + contagem decrescente (mono) | Um túnel aberto e o tempo restante | Previsto |
| Anel pequeno, 11 px, traço de 1.6 px | Disponibilidade da frota em 30 dias | Desenhado em `gold` com um valor fixo; ainda não alimentado com dados |

A **forma** do símbolo diz o que é e a sua **cor** diz como está (`idle`, `warn`, `crit`, `maint`), por isso um estado nunca é indicado só pela cor. A legenda ao passar o rato repete cada símbolo com o nome e o estado por extenso. As marcas de estado seguem esta regra: cada estado tem a sua própria forma, além da cor (`StateMark` em `native/macos/NotchPanel.swift`; as mesmas formas são o `StatusDot` da app em `app/lib/widgets/rings.dart`, desenhado numa caixa 1.35 vezes o seu tamanho, que também dá o estado por extenso aos leitores de ecrã). Se faltar uma fotografia na compilação, a marca de estado aparece sozinha. A faixa do macOS com estas marcas ainda não foi compilada; precisa de um Mac.

### Faixa do notch, legenda e gaveta

- **Faixa:** preto `notch`, a prolongar o notch físico para os dois lados (110 px de cada lado) com cantos inferiores arredondados de 12 px; símbolos à esquerda, túneis e o anel da frota à direita. Em ecrãs sem notch, o mesmo conteúdo numa cápsula preta, de 260 por 32 px, centrada no topo. No Windows a cápsula está prevista; hoje há um ícone na área de notificação.
- **Legenda (prevista):** desce ao passar o rato; uma linha por símbolo (símbolo, nome em 700, "· estado" na cor do estado); rodapé "Clica para abrir · clique direito para Definições".
- **Gaveta (prevista):** preto `notch`, contorno `line` de 1 px, cantos inferiores de 28 px. Cabeçalho com o resumo da frota e o seletor Completo / Leve; anéis; no modo Completo, indicadores e cartões; barra de comandos; legenda dos anéis.

### Anel do servidor

<img src="../assets/v1/screen-ring-pt.svg" width="100%" alt="A gaveta da frota com os anéis dos servidores (ilustração de conceito com dados de demonstração)."/>

- Três anéis concêntricos, de fora para dentro: **disco** (`ok` salva), **memória** (`ivory`), **CPU** (`gold`). Cada um começa às 12 horas e corre no sentido dos ponteiros do relógio.
- Qualquer anel a **85 % ou mais passa a âmbar `warn`**. Uma máquina crítica ou sem contacto mostra um tratamento `crit` ou oco na sua fotografia e no seu rótulo; os anéis continuam a mostrar os últimos valores conhecidos.
- Pista: `line` na app (as ilustrações da documentação desenham-na em `line-strong` com 55 % de opacidade). Pontas arredondadas no arco do valor.
- Tamanhos na app (`ServerRings`): uma caixa quadrada, 132 px por omissão; traço de 4.5 % da caixa; cada anel 1.7 traços para dentro do anterior; a fotografia da máquina, recortada num círculo, com 56 % da largura da caixa. As ilustrações usam raio 46 com traço de 4.6 px para os anéis pequenos e raio 70 com 6 px para a máquina que precisa de atenção.
- A **fotografia da máquina** fica ao centro. Por baixo do anel: nome (700), sistema (`text-2`), os três valores em mono, e o motivo de um aviso em `warn`.

### Fotografias das máquinas

Cada máquina aparece com uma **fotografia do seu tipo**, o `server.hardware.kind` que o Keel indica: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, e `unknown` para tudo o resto. O Keel deteta o tipo e um administrador pode corrigi-lo no Keel; o Vigil não tem escolha própria. As fotografias estão em `app/assets/servers/<kind>.jpg`, com 1200 px de largura, sem metadados, do Unsplash sob a Unsplash License (créditos em `app/assets/servers/CREDITS.md`). `vps`, `container` e `cloud` mostram um centro de dados, porque a máquina real não se vê.

- A fotografia é a mesma em todos os estados; o estado é dado pelo anel e pelo rótulo à volta.
- É recortada num círculo dentro dos anéis e na faixa do notch, ou num retângulo com raio 14 nos outros sítios, e descodificada ao tamanho em que é mostrada.
- Ao lado, uma linha identifica a máquina: o tipo e o fornecedor, ou o fabricante e o modelo ("VPS · Hetzner", "Mac mini · Macmini9,1").
- Se uma fotografia não puder ser carregada, uma forma da cor `line` com o mesmo tamanho fica no seu lugar.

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

### Confirmação

Previsto: uma folha dentro da gaveta ou uma folha inferior no telemóvel: o que vai acontecer ("Reiniciar o nginx em prod-web-01?"), onde fica registado ("Fica no registo de auditoria do Keel"), e depois o pedido de biometria. As ações críticas acrescentam o código 2FA e, para reiniciar um servidor, escrever o seu nome. Hoje a app pede uma caixa de confirmação antes de desemparelhar um servidor e antes das ações destrutivas da conta.

## Iconografia

Ícones de 16 px com traço de 1.6 px e pontas arredondadas, centrados, em `gold` ou na cor do texto atual: QR, telemóvel, portátil, escudo, cadeado, chave, grelha, visto, servidor, documento, olho. Sem ícones preenchidos, exceto a marca X Delta Core.

## Escrita

- Frases curtas e simples. Diz o que aconteceu e o que fazer: "api-eu-01 · disco 86 %", não "Limiar de utilização de disco excedido".
- A frota numa frase: "Tudo bem, exceto api-eu-01 com o disco a 86 %."
- Diz onde fica registada uma ação: "Fica no registo de auditoria do Keel."
- Sem pontos de exclamação, sem emojis.

<a name="in-the-app-today"></a>
## Na app hoje

A versão 0.1.0 segue exatamente os tokens de cor (`app/lib/theme.dart` e `native/macos/NotchPanel.swift` têm os valores das tabelas acima). Estas partes deste documento ainda não estão construídas:

- o tema claro (a app é só escura);
- as letras Manrope, Fraunces e JetBrains Mono (a app usa a letra da plataforma e `monospace`);
- a gaveta da frota, os separadores e seletores, as etiquetas de estado, os mosaicos de indicador e a folha de confirmação;
- na faixa do notch: a legenda ao passar o rato, os símbolos de site, manutenção e túnel, e dados reais para o anel da frota;
- a cápsula do Windows (o Windows tem um ícone na área de notificação);
- o estado `maint`, que está definido mas ainda não aparece em lado nenhum.

Correções de acessibilidade já na app: texto dos botões desativados em `text-2` (6.59:1 em vez de cerca de 3.2:1), o botão destrutivo do diálogo de desemparelhar em `crit`, e uma forma para cada estado (ponto, triângulo, losango, ponto oco) na faixa do notch e nas marcas de estado da app, para que nenhum estado seja indicado só pela cor.

## Origem das imagens

Os quadros desta página e todas as imagens do README são gerados por `docs/assets/tools/build_docs_assets.py` a partir dos mesmos valores aqui listados (vê `docs/assets/tools/xdc_style.py`), em todas as línguas da documentação. Quando um token muda, muda-o em `xdc_style.py`, em `app/lib/theme.dart` e em `native/macos/NotchPanel.swift` ao mesmo tempo.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
