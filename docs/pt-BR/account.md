<p align="right">
<a href="../account.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/account.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/account.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/account.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/account.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-account-br.svg" width="100%" alt="XDC Vigil · Conta — todos os dispositivos, uma só lista. Conta opcional: lista de servidores criptografada, aprovação de dispositivos, entrega ao computador."/>

# Conta Vigil (especificação, não está no app)

> **Status: não faz parte do app.** Esta é a especificação do módulo do lado do servidor (`Xdc.Modules.Vigil` na xdc-api) que o app atual não usa desde a 0.2.0. O app não tem conta: nada nele faz login, sincroniza uma lista de servidores ou usa a caixa de correio da conta. O código da conta foi retirado do app e do núcleo Rust. O design é mantido como referência para o módulo do servidor e seus vetores de teste, e para um possível retorno.
>
> O que a substituiu é a ligação direta entre celular e computador ("Ligar telemóvel" no computador, "Computadores" no celular): sem conta e sem relay, nada guardado nos servidores da X Delta Core. Veja [Fluxos no README do app](../../app/README.md#flows). Tudo abaixo descreve o design e o módulo do servidor, não o comportamento do app hoje.

<img src="../assets/v1/flow-account-br.svg" width="100%" alt="Conta Vigil: login com o Google ou com a conta X Delta Core, o novo dispositivo espera, as duas telas mostram os mesmos 6 dígitos e um dispositivo confiável o aprova, a lista de servidores continua criptografada, e o celular entrega servidores ao computador pela caixa de correio da conta."/>

A conta Vigil foi projetada como **opcional**: ela sincronizaria a lista de servidores entre os dispositivos do próprio usuário e permitiria que o celular entregasse um servidor ao computador sem estar na mesma rede. O app funciona por completo sem ela e, desde a 0.2.0, nem a inclui.

O backend é o módulo `vigil` da xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), que continua na xdc-api (ativado com `VIGIL_ENABLED`). O cliente era `account.rs` (pedidos e o cliente da conta), `vault.rs` (criptografia do cofre) e `link.rs` (adicionar um dispositivo) no núcleo Rust; esses arquivos não existem mais em `core/src`. Os únicos restos do lado do cliente são os vetores de teste e o gerador deles (seção 10).

## 1. Regras

1. **A conta nunca dá acesso a nenhum servidor.** Um servidor continua sendo adicionado só com um código do Keel (lido como QR code por um celular, ou colado num computador, seção 1.1 do contrato) e um administrador que aprova o código de 6 dígitos no Keel (`vigil-pairing.md` no [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server)), ou delegado a um computador por um celular que tem o papel de administrador nesse servidor. Cada dispositivo mantém sua própria chave Ed25519 do Keel. As chaves do Keel nunca são sincronizadas e nunca são enviadas à xdc-api.
2. **Conhecimento zero.** A xdc-api guarda a lista de servidores só como texto cifrado, com uma chave do cofre que ela nunca vê.
3. **Nenhum bearer token de longa duração.** Depois do login, cada pedido à conta é assinado pela própria chave de conta do dispositivo.
4. **Perder todos os dispositivos perde o cofre.** A recuperação sem nenhum dispositivo cria um cofre novo e vazio. O app avisa antes de fazer isso.

O que a xdc-api pode ver: que existe uma conta para uma conta Google ou X Delta Core (guardada só como um HMAC do provedor e do identificador), as chaves públicas, os nomes e as plataformas dos dispositivos, quando foram vistos pela última vez, o tamanho e a versão do texto cifrado do cofre, e os tamanhos e horários das mensagens da caixa de correio. Ela não pode ver nomes, URLs ou chaves de servidores, nem nada dentro do cofre ou de uma entrega.

O que uma xdc-api maliciosa ou comprometida pode fazer: recusar o serviço, apagar o cofre ou repetir um cofre antigo (o app recusa uma versão ou época menor que a mais alta que já viu desde o login). Ela não pode ler o cofre, adicionar um dispositivo seu sem uma pessoa comparar 6 dígitos em duas telas, nem dar a algum dispositivo acesso a um servidor.

## 2. Chaves em cada dispositivo

| Chave | Algoritmo | Finalidade | Armazenamento |
|---|---|---|---|
| Chave de dispositivo do Keel | Ed25519 | Assina os pedidos ao Keel (contrato de pareamento). Sem mudanças. | Cofre de chaves da plataforma |
| Chave de conta | Ed25519 | Assina cada pedido à conta. Separada da chave do Keel, para que a xdc-api não consiga ligar um dispositivo aos seus servidores Keel. | Cofre de chaves da plataforma |
| Chave de caixa | X25519 | Recebe a chave do cofre. | Cofre de chaves da plataforma |
| Chave do cofre | 32 bytes aleatórios | Criptografa a lista de servidores. A mesma em todos os dispositivos confiáveis. | Cofre de chaves da plataforma |

