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

A faixa do notch no macOS (`native/macos/NotchPanel.swift`) repete esses valores em Swift: `idle` `#8C9699` para "ok" e "unknown", `warn` `#E7B75F`, `crit` `#F4AFA3`, e `gold` `#DFBD72` para o anel da frota.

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
| Raio | `6` chips dentro de linhas · `12` controles, blocos, os cantos inferiores da faixa do notch · `14` painéis de informação, linhas de lista, caixas do código de pareamento · `16` botões no app, cards · `20` janelas e cards grandes (o `Card` do app) · `28` cantos inferiores da gaveta · `pill` chaves, chips de status |
| Altura de controle | `28` compacto · `36` padrão · `44` toque (alvo de toque mínimo no celular e em telas sensíveis ao toque) · `54` botões de largura total no celular |
| Faixa do notch | Tão alta quanto o notch do hardware (32 px para a cápsula em telas sem notch); cada máquina com uma foto de 18 px e uma marca de estado de 9 px, a 6 px umas das outras |
| Ícones | 16 px com traço de 1.6 px, pontas e junções arredondadas |

## Movimento

| Token | Valor | Uso |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Padrão para toda transição |
| `spring-open` | cerca de 320 ms, leve ultrapassagem | A gaveta abrindo a partir do notch; Completo e Leve se transformando um no outro |
| `fast` | 150 ms | Passar o mouse, pressionar, trocar de aba |
| `ring-draw` | 1.2 a 1.6 s, `ease` | Os anéis se desenhando na primeira exibição; as atualizações seguintes animam até o novo valor em 700 ms |
| `warn-hold` | 4 s | Por quanto tempo a faixa mostra o motivo de um aviso novo |
| `crit-pulse` | 1.1 s em cada sentido, ease in and out | Um símbolo crítico esmaece entre opacidade total e 45 % até ser visto (`NotchPanel.swift`, `StatusDot`) |

Com **reduzir movimento** ativado: a gaveta e a chave Completo / Leve viram um esmaecimento de 150 ms, os anéis aparecem já no seu valor, e o símbolo crítico para de pulsar e fica totalmente coral (a faixa do notch já lê a configuração do sistema). Os gráficos se atualizam sem deslizar.

## Componentes

<img src="../assets/v1/ds-components-br.svg" width="100%" alt="Componentes do Vigil: símbolos do notch, o anel do servidor, a faixa do notch, botões e chips de status."/>

### Símbolos do notch

| Símbolo | Significa | Na faixa do notch hoje |
|---|---|---|
| Foto redonda do tipo da máquina, 18 px, com um anel de 1.2 px na cor do estado, seguida, 3 px depois, pela sua marca de estado | Um servidor | Sim; a foto fica esmaecida em 55 % quando sem contato |
| Marca de estado, caixa de 9 px: ponto cheio (7 px) | Tudo bem, em `idle` | Sim |
| Marca de estado: triângulo | Aviso, em `warn` | Sim |
| Marca de estado: losango, pulsando | Crítico, em `crit` | Sim |
| Marca de estado: ponto vazado (7 px, traço de 1.2 px) | Sem contato, em `idle` | Sim |
| Quadrado arredondado, 6 px | Um site publicado (resposta HTTP e certificado) | Previsto |
| Ponto pequeno, 3.6 px | Em manutenção, alertas silenciados | Previsto |
| Cadeado dourado + contagem regressiva (mono) | Um túnel aberto e o tempo restante | Previsto |
| Anel pequeno, 11 px, traço de 1.6 px | Disponibilidade da frota em 30 dias | Desenhado em `gold` com um valor fixo; ainda não recebe dados |

A **forma** do símbolo diz o que ele é e a sua **cor** diz como ele está (`idle`, `warn`, `crit`, `maint`), então um estado nunca é indicado só pela cor. A legenda ao passar o mouse repete cada símbolo com o nome e o estado em palavras. As marcas de estado seguem esta regra: cada estado tem a sua própria forma, além da cor (`StateMark` em `native/macos/NotchPanel.swift`; as mesmas formas são o `StatusDot` do app em `app/lib/widgets/rings.dart`, desenhado numa caixa 1.35 vez o seu tamanho, que também informa o estado em palavras aos leitores de tela). Se uma foto faltar no build, a marca de estado aparece sozinha. A faixa do macOS com essas marcas ainda não foi compilada; ela precisa de um Mac.

### Faixa do notch, legenda e gaveta

- **Faixa:** preto `notch`, prolongando o notch do hardware para os dois lados (110 px de cada lado) com cantos inferiores arredondados de 12 px; símbolos à esquerda, túneis e o anel da frota à direita. Em telas sem notch, o mesmo conteúdo numa cápsula preta, de 260 por 32 px, centralizada no topo. No Windows a cápsula está prevista; hoje há um ícone na bandeja.
- **Legenda (prevista):** desce ao passar o mouse; uma linha por símbolo (símbolo, nome em 700, "· estado" na cor do estado); rodapé "Clique para abrir · botão direito para Configurações".
- **Gaveta (prevista):** preto `notch`, borda `line` de 1 px, cantos inferiores de 28 px. Cabeçalho com o resumo da frota e a chave Completo / Leve; anéis; no modo Completo, indicadores e cards; barra de comandos; legenda dos anéis.

