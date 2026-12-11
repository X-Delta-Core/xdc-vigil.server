<p align="right">
<a href="../architecture.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/architecture.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/architecture.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/architecture.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/architecture.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-architecture-br.svg" width="100%" alt="XDC Vigil · Arquitetura — como ele é construído. Interface Flutter, um núcleo Rust compartilhado, camadas nativas e o modelo de ameaças."/>

# Vigil · Arquitetura

Este documento descreve como o Vigil é construído e por quê. O que o Vigil precisa fazer está nos [requisitos de produto](prd.md); a linguagem visual está no [design system](design-system.md). O contrato de comunicação com o [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) é o [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (protocolo v1, em inglês) e é a referência: onde este documento e o contrato divergem, vale o contrato.

## Visão geral

<img src="../assets/v1/arch-overview-br.svg" width="100%" alt="Arquitetura do Vigil: em cada dispositivo, camadas nativas hospedam uma interface Flutter que chama um núcleo Rust compartilhado (cripto, pareamento, pedidos assinados, entrega) através do flutter_rust_bridge, com as chaves seladas pelo cofre de chaves da plataforma; no servidor, o módulo Vigil do XDC Keel responde aos pedidos assinados."/>

Três camadas em cada dispositivo:

1. **Uma interface Flutter (Dart)** desenha cada tela uma vez para todas as plataformas. Hoje (0.2.0) ela tem, no celular, três abas (Frota, Alertas, Definições) com a lista de servidores, anéis e fotos das máquinas, a página do servidor, o leitor de QR e o assistente de pareamento, **Computadores** (a ligação com os computadores do usuário), o bloqueio do app e o aviso de atualização. O computador tem a tela **Adicionar com código** e a página **Ligar telemóvel**, e desenha a faixa do notch, a legenda ao passar o mouse e a gaveta da frota, com a página do servidor, a Análise, as Definições e o pareamento dentro dela. Não há conta online no app.
2. **Um núcleo Rust compartilhado, `vigil-core`,** guarda tudo o que decide se o Vigil confia em um servidor ou em uma atualização: a leitura do QR, a transcrição e o código do pareamento, a verificação da assinatura do Keel, as chaves do dispositivo, os pedidos assinados, a entrega do celular ao computador e as mensagens da ligação, a verificação das atualizações e o cliente HTTP. A interface o chama através do **flutter_rust_bridge**. A interface nunca toma uma decisão de confiança.
3. **Camadas nativas finas** fazem o que o Flutter não consegue: fazer a única janela de desktop do app se comportar como a faixa do notch (sem bordas, sempre visível, deixando passar os cliques fora do que é desenhado), os ícones da bandeja e da barra de menus, o atalho global e o início com o sistema. No Windows elas são `native/windows/`, ligado ao runner; no macOS, `app/macos/Runner/MainFlutterWindow.swift`. O cofre de chaves é acessado pelo plugin `flutter_secure_storage`; o pedido de biometria do bloqueio do app no celular passa pelo plugin `local_auth` (confirmar cada ação com biometria está previsto).

No servidor, o **módulo Vigil do XDC Keel** responde ao pareamento e à API de dispositivos em `/api/vigil/`, mantém a lista de dispositivos e seus papéis, verifica cada assinatura e grava o log de auditoria. No protocolo v1, o dispositivo fala diretamente com a URL do painel, **só por uma rede privada** (veja Rede privada); ainda não há relay nem push.

## Organização do repositório

| Caminho | O que é |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Módulos: `qr` (leitura estrita de `vigil://pair`), `pairing` (transcrição, código de 6 dígitos, solicitação e status), `keys` (chaves Ed25519 do dispositivo e do Keel), `signing` (mensagem do pedido assinado), `nonce` (nonces de uso único), `time` (relógio e diferença), `client` (cliente do Keel sobre um trait `Transport`), `handoff` (entrega do celular ao computador e mensagens da ligação), `update` (manifesto de atualização assinado), `model` (tipos da API, incluindo `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, que verifica o núcleo contra `vectors/vigil-v1.json` e `update-v1.json`, os vetores de verificação cruzada compartilhados com o Keel. `vectors/account-v1.json` é um resto da conta removida. Os testes unitários ficam junto do código em `core/src` |
| `app/` | O app Flutter (Dart); `app/lib/sync/device_link.dart` é a ligação entre celular e computador; `app/lib/widgets/device_lock.dart` é o bloqueio do app (celulares); `app/lib/update/` é o atualizador; `app/assets/servers/` guarda as fotos das máquinas e os créditos delas |
| `app/rust/` | `vigil_bridge`, o crate do flutter_rust_bridge: wrappers finos, toda verificação fica no `vigil-core` |
| `app/rust_builder/` | Cargokit, gerado pelo flutter_rust_bridge 2.11.1: compila o crate Rust dentro do build Flutter de cada plataforma |
| `app/lib/desktop/` | A superfície de desktop em Flutter: a faixa, a legenda ao passar o mouse, a gaveta da frota, a página do servidor e as sheets |
| `native/` | Windows: a janela do notch e o ícone da bandeja (`native/windows/`, compilados em `app/windows/runner`). `native/macos/NotchPanel.swift` é um protótipo anterior mantido como referência; a janela do macOS é `app/macos/Runner/MainFlutterWindow.swift` |
| `tools/` | `vigil_ref.py`, uma implementação de referência independente do protocolo em Python; `gen_vectors.py` e `gen_update_vector.py`, que produzem os vetores de verificação cruzada (`gen_account_vectors.py` é um resto da conta removida); `server_photos.py`, que prepara as fotos das máquinas; `app_icons.py`, que gera os ícones do app |
| `scripts/` | `sign.py` (assinaturas dos arquivos), `release.py` (chave de release, manifesto de atualização) e os scripts de codegen |
| `.github/` | `workflows/`: núcleo Rust, app Flutter (testes e builds de debug para Windows, Android, iOS e macOS), assinaturas dos arquivos e vetores de verificação cruzada, e o workflow de release (uma tag `vX.Y.Z` publica a versão assinada; cada push para o `main` que mexe em `app/`, `core/` ou nos workflows publica uma versão de protótipo automática) |

### Por que Flutter e um núcleo Rust

- **Uma só interface** para macOS, Windows, Android e iOS mantém os quatro apps idênticos em comportamento e aparência, o que importa para um produto cuja promessa principal é "a mesma visão em todo lugar".
- **Um só núcleo de segurança.** A lógica de confiança escrita uma vez, numa linguagem com segurança de memória e sem `unsafe`, testada uma vez e verificada contra uma implementação independente. Quatro implementações separadas do protocolo de pareamento seriam quatro chances de errar.
- **Nativo onde importa.** A faixa precisa ficar exatamente sobre o alojamento da câmera, acima da barra de menus, deixar passar os cliques em todo o resto e ter um atalho global próprio. O desenho é Flutter; o comportamento da janela é AppKit no macOS e Win32 no Windows.

## Camadas do computador

No computador o Vigil **não tem uma janela comum**. A única janela do app é a faixa do notch no topo da tela, ao centro, sempre visível: no notch da câmera dos Macs que têm um, uma cápsula flutuante no Windows e nos Macs sem notch. O Flutter desenha a faixa, a legenda, a gaveta, a página do servidor e as sheets (`app/lib/desktop/`); o código de plataforma faz a janela se comportar assim. O pareamento, a ligação com o celular, as configurações e a análise abrem todos dentro da gaveta. Não há build de desktop para Linux (o atualizador tem um caminho para Linux, mas nenhum é oferecido).

### Windows

- **Janela** (`native/windows/vigil_notch_window.*`, criada por `app/windows/runner`): uma janela de ferramenta `WS_POPUP` sem bordas, `WS_EX_TOPMOST`, sem botão na barra de tarefas, no topo da tela principal, ao centro. O Flutter envia as formas que desenha em `xdc.vigil/window`; a região da janela é definida como a união delas, então só a cápsula, a legenda ou a gaveta ficam visíveis e clicáveis, e todos os outros cliques chegam aos apps que estão por baixo. Os cantos têm anti-aliasing com a transparência do DWM.
- **Atalho:** `RegisterHotKey` para Ctrl+Alt+V; ele abre a gaveta com o cursor no campo de busca.
- **Iniciar com o Windows:** opcional em Definições, desativado por padrão; um valor na chave `Run` do usuário (HKCU). O instalador nunca o ativa.
- **Ícone da bandeja** (`native/windows/vigil_tray.*`): um clique abre a gaveta; o menu do botão direito tem Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições e Sair do Vigil. O tooltip é a frase da frota; quando um alerta crítico começa, uma notificação genérica ("Alerta num servidor") sem nome de servidor nem detalhes.
- **Status:** compilado, funcionando e testado no Windows (o CI compila em `windows-2022`). O instalador é o `Vigil-Setup-x64.exe`, o instalador próprio do Vigil, por usuário, sem permissões de administrador.

### macOS

- **Janela** (`app/macos/Runner/MainFlutterWindow.swift`): a própria janela do Flutter, sem bordas e transparente, um nível acima da barra de status, em todos os Spaces e nos espaços em tela cheia, sem ícone no Dock (`LSUIElement`). Ela mede o notch do hardware (`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` e a margem segura superior), e o Flutter desenha a faixa em volta dele; sem notch, desenha a cápsula. Os cliques fora das formas desenhadas passam para baixo (`ignoresMouseEvents` segue o ponteiro).
- **Atalho:** ⌃⌥V pelo `RegisterEventHotKey` do Carbon.
- **Iniciar ao fazer login:** "Abrir o Vigil ao iniciar sessão", opcional, pelo `SMAppService` (macOS 13 ou mais recente).
- **Item na barra de menus:** a marca do Vigil; o menu dele tem os mesmos itens que a bandeja do Windows.
- **Status:** escrito; o CI o compila em runners macOS do GitHub (e o workflow de release gera o DMG), mas ele nunca foi executado nem testado num Mac de verdade. `native/macos/NotchPanel.swift` é o protótipo independente anterior, que não é mais usado.

### Android e iOS

O app Flutter é o app inteiro. O Android é um app, com APKs de debug e de release compilados; um teste num celular Android físico ainda está pendente. O iOS vem depois: ele é compilado sem assinatura no CI, ainda sem distribuição, e precisa da versão 15.5 ou mais recente (exigida pelo leitor de QR code). No Android, `FLAG_SECURE` é definido na janela inteira do app, então nenhuma tela pode ser capturada nem aparecer no alternador de apps, e os backups são desativados. O bloqueio do app no celular (PIN e biometria opcional pelo `local_auth`, bloqueando quando o app vai para segundo plano) está implementado em `app/lib/widgets/device_lock.dart`. Previsto: confirmação biométrica de cada ação e widgets somente leitura na tela inicial.

## Pareamento e delegação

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

Detalhes que o núcleo impõe (também listados nas notas de interoperabilidade compartilhadas com o Keel):

- base64url é sem padding nos dois sentidos; padding e qualquer outra entrada não canônica são rejeitados.
- A transcrição usa os bytes brutos decodificados (16 + 32 + 32 + 16), com o rótulo ASCII e sem separador.
- O `sas` do Keel precisa ser igual ao recalculado (comparação em tempo constante) e o `keel_sig` é verificado com verificação Ed25519 estrita; chaves fracas são rejeitadas.
- O leitor de QR aceita cada parâmetro exatamente uma vez, nada desconhecido, comprimentos exatos, e uma URL de painel sem credenciais, query nem fragmento. A URL precisa ser `https`, exceto numa rede privada: `http` simples é aceito para endereços IP privados (RFC 1918, link-local, `100.64.0.0/10`, `fc00::/7`) e para nomes `.local`, `.lan`, `.internal` e `.home.arpa`, e o app mostra um aviso. Loopback só é aceito em builds de debug.
- Todo pedido seguinte vai para o `u` do QR code. O `server.url` devolvido na aprovação é guardado só para exibição.
- O `role` aprovado precisa ser `operator` ou `admin`; qualquer outro é recusado.

**Entrega ao computador (a ligação direta entre celular e computador).** Não há conta nem relay: o computador escuta permanentemente na porta TCP 47390 (nas nove seguintes, se estiver ocupada) enquanto o Vigil roda, e mostra uma vez `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<Tailscale host:port list>&s=<secret>` (`n` e `h` codificados em base64url; os códigos novos anunciam endereços Tailscale, os antigos mantêm os endereços que anunciaram). O celular o lê uma vez e o guarda no cofre de chaves do sistema. Sempre que ele tem um pareamento de Administrador que falta ao computador e o computador está alcançável, chama `POST /api/vigil/v1/devices` nesse servidor (papel admin) e guarda a concessão assinada pelo Keel até ela ser entregue. Depois envia um pacote selado ao computador: ChaCha20-Poly1305 com uma chave derivada por HKDF-SHA256 do segredo `s` (info `XDC-VIGIL-HANDOFF-v1` seguido da chave do computador) e a chave do computador como dados associados. Só quem viu a tela do computador conhece `s`, então a rede não consegue nem ler nem forjar o pacote. Cada servidor no pacote leva `keel_sig`, a assinatura Ed25519 do Keel sobre `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. O celular a confere com a sua própria chave fixada antes de enviar, e o computador a confere de novo ao abrir, então nem a rede nem um app de celular adulterado conseguem apontar o computador para outro servidor. O computador guarda as vinculações e depois faz seu primeiro pedido assinado (`GET /api/vigil/v1/summary`) a cada servidor; uma resposta confirma que o Keel aceitou a sua chave. O Keel aceita no máximo 5 computadores por celular, e os pareamentos de operador não podem ser compartilhados. Esta é a seção 6.1 do contrato de pareamento. A sincronização roda depois de cada pareamento, quando o app volta para o primeiro plano e a cada 2 minutos enquanto está aberto. Cada sincronização também leva *mensagens da ligação* seladas (`XDC-VIGIL-LINK-MSG-v1`, com chave e sentido separados do pacote, no máximo 16 KiB): o celular lista os servidores removidos nele, que o computador revoga no Keel e esquece (só os servidores que vieram de um celular), e o computador responde com a lista que tem, de modo que o celular mostra o que realmente existe ("Removido no computador"). No Windows, a página da ligação oferece **Permitir na firewall**: um pedido de administrador adiciona uma regra de entrada para o `vigil.exe`, TCP 47390-47399, só para origens privadas e do Tailscale. Celular e computador precisam se alcançar na mesma rede Tailscale.

**Computador por código ("Adicionar com código", seção 1.1 do contrato).** Para um computador sem celular, o administrador cria uma oferta para computador no Keel: válida por 300 segundos, de uso único, sem imagem de QR, só o mesmo texto `vigil://pair?v=1&u&t&k`. O app do computador (macOS, Windows, Linux) aceita só esse texto, o lê com o mesmo leitor estrito, fixa `k` e faz a solicitação com a plataforma `windows`, `macos` ou `linux`; o Keel recusa uma plataforma de computador numa oferta para celular e vice-versa. A transcrição, o `keel_sig`, o código de 6 dígitos e a aprovação são os mesmos que para um celular. O app apaga o código colado depois da solicitação. Um computador pareado assim não pode delegar (`POST /api/vigil/v1/devices` continua só para celulares).

## Conta Vigil

**Status: não está no app.** A conta opcional foi retirada do app e do núcleo Rust na 0.2.0 (a ligação direta entre celular e computador acima a substituiu): nada na 0.2.0 faz login, sincroniza ou chama o servidor de conta, e o núcleo não tem mais os módulos `account`, `vault` e `link`. O que resta é o módulo do lado do servidor na xdc-api e a especificação em [account.md](account.md), mantidos para um possível retorno. O resto desta seção descreve esse design, não o app.

A conta está descrita por completo em [account.md](account.md). Em resumo:

- **Servidor:** o módulo `vigil` da xdc-api em `https://api.xdeltacore.com/api/vigil` (um build de debug pode apontar para outro lugar com `--dart-define=VIGIL_ACCOUNT_URL=...`; HTTP simples só para loopback).
- **Login:** Google no navegador do sistema com PKCE e um redirecionamento de loopback de uso único, ou a conta X Delta Core (e-mail, senha, código de verificação em duas etapas quando ativado). Nenhum outro provedor.
- **Chaves:** cada dispositivo acrescenta uma chave de conta Ed25519 e uma chave de caixa X25519, separadas da sua chave do Keel, para que o servidor da conta não consiga ligar um dispositivo aos seus servidores Keel. Cada pedido à conta é assinado (`XDC-VIGIL-ACCOUNT-v1`), sem bearer token.
- **Cofre:** a lista de servidores (id, nome, URL, chave do Keel, tipo de máquina, quais dispositivos da conta o têm e quais são administradores) é criptografada com ChaCha20-Poly1305 com uma chave do cofre que só os dispositivos têm, embrulhada para cada dispositivo confiável e assinada pelo dispositivo que a embrulhou. O app recusa uma versão ou época menor que a mais alta que já viu. As chaves de dispositivo do Keel, os ids de dispositivo e os papéis nunca estão no cofre.
- **Adicionar um dispositivo:** commit-then-reveal (compromisso e depois revelação); as duas telas mostram um código de 6 dígitos; o usuário aprova num dispositivo confiável.
- **Entrega automática:** um celular, depois de cada sincronização (pelo menos a cada minuto enquanto está aberto), delega cada servidor em que é administrador a todo computador da conta que ainda não o tem, e sela o pacote para a chave de caixa desse computador pela caixa de correio da conta. O computador confere cada `keel_sig` como no contrato 6.1. Os servidores em que o celular é só operador aparecem no computador como "abrir no telemóvel para autorizar".

## Pedidos assinados

<img src="../assets/v1/arch-request-br.svg" width="100%" alt="Pedido assinado: a mensagem XDC-VIGIL-REQ-v1, método, caminho, hora, nonce e o SHA-256 do corpo, assinada com a chave Ed25519 do dispositivo e enviada em quatro cabeçalhos X-Vigil."/>

Toda chamada em `/api/vigil/v1/` (e `pair/status`) leva quatro cabeçalhos:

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

- `PATH` é o caminho realmente pedido, incluindo qualquer prefixo da URL do painel no QR code, mais `?query` quando houver. Um corpo vazio gera o SHA-256 de zero bytes.
- O Keel recusa um pedido cujo relógio difere em mais de **60 s**, cujo nonce foi visto nos últimos **10 minutos**, vindo de um dispositivo revogado ou com uma assinatura inválida, e registra a falha.
- **Relógio.** O núcleo mantém um deslocamento aprendido a partir do cabeçalho `Date` do servidor, aplicado só quando o relógio local está claramente errado (mais de 20 s) e nunca em mais de um dia. Um `Date` forjado só pode fazer os próprios pedidos do dispositivo falharem; ele não consegue fazer o Keel aceitar nada.
- **Nonces** vêm do gerador aleatório do sistema operacional, e uma proteção por processo se recusa a emitir o mesmo nonce duas vezes, então um gerador quebrado falha de forma fechada em vez de produzir pedidos que podem ser repetidos.

### Rede privada

Seção 1.2 do contrato: o Vigil e o Keel só conversam por uma rede privada que o servidor, o celular e o computador compartilham. O Tailscale é recomendado; NetBird, ZeroTier, a rede local ou outra VPN (WireGuard, Headscale) também funcionam.

- **O Keel** a configura em **Configurações → Vigil → Rede privada da aplicação**. Com o Tailscale, ele instala o Tailscale com o script oficial, entra na tailnet com uma auth key (passada por um arquivo que só o dono pode ler, nunca na linha de comando) e ativa o HTTPS dentro da tailnet (Tailscale Serve); o instalador do servidor faz o mesmo quando recebe uma chave.
- **O endereço no código** (`u`) é sempre o endereço privado do servidor: `https://<host>.<tailnet>.ts.net` com o Tailscale Serve, senão `http://<100.x>:8095` ou um IP privado. O Keel se recusa a criar uma oferta enquanto a rede privada não estiver pronta, e recusa um `u` fora das faixas privadas.
- **O Keel a impõe:** toda rota de dispositivo do Vigil (`/api/vigil/pair/claim`, `/pair/status`, `/v1/*`, `/open/*`) responde `403` com `"private_network_required": true`, a menos que o endereço do cliente esteja dentro de `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10` ou `fc00::/7` para a rede escolhida. Um pedido assinado corretamente vindo da internet pública continua sendo recusado.
- **O app** classifica cada endereço de painel (`core/src/qr.rs`, `network_kind`): Tailscale (`*.ts.net`, `100.64.0.0/10`, `fd7a:115c:a1e0::/48`), outra rede privada, ou pública. Antes de ler ou colar um código, ele mostra uma lista de verificação curta. Quando um servidor numa rede privada não pode ser alcançado, a lista de servidores e a página do servidor dizem "Fora da rede privada" e oferecem abrir o Tailscale, ou a página de download dele quando não está instalado. O app não recusa um endereço `https` por conta própria; a regra da rede privada é imposta pelo Keel.
- **Abrir Keel** (0.2.0, precisa do Keel 0.9.2 ou mais recente) abre o painel só pelo túnel do próprio servidor, nunca pelo endereço privado: o núcleo lê antes `GET /v1/tunnel` e se recusa antes de pedir um link; um dispositivo administrador abre o túnel de 15 minutos (o `POST` responde `starting`, consultado a cada 2 s por até 90 s) e depois abre o link de uso único no navegador do sistema. Um dispositivo operador não pode abrir túneis e é avisado disso. O login e a verificação em duas etapas do Keel continuam valendo.
- **Verificação.** O Vigil verifica a conexão privada separadamente da telemetria e oculta os dados de um servidor quando a verificação falha.

### Transporte

Pela rede privada: HTTPS onde estiver disponível (Tailscale Serve), HTTP simples só para endereços de rede privada como descrito acima (loopback só em builds de debug). Os certificados são validados pelo rustls contra o seu conjunto de raízes WebPKI (Mozilla) embutido, não o armazenamento do sistema operacional. **Nenhum redirecionamento seguido**, respostas limitadas a 1 MiB. Sem a feature `net`, o núcleo compila como lógica pura e os testes rodam sobre um transporte simulado.

### API de dispositivos usada (v1)

| Chamada | Papel | Usada para |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Anéis, símbolos do notch, página do servidor |
| `GET /api/vigil/v1/alerts` | operator | Lista de alertas e cores do notch |
| `POST /api/vigil/v1/dashboard` | operator | **Abrir Keel**: link de login de uso único, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | Estado e endereço do túnel |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Túnel temporário de acesso ao Keel, `{"minutes": 5..120}` (o Vigil pede 15) |
| `POST /api/vigil/v1/devices` | admin | Delegar um computador (a ligação entre celular e computador) |
| `DELETE /api/vigil/v1/devices/self` | qualquer | Despareamento |

<a name="keys-and-keystores"></a>
## Chaves e cofres de chaves

Cada dispositivo tem uma chave de identidade Ed25519. O protocolo v1 exige Ed25519, e nem todo cofre de chaves em hardware consegue guardar uma chave Ed25519 diretamente (o Secure Enclave só assina com P-256; o Android Keystore só suporta Ed25519 em aparelhos recentes). Então:

- A **semente Ed25519 de 32 bytes é gerada pelo `vigil-core`** a partir do gerador aleatório do sistema operacional.
- Ela é **selada pelo cofre de chaves da plataforma** e guardada só nessa forma selada (o `SecureStore` do app, sobre o `flutter_secure_storage`).
- Ela é lida logo antes de uma chamada ao núcleo, usada lá para assinar e **zerada no núcleo quando a chamada retorna**. Ela nunca é registrada em log, enviada ou gravada em claro.

| Plataforma | Hoje (0.2.0) | Meta antes da 1.0 |
|---|---|---|
| macOS, iOS | Item do Keychain, *só neste dispositivo*: nunca sincronizado com o iCloud, nunca restaurado em outro dispositivo | Também protegido por controle de acesso apoiado no Secure Enclave (biometria ou código do dispositivo) |
| Android | Criptografado com uma chave AES do Android Keystore (preferências compartilhadas criptografadas do `flutter_secure_storage`; apoiado em hardware quando o aparelho oferece) | Também exige autenticação do usuário na chave do Keystore, e pede StrongBox quando disponível |
| Windows | DPAPI, vinculado ao usuário logado | Também protegido pelo Windows Hello |

"A chave privada nunca sai do dispositivo" vale estritamente: a semente só existe em claro na memória, por pouco tempo, no dispositivo. "Nunca exportada do hardware" vale para a chave de selagem, não para a própria semente Ed25519. A semente passa pela camada Dart no caminho do cofre de chaves até o núcleo; mantê-la só dentro do código nativo e Rust é um passo de reforço a dar antes do lançamento. Se o protocolo v2 permitir chaves de dispositivo P-256, o Secure Enclave e o StrongBox poderão guardar a chave de assinatura diretamente.

A própria chave de identidade do Keel (Ed25519) é fixada a partir do QR code e guardada junto da vinculação ao servidor.

## Dados no dispositivo

| Guardado hoje (criptografado em repouso) | Nunca guardado |
|---|---|
| Vinculações aos servidores: URL do painel, chave do Keel fixada, id do dispositivo, papel, nome do servidor, o hardware da máquina como o Keel o informa (`kind`, fabricante, modelo, provedor) | Senhas e códigos 2FA |
| A semente selada do dispositivo e a chave pública do dispositivo | Cookies de sessão do Keel ou links do painel depois do uso |
| Os computadores ligados a partir de um celular (a chave deles, os endereços Tailscale e o segredo) e, num computador, os servidores recebidos de um celular | Qualquer credencial do Google ou de conta (não há conta no app) |
| | Conteúdo de arquivos, variáveis de ambiente, credenciais de banco de dados |

As fotos das máquinas fazem parte do app (uma por `kind`); nenhuma foto das máquinas do próprio usuário é tirada ou guardada. Previsto, e criptografado no dispositivo da mesma forma: preferências, um cache de métricas recentes para mostrar algo sem rede, e o histórico da frota para a janela de análise. Nada é enviado à X Delta Core: o app não tem conta nem relay, e os dados dos servidores vão só entre os dispositivos do usuário e os servidores dele. (O design da conta em [account.md](account.md) enviaria só chaves públicas, nomes e plataformas dos dispositivos, o cofre criptografado e mensagens criptografadas da caixa de correio.)

## Modelo de ameaças

**Ativos:** a chave do dispositivo (ela pode agir sobre servidores), as vinculações aos servidores, as métricas e o histórico de acessos, e acima de tudo os próprios servidores.

**Rede:** o Keel só responde ao Vigil pela rede privada, então um atacante na internet pública não consegue alcançar a API de dispositivos de forma alguma, mesmo com uma chave de dispositivo roubada.

**Âncoras de confiança:** uma pessoa logada no Keel como administrador, o código mostrado no Keel (QR code ou texto colado), a chave de identidade do Keel, o cofre de chaves do dispositivo e a chave de release da X Delta Core para as atualizações. O servidor da conta Vigil **não** é uma âncora de confiança para o acesso aos servidores.

| Ameaça | Mitigação |
|---|---|
| Alguém adiciona um servidor que não controla, ou adiciona um dispositivo ao servidor de outra pessoa | Só lendo o próprio QR code do Keel; senha e 2FA no Keel; aprovação humana depois de comparar um código de 6 dígitos; nenhum caminho manual |
| Um QR code fotografado ou vazado é usado depois | Uso único, válido por 120 s; o token é marcado como usado na primeira solicitação, aconteça o que acontecer depois; um pedido não aprovado expira depois de 5 min |
| Man in the middle durante o pareamento (Wi-Fi falso, proxy que intercepta TLS) | A chave do Keel é fixada a partir do QR code antes de qualquer tráfego; a resposta à solicitação precisa ser assinada por essa chave sobre a transcrição; o código de 6 dígitos liga as duas telas à mesma troca |
| Repetição de um pedido capturado | Nonce de uso único, janela de tempo de 60 s, assinatura sobre método, caminho, hora, nonce e corpo |
| Um bearer token roubado | Não existe nenhum: cada pedido é assinado por uma chave que fica no dispositivo |
| Dispositivo perdido ou roubado | Chave selada pelo cofre de chaves; revogar no Keel, com efeito imediato; revogar um celular revoga os computadores que ele delegou. Nos celulares, o app fica atrás de um PIN e de biometria opcional (bloqueio do app); o computador não tem bloqueio do app |
| Um app ou processo malicioso lendo a chave | Semente selada pelo cofre de chaves e presente em claro só durante uma chamada de assinatura; núcleo Rust sem `unsafe`; zeragem |
| Pacote de delegação lido ou forjado na rede local | AEAD com uma chave derivada de um segredo mostrado só na tela do computador, vinculada à chave do computador |
| Um atacante na internet pública (varredura, uma chave de dispositivo roubada ou um pedido repetido) | As rotas Vigil do Keel só respondem a faixas de endereços privados (`403 private_network_required` caso contrário); o painel não abre nenhuma porta para o Vigil na internet; o atacante precisaria antes entrar na tailnet ou na rede do usuário |
| Um dispositivo na rede privada que não está pareado | Ainda precisa de um código do Keel, da senha do Keel e do 2FA e da aprovação do administrador; todo pedido continua assinado |
| Um código de computador colado vaza (chat, e-mail, captura de tela) | Uso único, válido por 5 minutos; ninguém entra sem o administrador aprovar o código de 6 dígitos no Keel; o app o apaga depois da solicitação |
| Um servidor de conta comprometido ou malicioso (só no design; o app não tem conta na 0.2.0) | Vê só texto cifrado e chaves públicas; não consegue ler o cofre, adicionar um dispositivo seu sem uma pessoa comparar 6 dígitos em duas telas (commit-then-reveal), repetir um cofre mais antigo (versão e época conferidas) nem dar a algum dispositivo acesso a um servidor. Ele pode recusar o serviço ou apagar o cofre |
| Alguém faz login na conta Vigil do usuário (só no design) | O dispositivo dele fica pendente e não vê nada até que um dispositivo confiável o aprove depois de comparar o código de 6 dígitos; mesmo assim, ele não tem acesso a servidores sem o Keel |
| Alguém na rede privada envia um pedido para a porta da ligação do computador (47390) | O pacote é selado com o segredo mostrado só na tela do computador e cada `keel_sig` é conferido ao abrir; sem o segredo nada é aceito. No Windows, a regra do firewall cobre só origens privadas e do Tailscale |
| Um app adulterado ou recompilado | Arquivos de código assinados (`XDC-SIG`, verificados no CI); builds de release do Android assinados com uma única chave fixa. O workflow de release também pode assinar os arquivos do Windows (Authenticode) e assinar e notarizar o app de macOS (Developer ID) quando esses certificados forem adicionados; hoje os instaladores não são assinados (sem certificado e sem conta Apple Developer), então o SmartScreen e o Gatekeeper avisam na primeira instalação |
| Uma atualização maliciosa ou repetida (download, espelho ou rede comprometidos) | Manifesto assinado com a chave de release fixada no app, com um rótulo de domínio próprio; só uma versão estritamente mais nova; downloads só das URLs de release do GitHub deste repositório; tamanho e SHA-256 de cada arquivo conferidos com o manifesto assinado, de novo logo antes de instalar; o instalador do Android também confere a chave de assinatura do APK |
| Uma ação executada por engano | Executada pelo Keel e registrada no seu log de auditoria; só um dispositivo admin pode abrir um túnel. Previsto: confirmação biométrica de cada ação (2FA para ações críticas). Hoje as ações pedem um diálogo de confirmação simples |

**Fora do escopo da v1, com um plano:**
- *Autenticidade das respostas além do TLS.* A v1 assina só os pedidos; as respostas (resumo, link do painel, endereço do túnel) dependem do TLS e dos seus certificados raiz, e um painel em HTTP simples numa rede privada não tem nem isso. Uma autoridade certificadora comprometida poderia forjar uma resposta, mas não agir como o dispositivo. Proposto para a v2: o Keel assina as respostas com sua chave de identidade.
- *Painéis autoassinados.* Só com a confiança da plataforma, um painel com certificado autoassinado não pode ser alcançado. Opção para a v2: um hash da chave TLS no QR code.
- *Um dispositivo totalmente comprometido.* Um malware com os privilégios do usuário no momento de uma chamada de assinatura pode agir como esse dispositivo até ele ser revogado. A autenticação do usuário no cofre de chaves e sessões curtas limitam essa janela.

## Integridade do código, atualizações e versões

- **Assinaturas dos arquivos.** Cada arquivo de código leva uma linha `XDC-SIG` no cabeçalho que identifica a X Delta Core como autora, o mesmo esquema que o XDC Keel usa. `python scripts/sign.py` a adiciona ou corrige; `python scripts/sign.py --check` falha se algum arquivo não a tiver, e roda no CI em todo pull request. Um pull request com um arquivo não assinado não passa.
- **Vetores de verificação cruzada.** O CI roda os testes do núcleo, `python tools/gen_vectors.py --check` e `python tools/gen_update_vector.py --check`, então os vetores commitados sempre batem com a implementação de referência e com o `scripts/release.py`, e o Keel pode carregar o mesmo arquivo nos seus próprios testes. O workflow do Flutter roda `flutter analyze`, os testes do app e builds de debug para Windows, Android, iOS (sem assinatura) e macOS.
- **Revisão.** Só o autor faz merge em `main`; todo pull request espera a revisão do autor.
- **Versões.** O push de uma tag `vX.Y.Z` (igual à versão em `app/pubspec.yaml` e `app/lib/version.dart`) roda o workflow de release: ele compila os arquivos de primeira instalação (`Vigil-Setup-x64.exe`, um instalador Inno Setup por usuário; `Vigil-macOS.dmg`; `vigil-android.apk`) e os arquivos de atualização (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), assina o manifesto de atualização com a chave de release, confere essa assinatura com uma chave fixada no app e publica o GitHub Release. Os nomes dos arquivos são estáveis, então `releases/latest/download/<nome>` sempre aponta para a versão mais recente; o XDC Keel usa esses links. Ele se recusa a começar enquanto nenhuma chave de release estiver fixada; uma chave está fixada desde 2026-12-08 (`RELEASE_KEYS` em `core/src/update.rs`). A assinatura de código do Windows e do macOS (e a notarização do macOS) só roda quando os certificados estão configurados como secrets; até lá, o SmartScreen do Windows e o Gatekeeper do macOS mostram um aviso na primeira abertura. Cada push para o `main` que mexe em `app/`, `core/` ou nos workflows também publica uma versão de **protótipo** automática, `v<versão>-proto.<número da execução>`, com instaladores sem assinatura para Windows, macOS e Android; as cinco mais novas são mantidas. As tags que existem são `v0.1.5` e `v0.2.0` (além das tags de protótipo); a página de GitHub Releases lista o que está realmente disponível. A própria chave de release está descrita no [SECURITY.md](SECURITY.md#release-key).

<a name="updates"></a>
### Atualizações

Cada GitHub Release traz `vigil-update.json` (id do app, versão e, para cada arquivo de plataforma, o nome do arquivo, o tamanho e o SHA-256, mais um link opcional da App Store ou do TestFlight) e `vigil-update.json.sig`, uma assinatura Ed25519 sobre `XDC-VIGIL-UPDATE-v1\n` seguido dos bytes do manifesto. O núcleo (`core/src/update.rs`) só aceita uma atualização se, nesta ordem:

1. a assinatura for válida com uma chave de release fixada em `RELEASE_KEYS` (enquanto essa lista estiver vazia, toda atualização é recusada);
2. o manifesto indicar este app e uma versão estritamente mais nova que a que está rodando (sem downgrade);
3. ele listar um arquivo para esta plataforma;
4. o arquivo baixado, obtido só da URL de download de release deste repositório e nunca maior que o anunciado, tiver exatamente o tamanho e o SHA-256 do manifesto.

O manifesto e a assinatura são conferidos de novo a partir dos bytes brutos logo antes de instalar.

O app verifica ao iniciar, discretamente, a cada 6 horas enquanto está aberto e (nos celulares) quando volta para o primeiro plano, e mostra um aviso quando existe uma versão mais nova; instalar é escolha do usuário, ou automático onde a plataforma consegue se instalar sozinha e o usuário ativou isso. Depois:

| Plataforma | Como a atualização é instalada |
|---|---|
| Windows, Linux | Um pequeno script espera o Vigil fechar, mantém a pasta atual como `<folder>.previous`, coloca a nova versão no lugar e a inicia. Se a nova versão não gravar o seu marcador de inicialização em 60 s, o script coloca a versão anterior de volta. O usuário também pode voltar à versão anterior manualmente |
| macOS | O mesmo que no Windows para um build fora do App Sandbox. Os builds de release de hoje usam o App Sandbox, que não consegue substituir o próprio bundle, então o Vigil abre a página da versão |
| Android | O APK verificado vai para o instalador do sistema, que pergunta ao usuário e confere se o APK está assinado com a mesma chave do app instalado |
| iOS | Nada é baixado: o Vigil leva à página da App Store ou do TestFlight indicada no manifesto assinado, ou à página da versão |

## Questões em aberto com o Keel

Os pontos acordados estão no contrato; estes precisam de uma decisão nos dois repositórios.

| # | Tema | Vigil hoje |
|---|---|---|
| A | **Caminho de retorno da delegação ao computador** | Resolvido: seção 6.1 do contrato. O Keel assina cada delegação (`keel_sig`) e a entrega é o pacote selado local descrito acima |
| B | **Autenticidade das respostas depois do pareamento** | Pedidos assinados, respostas confiadas pelo TLS. Proposto para a v2: `X-Keel-Signature` sobre um rótulo, o nonce do pedido e o hash do corpo |
| C | **Painéis autoassinados** | Não alcançáveis. Opção para a v2: hash da chave TLS no QR code |
| D | **Ed25519 e cofres de chaves em hardware** | Semente selada pelo cofre de chaves (seção acima) |
| E | **Nomes dos campos de `summary` e `alerts`** | Não estão no contrato; o Vigil lê de forma tolerante até o Keel publicar os formatos |
| F | **Prefixo do caminho** | O caminho assinado inclui qualquer prefixo na URL do painel; um proxy na frente do Keel que remova o prefixo quebraria as assinaturas |

## Previsto para o protocolo v2

Um relay zero-knowledge (Noise sobre QUIC) para servidores sem endereço público, notificações push criptografadas de ponta a ponta através do relay, ações rápidas além da API v1 (reiniciar um serviço ou container, logs, backup agora, renovar HTTPS, modo manutenção, terminal, reinicialização), túneis para outros destinos permitidos, um papel somente leitura e respostas assinadas. Cada um entra no Vigil e no Keel juntos, com uma nova versão do protocolo.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