Todas as sementes são geradas no núcleo Rust a partir do CSPRNG do sistema operacional e entregues ao Dart para serem seladas pelo `flutter_secure_storage` (Keychain, Android Keystore, DPAPI). A semente de dispositivo do Keel só é aberta durante uma chamada. As chaves da conta e a chave do cofre ficam na memória do app enquanto o usuário está logado, e são descartadas ao sair.

## 3. Login

Dois provedores: **Google** (navegador do sistema, seção 3.1) e a **conta X Delta Core** (`xdc`, e-mail e senha, seção 3.2). `GET /auth/providers` lista os que estão configurados.

### 3.1 Google (navegador do sistema, PKCE)

O app nunca vê uma senha nem um token do Google. Ele usa o Google através da xdc-api no **navegador do sistema**, com um par PKCE no nível do app, como no RFC 8252:

1. O app cria `verifier` (32 bytes aleatórios, base64url) e `challenge = base64url(SHA-256(verifier))`. Ele inicia um listener de loopback de uso único em `http://127.0.0.1:<random port>/vigil-account` (RFC 8252, seção 7.3).
2. Ele abre `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` no navegador do sistema.
3. A xdc-api roda o próprio fluxo OAuth do Google (com seu próprio state, cookie de vinculação, PKCE e nonce, escopo `openid`) com o cliente dedicado **Vigil** `VIGIL_GOOGLE_CLIENT_ID`. URI de redirecionamento: `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. Se der certo, a xdc-api encontra ou cria a conta para `(provider, sub)` e redireciona para `<return>?code=<64 hex>` (ou `?error=sign_in_failed`). O código vale por 60 segundos e uma vez.
5. O app chama `POST /api/vigil/auth/exchange`, **assinado com a sua nova chave de conta** (seção 4, `X-Vigil-Device` = a chave pública da conta), com o corpo:

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

A xdc-api confere o código, `SHA-256(verifier)` contra o challenge guardado, que `sign_key` é igual ao cabeçalho, verifica a assinatura e confere que as duas chaves são válidas (ponto Ed25519 que não seja de ordem pequena, chave X25519 que não seja toda zeros). Ela responde:

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- O **primeiro** dispositivo de uma conta, ou o primeiro depois que todos os dispositivos confiáveis foram removidos, é `trusted` e cria um cofre novo (seção 6). Se existia um cofre antigo sem nenhum dispositivo confiável restante, a xdc-api o apaga antes.
- Qualquer outro dispositivo fica `pending` até que um dispositivo confiável o aprove (seção 7).

Valores aceitos para `return`: `http://127.0.0.1:<1024..65535>/vigil-account` e `vigil://account`.

### 3.2 Conta X Delta Core (e-mail e senha)

`POST /api/vigil/auth/password`, assinado como `/auth/exchange`, corpo `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. A xdc-api roda as próprias verificações de login do site (hash da senha, limites por IP e por e-mail, contas desativadas, e o código de 6 dígitos quando a conta tem verificação em duas etapas) e responde como `/auth/exchange`. Erros: `401 invalid_credentials` (o mesmo para um e-mail desconhecido, uma senha errada ou uma conta desativada), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. A senha vai só para a xdc-api por TLS e nunca é guardada nem registrada em log pelo app ou pelo módulo.

As contas são separadas por provedor: uma conta Google e uma conta X Delta Core são duas contas Vigil, mesmo com o mesmo e-mail. O módulo Vigil não guarda nenhum e-mail nem nome para a conta, só um HMAC de `(provider, subject)`.

## 4. Pedidos assinados à conta

Todo pedido depois do login leva:

| Cabeçalho | Valor |
|---|---|
| `X-Vigil-Device` | id do dispositivo na conta (`ad_…`); para `/auth/exchange`, a chave pública da conta |
| `X-Vigil-Time` | Segundos Unix |
| `X-Vigil-Nonce` | 16 bytes aleatórios, base64url |
| `X-Vigil-Signature` | Assinatura Ed25519, base64url |

Mensagem assinada (o formato dos pedidos ao Keel com um rótulo próprio, para que uma assinatura de um nunca possa ser usada no outro):

```
"XDC-VIGIL-ACCOUNT-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