### Anel do servidor

<img src="../assets/v1/screen-ring-br.svg" width="100%" alt="A gaveta da frota com os anéis dos servidores (ilustração de conceito com dados de demonstração)."/>

- Três anéis concêntricos, de fora para dentro: **disco** (`ok` sálvia), **memória** (`ivory`), **CPU** (`gold`). Cada um começa às 12 horas e corre no sentido horário.
- Qualquer anel com **85 % ou mais fica `warn` âmbar**. Uma máquina crítica ou sem contato mostra um tratamento `crit` ou vazado na sua foto e no seu rótulo; os anéis continuam mostrando os últimos valores conhecidos.
- Trilho: `line` no app (as ilustrações da documentação o desenham em `line-strong` com 55 % de opacidade). Pontas arredondadas no arco do valor.
- Tamanhos no app (`ServerRings`): uma caixa quadrada, 132 px por padrão; traço de 4.5 % da caixa; cada anel 1.7 traços para dentro do anterior; a foto da máquina, recortada em círculo, com 56 % da largura da caixa. As ilustrações usam raio 46 com traço de 4.6 px para os anéis pequenos e raio 70 com 6 px para a máquina que precisa de atenção.
- A **foto da máquina** fica no centro. Embaixo do anel: nome (700), sistema (`text-2`), os três valores em mono, e o motivo de um aviso em `warn`.

### Fotos das máquinas

Cada máquina aparece com uma **foto do seu tipo**, o `server.hardware.kind` que o Keel informa: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, e `unknown` para qualquer outro. O Keel detecta o tipo e um administrador pode corrigi-lo no Keel; o Vigil não tem seletor próprio. As fotos ficam em `app/assets/servers/<kind>.jpg`, com 1200 px de largura, sem metadados, do Unsplash sob a Unsplash License (créditos em `app/assets/servers/CREDITS.md`). `vps`, `container` e `cloud` mostram um data center, já que a máquina real não pode ser vista.

- A foto é a mesma para todos os estados; o estado é dado pelo anel e pelo rótulo em volta dela.
- Ela é recortada em círculo dentro dos anéis e na faixa do notch, ou num retângulo com raio 14 nos outros lugares, e decodificada no tamanho em que é mostrada.
- Ao lado dela, uma linha identifica a máquina: o tipo e o provedor, ou o fabricante e o modelo ("VPS · Hetzner", "Mac mini · Macmini9,1").
- Se uma foto não puder ser carregada, uma forma na cor `line`, do mesmo tamanho, ocupa o lugar dela.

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

### Confirmação

Previsto: uma sheet embutida na gaveta ou uma bottom sheet no celular: o que vai acontecer ("Reiniciar nginx em prod-web-01?"), onde fica registrado ("Fica no log de auditoria do Keel"), e depois o pedido de biometria. Ações críticas acrescentam o código 2FA e, para reiniciar um servidor, digitar o nome dele. Hoje o app pede uma caixa de confirmação antes de desparear um servidor e antes das ações destrutivas da conta.

## Iconografia

Ícones de 16 px com traço de 1.6 px e pontas arredondadas, centralizados, em `gold` ou na cor do texto atual: QR, celular, notebook, escudo, cadeado, chave, grade, check, servidor, documento, olho. Nenhum ícone preenchido, exceto a marca X Delta Core.

## Escrita

- Frases curtas e simples. Diga o que aconteceu e o que fazer: "api-eu-01 · disco 86 %", não "Limite de uso de disco excedido".
- A frota numa frase: "Tudo bem, exceto api-eu-01 com o disco em 86 %."
- Diga onde uma ação fica registrada: "Fica no log de auditoria do Keel."
- Sem pontos de exclamação, sem emojis.

<a name="in-the-app-today"></a>
## No app hoje

A versão 0.1.0 segue exatamente os tokens de cor (`app/lib/theme.dart` e `native/macos/NotchPanel.swift` guardam os valores das tabelas acima). Estas partes deste documento ainda não estão construídas:

- o tema claro (o app é só escuro);
- as fontes Manrope, Fraunces e JetBrains Mono (o app usa a fonte da plataforma e `monospace`);
- a gaveta da frota, as abas e chaves, os chips de status, os blocos de indicadores e a sheet de confirmação;
- na faixa do notch: a legenda ao passar o mouse, os símbolos de site, manutenção e túnel, e dados reais para o anel da frota;
- a cápsula do Windows (o Windows tem um ícone na bandeja);
- o estado `maint`, que está definido mas ainda não aparece em lugar nenhum.

Correções de acessibilidade já no app: texto dos botões desativados em `text-2` (6.59:1 em vez de cerca de 3.2:1), o botão destrutivo do diálogo de despareamento em `crit`, e uma forma para cada estado (ponto, triângulo, losango, ponto vazado) na faixa do notch e nas marcas de estado do app, para que nenhum estado seja indicado só pela cor.

## Origem das imagens

Os quadros desta página e todas as imagens do README são gerados por `docs/assets/tools/build_docs_assets.py` a partir dos mesmos valores listados aqui (veja `docs/assets/tools/xdc_style.py`), em todos os idiomas da documentação. Quando um token muda, mude-o em `xdc_style.py`, em `app/lib/theme.dart` e em `native/macos/NotchPanel.swift` juntos.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
