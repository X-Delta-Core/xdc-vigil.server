<p align="right">
<a href="../architecture.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/architecture.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/architecture.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/architecture.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/architecture.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-architecture-pt.svg" width="100%" alt="XDC Vigil · Arquitetura — como é construído. Interface Flutter, núcleo Rust partilhado, camadas nativas e ameaças."/>

# Vigil · Arquitetura

Este documento descreve como o Vigil é construído e porquê. O que o Vigil tem de fazer está nos [requisitos de produto](prd.md); a linguagem visual está no [design system](design-system.md). O contrato de comunicação com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) é o [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (protocolo v1, em inglês) e é ele que faz fé: onde este documento e o contrato diferem, vale o contrato.

## Visão geral

<img src="../assets/v1/arch-overview-pt.svg" width="100%" alt="Arquitetura do Vigil: em cada dispositivo, camadas nativas alojam uma interface Flutter que chama um núcleo Rust partilhado (criptografia, emparelhamento, pedidos assinados, entrega) através do flutter_rust_bridge, com as chaves seladas pelo cofre de chaves da plataforma; no servidor, o módulo Vigil do XDC Keel responde aos pedidos assinados."/>

Três camadas em cada dispositivo:

1. **Uma interface Flutter (Dart)** desenha cada ecrã uma só vez para todas as plataformas. Hoje (0.2.0) tem, no telemóvel, três separadores (Frota, Alertas, Definições) com a lista de servidores, os anéis e as fotografias das máquinas, a página do servidor, o leitor de QR code e o assistente de emparelhamento, **Computadores** (a ligação aos computadores do utilizador), o bloqueio da app e a faixa de atualização. O computador tem o ecrã **Adicionar com código** e a página **Ligar telemóvel**, e desenha a faixa do notch, a legenda ao passar o rato e a gaveta da frota, com a página do servidor, a Análise, as Definições e o emparelhamento lá dentro. A app não tem conta online.
2. **Um núcleo Rust partilhado, `vigil-core`,** tem tudo o que decide se o Vigil confia num servidor ou numa atualização: leitura do QR code, a transcrição e o código do emparelhamento, a verificação da assinatura do Keel, as chaves do dispositivo, os pedidos assinados, a entrega telemóvel-computador e as mensagens da ligação, a verificação das atualizações e o cliente HTTP. A interface chama-o através do **flutter_rust_bridge**. A interface nunca toma uma decisão de confiança.
3. **Camadas nativas finas** fazem o que o Flutter não consegue: fazer com que a única janela da app no computador se comporte como a faixa do notch (sem moldura, sempre visível, a deixar passar os cliques fora do que está desenhado), os ícones na área de notificação e na barra de menus, o atalho global e o arranque com o sistema. No Windows são `native/windows/`, ligado ao runner; no macOS, `app/macos/Runner/MainFlutterWindow.swift`. O cofre de chaves é acedido através do plugin `flutter_secure_storage`; o pedido de biometria do bloqueio da app no telemóvel passa pelo plugin `local_auth` (confirmar cada ação com biometria está previsto).

No servidor, o **módulo Vigil do XDC Keel** responde ao emparelhamento e à API de dispositivos em `/api/vigil/`, mantém a lista de dispositivos e os seus papéis, verifica cada assinatura e escreve o registo de auditoria. No protocolo v1, o dispositivo fala diretamente com o URL do painel, **só através de uma rede privada** (vê Rede privada); ainda não há relay nem push.

## Organização do repositório

| Caminho | O que é |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Módulos: `qr` (leitura estrita de `vigil://pair`), `pairing` (transcrição, código de 6 dígitos, pedido e estado), `keys` (chaves Ed25519 do dispositivo e do Keel), `signing` (mensagem do pedido assinado), `nonce` (nonces de uso único), `time` (relógio e desvio), `client` (cliente do Keel sobre um trait `Transport`), `handoff` (entrega telemóvel-computador e mensagens da ligação), `update` (manifesto de atualização assinado), `model` (tipos da API, incluindo `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, que verifica o núcleo contra `vectors/vigil-v1.json` e `update-v1.json`, os vetores de verificação cruzada partilhados com o Keel. `vectors/account-v1.json` é um resto da conta retirada. Os testes unitários vivem junto ao código em `core/src` |
| `app/` | A app Flutter (Dart); `app/lib/sync/device_link.dart` é a ligação telemóvel-computador; `app/lib/widgets/device_lock.dart` é o bloqueio da app (telemóveis); `app/lib/update/` é o atualizador; `app/assets/servers/` tem as fotografias das máquinas e os respetivos créditos |
| `app/rust/` | `vigil_bridge`, o crate do flutter_rust_bridge: invólucros finos, todas as verificações ficam no `vigil-core` |
| `app/rust_builder/` | Cargokit, gerado pelo flutter_rust_bridge 2.11.1: compila o crate Rust dentro da compilação Flutter de cada plataforma |
| `app/lib/desktop/` | A superfície de desktop em Flutter: a faixa, a legenda ao passar o rato, a gaveta da frota, a página do servidor e as folhas |
| `native/` | Windows: a janela do notch e o ícone na área de notificação (`native/windows/`, compilados em `app/windows/runner`). `native/macos/NotchPanel.swift` é um protótipo anterior guardado como referência; a janela do macOS é `app/macos/Runner/MainFlutterWindow.swift` |
| `tools/` | `vigil_ref.py`, uma implementação de referência independente do protocolo em Python; `gen_vectors.py` e `gen_update_vector.py`, que produzem os vetores de verificação cruzada (`gen_account_vectors.py` é um resto da conta retirada); `server_photos.py`, que prepara as fotografias das máquinas; `app_icons.py`, que desenha os ícones da app |
| `scripts/` | `sign.py` (assinaturas dos ficheiros), `release.py` (chave de lançamento, manifesto de atualização) e os scripts de codegen |
| `.github/` | `workflows/`: núcleo Rust, app Flutter (testes e compilações de depuração para Windows, Android, iOS e macOS), assinaturas dos ficheiros e vetores de verificação cruzada, e o workflow de lançamento (uma tag `vX.Y.Z` publica a versão assinada; cada push para o `main` que toque em `app/`, `core/` ou nos workflows publica uma versão de protótipo automática) |

### Porquê Flutter e um núcleo Rust

- **Uma só interface** para macOS, Windows, Android e iOS mantém as quatro apps iguais em comportamento e aspeto, o que importa num produto cuja promessa principal é "a mesma vista em todo o lado".
- **Um só núcleo de segurança.** A lógica de confiança escrita uma vez, numa linguagem com segurança de memória e sem `unsafe`, testada uma vez, e verificada contra uma implementação independente. Quatro implementações separadas do protocolo de emparelhamento seriam quatro oportunidades de errar.
- **Nativo onde conta.** A faixa tem de ficar exatamente sobre a zona da câmara, acima da barra de menus, deixar passar os cliques em todo o resto e ter um atalho global. O desenho é Flutter; o comportamento da janela é AppKit no macOS e Win32 no Windows.

## Camadas do computador

No computador, o Vigil **não tem uma janela normal**. A única janela da app é a faixa do notch no topo do ecrã, ao centro, sempre visível: no notch da câmara dos Macs que o têm, uma cápsula flutuante no Windows e nos Macs sem notch. O Flutter desenha a faixa, a legenda, a gaveta, a página do servidor e as folhas (`app/lib/desktop/`); o código de plataforma faz a janela comportar-se assim. O emparelhamento, a ligação ao telemóvel, as definições e a análise abrem todos dentro da gaveta. Não há compilação para Linux no computador (o atualizador tem um caminho de código para Linux, mas nenhum é oferecido).

### Windows

- **Janela** (`native/windows/vigil_notch_window.*`, criada por `app/windows/runner`): uma janela de ferramenta `WS_POPUP` sem moldura, `WS_EX_TOPMOST`, sem botão na barra de tarefas, no topo do ecrã principal, ao centro. O Flutter envia as formas que desenha no canal `xdc.vigil/window`; a região da janela é definida como a união delas, por isso só a cápsula, a legenda ou a gaveta ficam visíveis e clicáveis, e todos os outros cliques chegam às apps por baixo. Os cantos são suavizados com a transparência do DWM.
- **Atalho:** `RegisterHotKey` para Ctrl+Alt+V; abre a gaveta com o cursor no campo de pesquisa.
- **Iniciar com o Windows:** opcional, a partir de Definições, desligado por predefinição; um valor na chave `Run` do utilizador (HKCU). O instalador nunca o liga.
- **Ícone na área de notificação** (`native/windows/vigil_tray.*`): um clique abre a gaveta; o menu do clique direito tem Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições e Sair do Vigil. A dica é a frase da frota; quando começa um alerta crítico, uma notificação genérica ("Alerta num servidor") sem nome de servidor nem detalhe.
- **Estado:** compilado, a funcionar e testado no Windows (o CI compila em `windows-2022`). O instalador é `Vigil-Setup-x64.exe`, o instalador próprio do Vigil, por utilizador, sem permissões de administrador.

### macOS

- **Janela** (`app/macos/Runner/MainFlutterWindow.swift`): a própria janela do Flutter, sem moldura e transparente, um nível acima da barra de estado, em todos os Spaces e nos espaços de ecrã inteiro, sem ícone na Dock (`LSUIElement`). Mede o notch físico (`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` e a margem segura superior), e o Flutter desenha a faixa à volta dele; sem notch desenha a cápsula. Os cliques fora das formas desenhadas passam para baixo (`ignoresMouseEvents` segue o ponteiro).
- **Atalho:** ⌃⌥V através de `RegisterEventHotKey` do Carbon.
- **Arrancar ao iniciar sessão:** "Abrir o Vigil ao iniciar sessão", opcional, através de `SMAppService` (macOS 13 ou mais recente).
- **Item na barra de menus:** o símbolo do Vigil; o seu menu tem os mesmos itens que o da área de notificação do Windows.
- **Estado:** escrito; o CI compila-o em runners macOS do GitHub (e o workflow de lançamento produz o DMG), mas nunca foi executado nem testado num Mac real. `native/macos/NotchPanel.swift` é o protótipo autónomo anterior, já não usado.

### Android e iOS

A app Flutter é a app inteira. O Android é uma app, com APKs de depuração e de lançamento compilados; falta ainda um teste num telemóvel Android físico. O iOS vem depois: compila sem assinatura no CI, ainda sem distribuição, e precisa da versão 15.5 ou mais recente (exigida pelo leitor de QR code). No Android, `FLAG_SECURE` é aplicado a toda a janela da app, por isso nenhum ecrã pode ser capturado nem mostrado no seletor de apps, e as cópias de segurança estão desativadas. O bloqueio da app no telemóvel (PIN e biometria opcional através do `local_auth`, a bloquear quando a app passa para segundo plano) está implementado em `app/lib/widgets/device_lock.dart`. Previsto: confirmação biométrica de cada ação e widgets só de leitura no ecrã principal.

## Emparelhamento e delegação

```
 Keel (server)                                   Phone (vigil-core)
 ─────────────                                   ──────────────────
 admin: password + 2FA, role
 POST /api/vigil/pair/offer
 QR  vigil://pair?v=1&u&t&k    ───────────────►  parse QR strictly, pin k (Keel key)
                                                 generate Ed25519 device key
                               ◄───────────────  POST {u}/api/vigil/pair/claim
                                                 {v, token, device_key, name, platform, nonce}
 mark token used
 transcript = SHA-256("XDC-VIGIL-PAIR-v1" ‖ t ‖ k ‖ device_key ‖ nonce)
 sas = first 4 bytes mod 1 000 000
 {request, sas, keel_sig}      ───────────────►  recompute transcript and sas
                                                 verify keel_sig with k (strict), else abort
 admin compares sas, Approve                     show sas
                               ◄───────────────  POST pair/status (signed), every 2 s, up to 5 min
 {state: approved, device, server, role} ─────►  store binding: u, k, device id, role
```

Detalhes que o núcleo impõe (também listados nas notas de interoperabilidade partilhadas com o Keel):

- base64url sem padding nos dois sentidos; o padding e qualquer outra entrada não canónica são rejeitados.
- A transcrição usa os bytes em bruto já descodificados (16 + 32 + 32 + 16), com o rótulo ASCII e sem separador.
- O `sas` do Keel tem de ser igual ao recalculado (comparação em tempo constante) e a `keel_sig` é verificada com verificação Ed25519 estrita; as chaves fracas são rejeitadas.
- O leitor de QR code aceita cada parâmetro exatamente uma vez, nada desconhecido, comprimentos exatos, e um URL do painel sem credenciais, query nem fragmento. O URL tem de ser `https`, exceto numa rede privada: `http` simples é aceite para endereços IP privados (RFC 1918, link-local, `100.64.0.0/10`, `fc00::/7`) e para nomes `.local`, `.lan`, `.internal` e `.home.arpa`, e a app mostra um aviso. O loopback só é aceite em compilações de depuração.
- Cada pedido seguinte vai para o `u` do QR code. O `server.url` devolvido na aprovação é guardado só para mostrar.
- O `role` aprovado tem de ser `operator` ou `admin`; qualquer outro é recusado.

**Delegação ao computador (a ligação direta telemóvel-computador).** Não há conta nem relay: o computador escuta permanentemente na porta TCP 47390 (as nove seguintes se estiver ocupada) enquanto o Vigil corre, e mostra uma vez `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<lista de host:porta Tailscale>&s=<secret>` (`n` e `h` codificados em base64url; os códigos novos anunciam endereços Tailscale, os antigos mantêm os endereços que anunciaram). O telemóvel lê-o uma vez e guarda-o no cofre de chaves do sistema. Sempre que tem um emparelhamento de Administrador que falta ao computador e o computador está alcançável, chama `POST /api/vigil/v1/devices` nesse servidor (papel de administrador) e guarda a concessão assinada do Keel até ser entregue. Depois envia um pacote selado ao computador: ChaCha20-Poly1305 com uma chave derivada por HKDF-SHA256 a partir do segredo `s` (info `XDC-VIGIL-HANDOFF-v1` seguida da chave do computador) e a chave do computador como dados associados. Só quem viu o ecrã do computador conhece `s`, por isso a rede não consegue ler nem forjar o pacote. Cada servidor no pacote leva `keel_sig`, a assinatura Ed25519 do Keel sobre `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. O telemóvel verifica-a com a sua própria chave fixada antes de enviar, e o computador volta a verificá-la ao abrir, por isso nem a rede nem uma app de telemóvel adulterada conseguem apontar o computador para outro servidor. O computador guarda as ligações e depois faz o seu primeiro pedido assinado (`GET /api/vigil/v1/summary`) a cada servidor; uma resposta confirma que o Keel aceitou a sua chave. O Keel aceita no máximo 5 computadores por telemóvel, e os emparelhamentos de operador não podem ser partilhados. É a secção 6.1 do contrato de emparelhamento. A sincronização corre depois de cada emparelhamento, quando a app volta ao primeiro plano e a cada 2 minutos enquanto está aberta. Cada sincronização leva também *mensagens da ligação* seladas (`XDC-VIGIL-LINK-MSG-v1`, com uma chave e um sentido separados dos do pacote, no máximo 16 KiB): o telemóvel lista os servidores removidos no telemóvel, que o computador revoga no Keel e esquece (só os servidores que vieram de um telemóvel), e o computador responde com a lista que tem, para o telemóvel mostrar o que lá está de facto («Removido no computador»). No Windows, a página da ligação oferece **Permitir na firewall**: um pedido de administrador acrescenta uma regra de entrada para o `vigil.exe`, TCP 47390-47399, só para origens privadas e Tailscale. O telemóvel e o computador têm de se alcançar na mesma rede Tailscale.

**Computador por código («Adicionar com código», secção 1.1 do contrato).** Para um computador sem telemóvel, o administrador cria no Keel uma oferta para computador: válida durante 300 segundos, de uso único, sem imagem QR, só o mesmo texto `vigil://pair?v=1&u&t&k`. A app do computador (macOS, Windows, Linux) aceita só esse texto, lê-o com o mesmo leitor estrito, fixa `k` e faz o pedido com a plataforma `windows`, `macos` ou `linux`; o Keel recusa uma plataforma de computador numa oferta para telemóvel e vice-versa. A transcrição, a `keel_sig`, o código de 6 dígitos e a aprovação são os mesmos que para um telemóvel. A app apaga o código colado depois do pedido. Um computador emparelhado assim não pode delegar (`POST /api/vigil/v1/devices` continua só para telemóveis).

## Conta Vigil

**Estado: não está na app.** A conta opcional foi retirada da app e do núcleo Rust na 0.2.0 (a ligação direta telemóvel-computador acima substituiu-a): nada na 0.2.0 inicia sessão, sincroniza ou chama o servidor de contas, e o núcleo já não tem os módulos `account`, `vault` e `link`. Resta o módulo do lado do servidor na xdc-api e a especificação em [account.md](account.md), mantidos para um possível regresso. O resto desta secção descreve esse desenho, não a app.

A conta está descrita por completo em [account.md](account.md). Em resumo:

- **Servidor:** o módulo `vigil` da xdc-api em `https://api.xdeltacore.com/api/vigil` (uma compilação de depuração pode apontar para outro sítio com `--dart-define=VIGIL_ACCOUNT_URL=...`; HTTP simples só para loopback).
- **Início de sessão:** Google no navegador do sistema com PKCE e um redirecionamento loopback de uso único, ou a conta X Delta Core (e-mail, password, código de verificação em dois passos quando está ativo). Nenhum outro fornecedor.
- **Chaves:** cada dispositivo acrescenta uma chave de conta Ed25519 e uma chave de caixa X25519, separadas da sua chave do Keel, para que o servidor de contas não consiga ligar um dispositivo aos seus servidores Keel. Cada pedido à conta é assinado (`XDC-VIGIL-ACCOUNT-v1`), sem bearer token.
- **Cofre:** a lista de servidores (id, nome, URL, chave do Keel, tipo de máquina, que dispositivos da conta a têm e quais são Administrador) é cifrada com ChaCha20-Poly1305 com uma chave do cofre que só os dispositivos têm, embrulhada para cada dispositivo de confiança e assinada pelo dispositivo que a embrulhou. A app recusa uma versão ou época inferior à mais alta que já viu. As chaves de dispositivo do Keel, os ids de dispositivo e os papéis nunca estão no cofre.
- **Adicionar um dispositivo:** compromisso e depois revelação (commit-then-reveal); os dois ecrãs mostram um código de 6 dígitos; o utilizador aprova num dispositivo de confiança.
- **Entrega automática:** um telemóvel, depois de cada sincronização (pelo menos a cada minuto enquanto está aberto), delega cada servidor onde é Administrador a cada computador da conta que ainda não o tem, e sela o pacote para a chave de caixa desse computador através da caixa de correio da conta. O computador verifica cada `keel_sig` como no contrato 6.1. Os servidores onde o telemóvel é só Operador aparecem no computador como «abrir no telemóvel para autorizar».

## Pedidos assinados

<img src="../assets/v1/arch-request-pt.svg" width="100%" alt="Pedido assinado: a mensagem XDC-VIGIL-REQ-v1, método, caminho, hora, nonce e o SHA-256 do corpo, assinada com a chave Ed25519 do dispositivo e enviada em quatro cabeçalhos X-Vigil."/>

Cada chamada em `/api/vigil/v1/` (e `pair/status`) leva quatro cabeçalhos:

| Cabeçalho | Valor |
|---|---|
| `X-Vigil-Device` | Id do dispositivo (para `pair/status`: a chave pública do dispositivo, base64url) |
| `X-Vigil-Time` | Segundos Unix, em decimal |
| `X-Vigil-Nonce` | 16 bytes aleatórios, base64url, nunca reutilizados |
| `X-Vigil-Signature` | Assinatura Ed25519, base64url |

A mensagem assinada é:

```
"XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

- `PATH` é o caminho realmente pedido, incluindo qualquer prefixo do URL do painel no QR code, mais `?query` quando existe. Um corpo vazio dá o SHA-256 de zero bytes.
- O Keel recusa um pedido cujo relógio difere mais de **60 s**, cujo nonce foi visto nos últimos **10 minutos**, de um dispositivo revogado, ou com uma assinatura inválida, e regista a falha.
- **Relógio.** O núcleo mantém um desvio aprendido a partir do cabeçalho `Date` do servidor, aplicado só quando o relógio local está claramente errado (mais de 20 s) e nunca em mais de um dia. Um `Date` forjado só pode fazer falhar os pedidos do próprio dispositivo; não consegue levar o Keel a aceitar nada.
- **Os nonces** vêm do gerador aleatório do sistema operativo, e uma proteção por processo recusa emitir o mesmo nonce duas vezes, por isso um gerador avariado falha de forma fechada em vez de produzir pedidos que se possam repetir.

### Rede privada

Secção 1.2 do contrato: o Vigil e o Keel só falam através de uma rede privada que o servidor, o telemóvel e o computador partilham. Recomenda-se o Tailscale; o NetBird, o ZeroTier, a rede local ou outra VPN (WireGuard, Headscale) também funcionam.

- **O Keel** configura-a em **Definições → Vigil → Rede privada da aplicação**. Com o Tailscale, instala o Tailscale com o script oficial, junta-se à tailnet com uma chave de autenticação (passada num ficheiro legível só pelo seu dono, nunca na linha de comandos) e ativa o HTTPS dentro da tailnet (Tailscale Serve); o instalador do servidor faz o mesmo quando recebe uma chave.
- **O endereço no código** (`u`) é sempre o endereço privado do servidor: `https://<host>.<tailnet>.ts.net` com o Tailscale Serve, caso contrário `http://<100.x>:8095` ou um IP privado. O Keel recusa criar uma oferta enquanto a rede privada não estiver pronta, e recusa um `u` fora das gamas privadas.
- **O Keel impõe-no:** cada rota de dispositivo do Vigil (`/api/vigil/pair/claim`, `/pair/status`, `/v1/*`, `/open/*`) responde `403` com `"private_network_required": true` a não ser que o endereço do cliente esteja dentro de `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10` ou `fc00::/7` para a rede escolhida. Um pedido corretamente assinado vindo da internet pública continua a ser recusado.
- **A app** classifica cada endereço de painel (`core/src/qr.rs`, `network_kind`): Tailscale (`*.ts.net`, `100.64.0.0/10`, `fd7a:115c:a1e0::/48`), outra rede privada, ou pública. Antes de ler ou colar um código mostra uma pequena lista de verificação. Quando um servidor numa rede privada não pode ser alcançado, a lista de servidores e a página do servidor dizem «Fora da rede privada» e oferecem abrir o Tailscale, ou a sua página de transferência quando não está instalado. A app não recusa sozinha um endereço `https`; a regra da rede privada é imposta pelo Keel.
- **Abrir Keel** (0.2.0, precisa do Keel 0.9.2 ou mais recente) abre o painel só pelo túnel do próprio servidor, nunca no endereço privado: o núcleo lê primeiro `GET /v1/tunnel` e recusa antes de pedir uma ligação; um dispositivo administrador abre o túnel de 15 minutos (o `POST` responde `starting`, consultado a cada 2 s até 90 s) e abre depois a ligação de uso único no navegador do sistema. Um dispositivo operador não consegue abrir túneis e é informado disso. O início de sessão e a verificação em dois passos do Keel continuam a aplicar-se.
- **Verificação.** O Vigil verifica a ligação privada em separado da telemetria e esconde os dados de um servidor quando a verificação falha.

### Transporte

Através da rede privada: HTTPS quando está disponível (Tailscale Serve), HTTP simples só para endereços de rede privada como descrito acima (loopback só em compilações de depuração). Os certificados são validados pelo rustls contra o seu conjunto de raízes WebPKI (Mozilla) incluído, não contra o arquivo do sistema operativo. **Nenhum redirecionamento seguido**, respostas limitadas a 1 MiB. Sem a feature `net`, o núcleo compila como lógica pura e os testes correm sobre um transporte simulado.

### API de dispositivos usada (v1)

| Chamada | Papel | Usada para |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Anéis, símbolos do notch, página do servidor |
| `GET /api/vigil/v1/alerts` | operator | Lista de alertas e cores do notch |
| `POST /api/vigil/v1/dashboard` | operator | **Abrir Keel**: ligação de início de sessão de uso único, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | Estado e endereço do túnel |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Túnel temporário de acesso ao Keel, `{"minutes": 5..120}` (o Vigil pede 15) |
| `POST /api/vigil/v1/devices` | admin | Delegar um computador (a ligação telemóvel-computador) |
| `DELETE /api/vigil/v1/devices/self` | qualquer | Desemparelhar |

<a name="keys-and-keystores"></a>
## Chaves e cofres de chaves

Cada dispositivo tem uma chave de identidade Ed25519. O protocolo v1 exige Ed25519, e nem todos os cofres de chaves de hardware conseguem guardar uma chave Ed25519 diretamente (o Secure Enclave só assina com P-256; o Android Keystore só suporta Ed25519 em dispositivos recentes). Por isso:

- A **semente Ed25519 de 32 bytes é gerada pelo `vigil-core`** a partir do gerador aleatório do sistema operativo.
- É **selada pelo cofre de chaves da plataforma** e guardada só nessa forma selada (o `SecureStore` da app, por cima do `flutter_secure_storage`).
- É lida imediatamente antes de uma chamada ao núcleo, usada lá para assinar, e **apagada da memória (zeroize) no núcleo quando a chamada termina**. Nunca é registada, enviada nem escrita em claro.

| Plataforma | Hoje (0.2.0) | Objetivo antes da 1.0 |
|---|---|---|
| macOS, iOS | Item do Keychain, *só neste dispositivo*: nunca sincronizado com o iCloud, nunca restaurado noutro dispositivo | Também protegido por controlo de acesso apoiado no Secure Enclave (biometria ou código do dispositivo) |
| Android | Cifrada com uma chave AES do Android Keystore (preferências partilhadas cifradas do `flutter_secure_storage`; apoiada em hardware quando o dispositivo o oferece) | Exige também autenticação do utilizador na chave do Keystore, e pede StrongBox quando disponível |
| Windows | DPAPI, ligada ao utilizador com sessão iniciada | Também por trás do Windows Hello |

"A chave privada nunca sai do dispositivo" é estritamente verdade: a semente só existe em claro na memória, por pouco tempo, no dispositivo. "Nunca exportada do hardware" é verdade para a chave de selagem, não para a própria semente Ed25519. A semente passa pela camada Dart no caminho do cofre de chaves para o núcleo; mantê-la só dentro de código nativo e Rust é um passo de reforço a dar antes do lançamento. Se o protocolo v2 permitir chaves de dispositivo P-256, o Secure Enclave e o StrongBox podem guardar diretamente a chave de assinatura.

A própria chave de identidade do Keel (Ed25519) é fixada a partir do QR code e guardada junto à ligação ao servidor.

## Dados no dispositivo

| Guardado hoje (cifrado em repouso) | Nunca guardado |
|---|---|
| Ligações aos servidores: URL do painel, chave do Keel fixada, id do dispositivo, papel, nome do servidor, o hardware da máquina tal como o Keel o indica (`kind`, fabricante, modelo, fornecedor) | Passwords e códigos 2FA |
| Os computadores ligados a partir de um telemóvel (a sua chave, endereços Tailscale e segredo), e num computador os servidores recebidos de um telemóvel | Qualquer credencial da Google ou da conta (não há conta na app) |
| A semente selada do dispositivo e a chave pública do dispositivo | Cookies de sessão do Keel ou ligações ao painel depois de usadas |
| | Conteúdo de ficheiros, variáveis de ambiente, credenciais de bases de dados |

As fotografias das máquinas fazem parte da app (uma por `kind`); nenhuma fotografia das máquinas do próprio utilizador é tirada ou guardada. Previsto, e cifrado no dispositivo da mesma forma: preferências, uma cache de métricas recentes para mostrar algo sem rede, e o histórico da frota para a janela de análise. Nada é enviado para a X Delta Core: a app não tem conta nem relay, e os dados dos servidores vão só entre os dispositivos do utilizador e os seus servidores. (O desenho da conta em [account.md](account.md) enviaria só chaves públicas, nomes e plataformas dos dispositivos, o cofre cifrado e mensagens cifradas da caixa de correio.)

## Modelo de ameaças

**Ativos:** a chave do dispositivo (pode agir sobre servidores), as ligações aos servidores, as métricas e o histórico de acessos, e acima de tudo os próprios servidores.

**Rede:** o Keel só responde ao Vigil através da rede privada, por isso um atacante na internet pública não consegue sequer chegar à API de dispositivos, mesmo com uma chave de dispositivo roubada.

**Âncoras de confiança:** uma pessoa com sessão iniciada no Keel como administrador, o código mostrado no Keel (QR code ou texto colado), a chave de identidade do Keel, o cofre de chaves do dispositivo, e a chave de lançamento da X Delta Core para as atualizações. O servidor da conta Vigil **não** é uma âncora de confiança para o acesso aos servidores.

| Ameaça | Mitigação |
|---|---|
| Alguém adiciona um servidor que não controla, ou adiciona um dispositivo ao servidor de outra pessoa | Só lendo o QR code do próprio Keel; password e 2FA no Keel; aprovação humana depois de comparar um código de 6 dígitos; nenhum caminho manual |
| Um QR code fotografado ou divulgado é usado mais tarde | Uso único, válido 120 s; o token é marcado como usado no primeiro pedido, aconteça o que acontecer depois; um pedido não aprovado expira ao fim de 5 min |
| Intermediário durante o emparelhamento (Wi-Fi falso, proxy que interceta TLS) | A chave do Keel é fixada a partir do QR code antes de qualquer tráfego; a resposta ao pedido tem de ser assinada por essa chave sobre a transcrição; o código de 6 dígitos liga os dois ecrãs à mesma troca |
| Repetição de um pedido capturado | Nonce de uso único, janela de tempo de 60 s, assinatura sobre método, caminho, hora, nonce e corpo |
| Um bearer token roubado | Não existem: cada pedido é assinado por uma chave que fica no dispositivo |
| Dispositivo perdido ou roubado | Chave selada pelo cofre de chaves; revogação no Keel, com efeito imediato; revogar um telemóvel revoga os computadores que ele delegou. Nos telemóveis a app fica atrás de um PIN e de biometria opcional (bloqueio da app); o computador não tem bloqueio da app |
| Uma app ou processo malicioso a ler a chave | Semente selada pelo cofre de chaves e presente em claro só durante uma chamada de assinatura; núcleo Rust sem `unsafe`; zeroização |
| Pacote de delegação lido ou forjado na rede local | AEAD com uma chave derivada de um segredo mostrado só no ecrã do computador, ligada à chave do computador |
| Um atacante na internet pública (varrimento, uma chave de dispositivo roubada ou um pedido repetido) | As rotas do Vigil no Keel só respondem a gamas de endereços privados (`403 private_network_required` caso contrário); o painel não abre nenhuma porta para o Vigil na internet; o atacante teria primeiro de entrar na tailnet ou na rede do utilizador |
| Um dispositivo na rede privada que não está emparelhado | Continua a precisar de um código do Keel, da password e do 2FA do Keel e da aprovação do administrador; cada pedido continua assinado |
| Um código de computador colado é divulgado (chat, e-mail, captura de ecrã) | Uso único, válido 5 minutos; ninguém entra sem o administrador aprovar o código de 6 dígitos no Keel; a app apaga-o depois do pedido |
| Um servidor de contas comprometido ou malicioso (só desenho; a app não tem conta na 0.2.0) | Vê só texto cifrado e chaves públicas; não consegue ler o cofre, acrescentar um dispositivo seu sem uma pessoa comparar 6 dígitos em dois ecrãs (commit-then-reveal), repetir um cofre mais antigo (versão e época verificadas), nem dar a nenhum dispositivo acesso a um servidor. Pode recusar o serviço ou apagar o cofre |
| Alguém inicia sessão na conta Vigil do utilizador (só desenho) | O seu dispositivo fica pendente e não vê nada até um dispositivo de confiança o aprovar depois de comparar o código de 6 dígitos; mesmo então não tem acesso a servidores sem o Keel |
| Alguém na rede privada envia dados à porta de ligação do computador (47390) | O pacote é selado com o segredo mostrado só no ecrã do computador e cada `keel_sig` é verificada ao abrir; sem o segredo nada é aceite. No Windows, a regra da firewall cobre só origens privadas e Tailscale |
| Uma app adulterada ou recompilada | Ficheiros de código assinados (`XDC-SIG`, verificados no CI); compilações de lançamento Android assinadas com uma chave fixa. O workflow de lançamento também pode assinar os ficheiros Windows (Authenticode) e assinar e notarizar a app macOS (Developer ID) quando esses certificados forem adicionados; hoje os instaladores não têm assinatura de código (sem certificado nem conta Apple Developer), por isso o SmartScreen e o Gatekeeper avisam na primeira instalação |
| Uma atualização maliciosa ou repetida (descarga, mirror ou rede comprometidos) | Manifesto assinado com a chave de lançamento fixada na app, com um rótulo de domínio próprio; só uma versão estritamente mais recente; descargas só a partir dos URLs das GitHub Releases deste repositório; tamanho e SHA-256 de cada ficheiro verificados contra o manifesto assinado, outra vez imediatamente antes de instalar; o instalador do Android verifica também a chave de assinatura do APK |
| Uma ação executada por engano | Executada pelo Keel e registada no seu registo de auditoria; só um dispositivo de administrador pode abrir um túnel. Previsto: confirmação biométrica de cada ação (2FA para ações críticas). Hoje as ações pedem um diálogo de confirmação simples |

**Fora do âmbito da v1, com plano:**
- *Autenticidade das respostas além do TLS.* A v1 assina só os pedidos; as respostas (resumo, ligação ao painel, endereço do túnel) dependem do TLS e dos seus certificados raiz, e um painel em HTTP simples numa rede privada nem isso tem. Uma autoridade de certificação comprometida poderia forjar uma resposta, mas não agir como o dispositivo. Proposto para a v2: o Keel assina as respostas com a sua chave de identidade.
- *Painéis com certificado autoassinado.* Só com a confiança da plataforma, um painel com um certificado autoassinado não pode ser alcançado. Opção para a v2: um hash da chave TLS no QR code.
- *Um dispositivo totalmente comprometido.* Malware com os privilégios do utilizador no momento de uma chamada de assinatura pode agir como esse dispositivo até ele ser revogado. A autenticação do utilizador no cofre de chaves e as sessões curtas limitam essa janela.

## Integridade do código, atualizações e versões

- **Assinaturas dos ficheiros.** Cada ficheiro de código leva no cabeçalho uma linha `XDC-SIG` que identifica a X Delta Core como autora, o mesmo esquema que o XDC Keel usa. `python scripts/sign.py` acrescenta-a ou corrige-a; `python scripts/sign.py --check` falha se algum ficheiro não a tiver, e corre no CI em cada pull request. Um pull request com um ficheiro não assinado não passa.
- **Vetores de verificação cruzada.** O CI corre os testes do núcleo, `python tools/gen_vectors.py --check` e `python tools/gen_update_vector.py --check`, para que os vetores no repositório coincidam sempre com a implementação de referência e com `scripts/release.py`, e o Keel pode carregar o mesmo ficheiro nos seus próprios testes. O workflow do Flutter corre `flutter analyze`, os testes da app e compilações de depuração para Windows, Android, iOS (sem assinatura) e macOS.
- **Revisão.** Só o autor faz merge para `main`; cada pull request espera pela revisão do autor.
- **Versões.** Enviar uma tag `vX.Y.Z` (igual à versão em `app/pubspec.yaml` e `app/lib/version.dart`) corre o workflow de lançamento: compila os ficheiros de primeira instalação (`Vigil-Setup-x64.exe`, um instalador Inno Setup por utilizador; `Vigil-macOS.dmg`; `vigil-android.apk`) e os arquivos de atualização (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), assina o manifesto de atualização com a chave de lançamento, verifica essa assinatura contra uma chave fixada na app e publica a GitHub Release. Os nomes dos ficheiros são estáveis, por isso `releases/latest/download/<nome>` aponta sempre para a versão mais recente; o XDC Keel liga para eles. Recusa-se a começar enquanto não houver nenhuma chave de lançamento fixada; há uma fixada desde 2026-12-08 (`RELEASE_KEYS` em `core/src/update.rs`). A assinatura de código Windows e macOS (e a notarização macOS) só corre quando os certificados estão definidos como segredos; até lá, o SmartScreen do Windows e o Gatekeeper do macOS avisam na primeira abertura. Cada push para o `main` que toque em `app/`, `core/` ou nos workflows publica também uma versão de **protótipo** automática, `v<versão>-proto.<número da execução>`, com instaladores sem assinatura para Windows, macOS e Android; as cinco mais recentes são mantidas. As tags que existem são `v0.1.5` e `v0.2.0` (além das tags de protótipo); a página das GitHub Releases mostra o que está de facto disponível. A própria chave de lançamento está descrita em [SECURITY.md](SECURITY.md#release-key).

<a name="updates"></a>
### Atualizações

Cada GitHub Release traz `vigil-update.json` (id da app, versão e, para cada ficheiro de plataforma, o nome do ficheiro, o tamanho e o SHA-256, mais uma ligação opcional para a App Store ou o TestFlight) e `vigil-update.json.sig`, uma assinatura Ed25519 sobre `XDC-VIGIL-UPDATE-v1\n` seguido dos bytes do manifesto. O núcleo (`core/src/update.rs`) só aceita uma atualização se, por esta ordem:

1. a assinatura for válida para uma chave de lançamento fixada em `RELEASE_KEYS` (enquanto essa lista estiver vazia, todas as atualizações são recusadas);
2. o manifesto indicar esta app e uma versão estritamente mais recente do que a que está a correr (sem downgrade);
3. listar um ficheiro para esta plataforma;
4. o ficheiro descarregado, obtido só a partir do URL de descarga das versões deste repositório e nunca maior do que o anunciado, tiver exatamente o tamanho e o SHA-256 do manifesto.

O manifesto e a assinatura são verificados outra vez a partir dos bytes em bruto imediatamente antes de instalar.

A app verifica ao arrancar, discretamente, a cada 6 horas enquanto está aberta e (nos telemóveis) quando volta ao primeiro plano, e mostra uma faixa quando existe uma versão mais recente; instalar é uma escolha do utilizador, ou automática onde a plataforma se pode atualizar sozinha e o utilizador a ligou. Depois:

| Plataforma | Como a atualização é instalada |
|---|---|
| Windows, Linux | Um pequeno script espera que o Vigil feche, guarda a pasta atual como `<folder>.previous`, coloca a nova versão no lugar e arranca-a. Se a nova versão não escrever o seu marcador de arranque em 60 s, o script repõe a versão anterior. O utilizador também pode voltar à versão anterior à mão |
| macOS | O mesmo que no Windows para uma compilação fora da App Sandbox. As compilações de lançamento de hoje usam a App Sandbox, que não consegue substituir o seu próprio bundle, por isso o Vigil abre a página da versão |
| Android | O APK verificado vai para o instalador do sistema, que pergunta ao utilizador e verifica que o APK está assinado com a mesma chave que a app instalada |
| iOS | Nada é descarregado: o Vigil aponta para a página da App Store ou do TestFlight indicada no manifesto assinado, ou para a página da versão |

## Questões em aberto com o Keel

Os pontos acordados estão no contrato; estes precisam de uma decisão nos dois repositórios.

| # | Tema | Vigil hoje |
|---|---|---|
| A | **Caminho de retorno da delegação ao computador** | Resolvido: secção 6.1 do contrato. O Keel assina cada delegação (`keel_sig`) e a entrega é o pacote local selado descrito acima |
| B | **Autenticidade das respostas depois do emparelhamento** | Pedidos assinados, respostas confiadas através do TLS. Proposto para a v2: `X-Keel-Signature` sobre um rótulo, o nonce do pedido e o hash do corpo |
| C | **Painéis com certificado autoassinado** | Não alcançáveis. Opção para a v2: hash da chave TLS no QR code |
| D | **Ed25519 e cofres de chaves de hardware** | Semente selada pelo cofre de chaves (secção acima) |
| E | **Nomes dos campos de `summary` e `alerts`** | Não estão no contrato; o Vigil lê-os de forma tolerante até o Keel publicar os formatos |
| F | **Prefixo do caminho** | O caminho assinado inclui qualquer prefixo do URL do painel; um proxy à frente do Keel que retire o prefixo partiria as assinaturas |

## Previsto para o protocolo v2

Um relay de conhecimento zero (Noise sobre QUIC) para servidores sem endereço público, notificações push cifradas de ponta a ponta através do relay, ações rápidas além da API v1 (reiniciar um serviço ou contentor, registos, cópia de segurança agora, renovar HTTPS, modo de manutenção, terminal, reiniciar o servidor), túneis para outros destinos permitidos, um papel só de leitura, e respostas assinadas. Cada um entra no Vigil e no Keel ao mesmo tempo, com uma nova versão do protocolo.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