A xdc-api rejeita o pedido (`401 invalid_signature`) se o relógio diferir em mais de 60 segundos, se o nonce tiver sido usado por esse dispositivo nos últimos 10 minutos, se o dispositivo for desconhecido ou se a assinatura falhar. As assinaturas são conferidas com verificação estrita. base64url é sempre sem padding.

## 5. Endpoints

Os erros são `{"error": "<code>", "reference": "<request id>"}`. Os corpos são JSON, salvo indicação em contrário. Os corpos dos pedidos são limitados a 256 KiB (caixa de correio: 64 KiB).

| Método e caminho | Quem | O que faz |
|---|---|---|
| `GET /auth/providers` | qualquer um | `{"providers": ["google", "xdc"]}` (só os configurados). |
| `GET /auth/{p}/start` | qualquer um | Seção 3. |
| `GET /auth/{p}/callback` | provedor | Seção 3. |
| `POST /auth/exchange` | dispositivo novo | Seção 3.1. |
| `POST /auth/password` | dispositivo novo | Seção 3.2. |
| `GET /account` | qualquer dispositivo | Este dispositivo, todos os dispositivos (`id, name, platform, state, sign_key, box_key, created, last_seen`) e `vault: {version, epoch, updated}`. |
| `POST /account/reset` | qualquer dispositivo | Corpo `{"confirm": "reset"}`. Recuperação: apaga o cofre, todos os outros dispositivos, as vinculações e as caixas de correio; este dispositivo passa a ser o único confiável, com uma época nova. |
| `DELETE /account` | confiável | Apaga a conta e tudo o que há nela. |
| `DELETE /devices/self` | qualquer dispositivo | Este dispositivo sai da conta. |
| `DELETE /devices/{id}` | confiável | Revoga outro dispositivo e troca a chave do cofre (seção 6.3). |
| `GET /vault` | confiável | `{"version", "epoch", "blob", "wrap"}`: o texto cifrado e o registro de embrulho deste dispositivo para a época atual (ou `null`). |
| `PUT /vault` | confiável | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. Caso contrário, `409 version_conflict`: o app relê, mescla e tenta de novo. |
| `POST /link` | pendente | Seção 7. |
| `GET /link` | pendente | Seção 7. |
| `POST /link/reveal` | pendente | Seção 7. |
| `GET /links` | confiável | Pedidos de vinculação abertos. |
| `POST /links/{id}/answer` | confiável | Seção 7. |
| `GET /links/{id}` | confiável | Seção 7. |
| `POST /links/{id}/approve` | confiável | Seção 7. |
| `POST /links/{id}/reject` | confiável | Seção 7. |
| `POST /mailbox/{device}` | confiável | Seção 8. |
| `GET /mailbox` | confiável | Seção 8. |

Todos os caminhos ficam sob `/api/vigil`. Um dispositivo `pending` recebe `403 device_pending` em tudo o que está marcado como confiável.

## 6. Cofre

### 6.1 Conteúdo

O texto em claro é JSON:

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` é a lista de dispositivos confiáveis como os próprios dispositivos a acordaram, dentro do cofre autenticado. Um dispositivo só embrulha a chave do cofre para chaves dessa lista, então a xdc-api não consegue infiltrar uma chave.
- `handoff_key` é a chave pública de dispositivo **do Keel** do dispositivo, usada só para encontrar a caixa de correio de um computador a partir do QR code de entrega dele (seção 8). Cada dispositivo grava a sua própria entrada quando passa a ser confiável. Ela nunca é enviada em claro à xdc-api.
- `servers[].devices` lista os dispositivos da conta que têm o seu próprio pareamento do Keel com esse servidor, e `admins` aqueles cujo pareamento é de administrador (só eles podem delegá-lo a um computador). Um servidor some do cofre quando nenhum dispositivo o tem mais. Os outros dispositivos o mostram em **Em outros dispositivos**, sem acesso: um celular o pareia lendo o QR code do Keel; um computador o recebe de um celular que é administrador nele (seção 8.2), ou o pareia com um código do Keel (seção 1.1 do contrato).
- Nenhuma chave de dispositivo do Keel, id de dispositivo no Keel, papel ou assinatura é gravado no cofre.

### 6.2 Criptografia

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Incluir a versão nos dados associados (AAD) faz com que a xdc-api não consiga apresentar um blob antigo como uma versão mais nova; o app também lembra a versão mais alta que aceitou e recusa qualquer uma menor. Os blobs têm no máximo 128 KiB.

A chave do cofre é embrulhada para a chave de caixa de cada dispositivo confiável:

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Cada registro de embrulho é assinado pelo dispositivo confiável que o fez, e tanto a xdc-api quanto o destinatário conferem essa assinatura:

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

O destinatário só aceita um embrulho de um dispositivo da sua própria lista de dispositivos do cofre (ou, ao entrar, do dispositivo aprovador com quem comparou os códigos).

### 6.3 Troca da chave

Revogar um dispositivo (`DELETE /devices/{id}`) leva uma nova chave do cofre no mesmo pedido: corpo `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` com um embrulho para cada dispositivo confiável restante. A xdc-api o aplica numa só transação e o recusa (`409`) a menos que os embrulhos cubram exatamente os dispositivos confiáveis restantes. O dispositivo revogado conhecia a chave antiga, então tudo o que for gravado depois fica sob a nova. Um dispositivo que sai sozinho (`DELETE /devices/self`) não troca a chave; a próxima revogação troca.

## 7. Adicionar um dispositivo

Um dispositivo novo faz login e fica `pending`. Um dispositivo confiável precisa aprová-lo, depois que o usuário confere que as duas telas mostram os mesmos 6 dígitos. A troca é uma comparação numérica commit-then-reveal (compromisso e depois revelação), então uma xdc-api no meio não consegue escolher chaves que produzam um código igual (ela teria de adivinhar, 1 em um milhão por tentativa):

1. O **dispositivo novo** escolhe `r_new` (16 bytes aleatórios) e envia `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Resposta: `{"link": "al_<24 hex>", "expires"}` (10 minutos).
2. O **dispositivo confiável** lista `GET /links`, o usuário abre o pedido, o dispositivo escolhe `r_old` (16 bytes) e envia `POST /links/{id}/answer {"rand": r_old}`.
3. O **dispositivo novo** consulta `GET /link` até receber o aprovador (`id, sign_key, box_key, name, platform`) e `rand`, e então envia `POST /link/reveal {"reveal": r_new}`. A xdc-api o confere com o compromisso.
4. **Os dois** calculam e mostram

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   O dispositivo confiável confere ele mesmo a revelação com o compromisso antes de mostrar qualquer coisa.
5. Se os códigos forem iguais, o usuário toca em **Aprovar** no dispositivo confiável. Ele acrescenta o dispositivo novo à lista de dispositivos do cofre, grava o cofre e um embrulho assinado para a chave de caixa nova: `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. O dispositivo passa a ser `trusted`. **Recusar** apaga o pedido. O dispositivo novo o mostra como recusado ou expirado e oferece sair ou começar do zero (seção 1, regra 4); abrir de novo a tela da conta inicia um pedido novo.
6. O dispositivo novo lê `GET /vault`, confere se o embrulho está assinado pelo aprovador com quem comparou os códigos e desembrulha a chave do cofre.

## 8. Caixa de correio da entrega

A seção 6.1 do contrato `vigil-pairing.md` não muda: o computador mostra o seu QR code `vigil://delegate`, o celular faz a delegação no Keel e sela o pacote com o segredo `s` desse QR code. A caixa de correio só muda o caminho por onde os bytes selados viajam quando os dois dispositivos são confiáveis na mesma conta:

1. O celular procura no seu cofre um dispositivo cuja `handoff_key` seja igual ao `k` do QR code. Se houver um, ele envia os bytes selados (exatamente o que enviaria por POST para `http://<h>/vigil/handoff`) com `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Caso contrário, ele usa a rede local como antes. Se a caixa de correio falhar, ele volta à rede local.
2. O computador, enquanto o seu QR code está na tela, consulta `GET /mailbox` a cada 3 segundos. A xdc-api devolve `{"messages": [{"id", "from", "created", "body"}]}` e as **apaga** na mesma transação. O computador abre cada corpo com o segredo que só ele e o celular conhecem, confere cada `keel_sig` exatamente como na rede local, depois fixa a chave e faz o seu primeiro pedido assinado ao Keel.

### 8.2 Entrega automática a um computador da conta

Quando o usuário faz login num computador com a mesma conta e o aprova no celular (seção 7, 6 dígitos nas duas telas), o celular lhe entrega os seus servidores sem QR code e sem rede compartilhada:

1. O computador, depois de confiável, grava a sua própria entrada no cofre com `handoff_key` = a sua chave pública de dispositivo do Keel.
2. O celular, enquanto o app está aberto (depois de cada sincronização, pelo menos uma vez por minuto), olha cada computador do cofre que tem uma `handoff_key`. Para cada servidor em que o celular tem um pareamento de **administrador** e o computador ainda não está em `servers[].devices`, ele chama no Keel `POST /api/vigil/v1/devices` com essa chave, nome e plataforma (contrato 6.1, etapa 2). O Keel decide, como sempre; uma delegação não é repetida durante 15 minutos enquanto o computador não a tiver recolhido.
3. Não há segredo de QR neste fluxo, então o celular sela o pacote (o mesmo `{"v":1,"servers":[...]}` com `keel_sig`) para a **chave de caixa** do computador, que ele conhece pelo cofre autenticado:

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. O celular o envia para a caixa de correio do computador. O computador consulta a sua caixa de correio a cada 10 segundos enquanto o app está aberto, abre o pacote com a sua chave de caixa e confere cada `keel_sig` exatamente como diz a etapa 4 do contrato 6.1, depois fixa a chave e faz o seu primeiro pedido assinado ao Keel.

Os servidores em que o celular é só **operador** não podem ser delegados (o Keel recusa): o celular os lista como tal, e o computador os mostra como "abrir no telemóvel para autorizar" (abrir no celular para autorizar); o computador também pode pareá-los ele mesmo com um código do Keel (seção 1.1 do contrato, "Adicionar com código"). O celular mostra uma lista de todas as entregas e o estado de cada uma. Um servidor pareado depois no celular é entregue do mesmo jeito na sincronização seguinte.

Limites: as mensagens expiram depois de **10 minutos**; corpo de no máximo **64 KiB**; no máximo 16 mensagens esperando por caixa de correio; um remetente pode enviar 30 mensagens por hora; `GET /mailbox` 120 vezes por minuto por dispositivo. A xdc-api vê só texto cifrado que não consegue abrir (ela nunca vê `s`).

## 9. Limites contra abuso e registro em log

- Por IP: início e callback do login 30 a cada 15 minutos, troca 20 a cada 15 minutos, pedidos assinados 600 por minuto.
- Por conta: no máximo 20 dispositivos, 3 pendentes ao mesmo tempo (os dispositivos pendentes expiram depois de 24 horas), um pedido de vinculação aberto por dispositivo pendente.
- No app: um cofre guarda no máximo 20 dispositivos e 256 servidores; um `409 version_conflict` é tentado de novo 3 vezes; e-mail de até 254 e senha de até 1024 caracteres.
- Tempos do app: o dispositivo novo e o dispositivo que aprova consultam a vinculação a cada 2 segundos; a tela da conta atualiza os pedidos abertos a cada 10 segundos; um celular sincroniza ao iniciar, depois de qualquer mudança e a cada minuto; um computador sincroniza ao iniciar e depois de mudanças, e confere a sua caixa de correio a cada 10 segundos (a cada 3 segundos enquanto o seu QR code de entrega está na tela). Ainda não há notificações push.
- Log de auditoria (`vigil_audit`): login, dispositivo adicionado, aprovado, recusado, revogado, saiu, cofre gravado, troca da chave, redefinição, conta apagada, mensagem enviada à caixa de correio. Cada linha tem a conta, o dispositivo, o evento, a hora e um HMAC do endereço IP. Texto cifrado, chaves, embrulhos, nonces, códigos e assinaturas nunca são registrados.

## 10. Vetores de teste

`core/tests/vectors/account-v1.json` é gerado por `tools/gen_account_vectors.py` (Python + `cryptography`). O núcleo Rust reproduz cada valor; a xdc-api mantém uma cópia idêntica (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) e reproduz os que ela verifica: a mensagem do pedido e a assinatura, o challenge PKCE, o compromisso da vinculação, a mensagem da assinatura do embrulho e a assinatura.

## 11. Configuração

Servidor: `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET`; para a conta X Delta Core, `XDC_SITE_ENABLED=true` e `ConnectionStrings__Default`. Migrações: `dotnet Xdc.Api.dll migrate vigil`.

App: nenhum. O app da 0.2.0 não se conecta ao servidor da conta. No design anterior, o app usava `https://api.xdeltacore.com` (substituível por `--dart-define=VIGIL_ACCOUNT_URL=...` no momento do build, só em builds de debug).

## 12. Fora da v1

Além de o app não incluir mais a conta, o design deixou de fora:

- O iOS usa por enquanto o mesmo login por loopback; ASWebAuthenticationSession com `vigil://account` está previsto e já é aceito pelo backend.
- Notificações push para pedidos de vinculação e mensagens da caixa de correio (o app faz consultas enquanto está aberto).
- Ligar um login do Google e um login da X Delta Core a uma só conta Vigil.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
