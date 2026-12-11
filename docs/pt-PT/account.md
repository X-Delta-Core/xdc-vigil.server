<p align="right">
<a href="../account.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/account.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/account.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/account.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/account.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-account-pt.svg" width="100%" alt="XDC Vigil · Conta — todos os dispositivos, uma só lista. Conta opcional: lista de servidores cifrada, aprovação de dispositivos, entrega ao computador."/>

# Conta Vigil (especificação, não está na app)

> **Estado: não faz parte da app.** Esta é a especificação do módulo do lado do servidor (`Xdc.Modules.Vigil` na xdc-api) que a app atual não usa desde a 0.2.0. A app não tem conta: nada nela inicia sessão, sincroniza uma lista de servidores nem usa a caixa de correio da conta. O código da conta foi retirado da app e do núcleo Rust. O desenho mantém-se como referência para o módulo do servidor e os seus vetores de teste, e para um possível regresso.
>
> O que a substituiu é a ligação direta telemóvel-computador («Ligar telemóvel» no computador, «Computadores» no telemóvel): sem conta e sem relay, nada guardado nos servidores da X Delta Core. Vê [Fluxos no README da app](../../app/README.md#flows). Tudo o que se segue descreve o desenho e o módulo do servidor, não o comportamento da app hoje.

<img src="../assets/v1/flow-account-pt.svg" width="100%" alt="Conta Vigil: iniciar sessão com Google ou com a conta X Delta Core, o novo dispositivo espera, os dois ecrãs mostram os mesmos 6 dígitos e um dispositivo de confiança aprova-o, a lista de servidores fica cifrada, e o telemóvel entrega servidores ao computador pela caixa de correio da conta."/>

A conta Vigil foi desenhada como **opcional**: sincronizaria a lista de servidores entre os dispositivos do próprio utilizador e permitiria ao telemóvel entregar um servidor ao computador sem estarem na mesma rede. A app funciona por completo sem ela e, desde a 0.2.0, nem sequer a inclui.

O backend é o módulo `vigil` da xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), que ainda está na xdc-api (ativado com `VIGIL_ENABLED`). O cliente era `account.rs` (pedidos e o cliente da conta), `vault.rs` (criptografia do cofre) e `link.rs` (adicionar um dispositivo) no núcleo Rust; estes ficheiros já não existem em `core/src`. Os únicos restos do lado do cliente são os vetores de teste e o seu gerador (secção 10).

## 1. Regras

1. **A conta nunca dá acesso a nenhum servidor.** Um servidor continua a ser adicionado só com um código do Keel (lido como QR code por um telemóvel, ou colado num computador, secção 1.1 do contrato) e com um administrador a aprovar o código de 6 dígitos no Keel (`vigil-pairing.md` no [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server)), ou delegado a um computador por um telemóvel que tem lá o papel de Administrador. Cada dispositivo mantém a sua própria chave Ed25519 do Keel. As chaves do Keel nunca são sincronizadas nem enviadas para a xdc-api.
2. **Conhecimento zero.** A xdc-api guarda a lista de servidores só como texto cifrado, com uma chave do cofre que nunca vê.
3. **Sem bearer tokens de longa duração.** Depois do início de sessão, cada pedido à conta é assinado pela própria chave de conta do dispositivo.
4. **Perder todos os dispositivos é perder o cofre.** Uma recuperação sem nenhum dispositivo cria um cofre novo e vazio. A app avisa antes de o fazer.

O que a xdc-api pode ver: que existe uma conta para uma conta Google ou X Delta Core (guardada só como um HMAC do fornecedor e do sujeito), as chaves públicas, os nomes e as plataformas dos dispositivos, quando foram vistos pela última vez, o tamanho e a versão do texto cifrado do cofre, e os tamanhos e as horas das mensagens da caixa de correio. Não pode ver nomes, URLs ou chaves de servidores, nem nada dentro do cofre ou de uma entrega.

O que uma xdc-api maliciosa ou comprometida pode fazer: recusar o serviço, apagar o cofre, ou repetir um cofre antigo (a app recusa uma versão ou época inferior à mais alta que viu desde que iniciou sessão). Não pode ler o cofre, acrescentar um dispositivo seu sem uma pessoa comparar 6 dígitos em dois ecrãs, nem dar a nenhum dispositivo acesso a um servidor.

## 2. Chaves em cada dispositivo

| Chave | Algoritmo | Para que serve | Onde fica |
|---|---|---|---|
| Chave de dispositivo do Keel | Ed25519 | Assina os pedidos ao Keel (contrato de emparelhamento). Sem alterações. | Cofre de chaves da plataforma |
| Chave de conta | Ed25519 | Assina cada pedido à conta. Separada da chave do Keel, para que a xdc-api não consiga ligar um dispositivo aos seus servidores Keel. | Cofre de chaves da plataforma |
| Chave de caixa | X25519 | Recebe a chave do cofre. | Cofre de chaves da plataforma |
| Chave do cofre | 32 bytes aleatórios | Cifra a lista de servidores. A mesma em todos os dispositivos de confiança. | Cofre de chaves da plataforma |

Todas as sementes são geradas no núcleo Rust a partir do CSPRNG do sistema operativo e entregues ao Dart para serem seladas pelo `flutter_secure_storage` (Keychain, Android Keystore, DPAPI). A semente de dispositivo do Keel só é desselada durante uma chamada. As chaves da conta e a chave do cofre ficam na memória da app enquanto o utilizador tem a sessão iniciada, e são descartadas ao terminar a sessão.

## 3. Início de sessão

Dois fornecedores: **Google** (navegador do sistema, secção 3.1) e a **conta X Delta Core** (`xdc`, e-mail e password, secção 3.2). `GET /auth/providers` lista os que estão configurados.

### 3.1 Google (navegador do sistema, PKCE)

A app nunca vê uma password ou um token da Google. Usa a Google através da xdc-api no **navegador do sistema**, com um par PKCE ao nível da app, como no RFC 8252:

1. A app cria `verifier` (32 bytes aleatórios, base64url) e `challenge = base64url(SHA-256(verifier))`. Arranca um recetor loopback de uso único em `http://127.0.0.1:<random port>/vigil-account` (RFC 8252, secção 7.3).
2. Abre `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` no navegador do sistema.
3. A xdc-api corre o fluxo OAuth da própria Google (com o seu próprio state, cookie de ligação, PKCE e nonce, scope `openid`) com o cliente **Vigil** dedicado `VIGIL_GOOGLE_CLIENT_ID`. URI de redirecionamento: `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. Em caso de sucesso, a xdc-api encontra ou cria a conta para `(provider, sub)` e redireciona para `<return>?code=<64 hex>` (ou `?error=sign_in_failed`). O código é válido durante 60 segundos e uma só vez.
5. A app chama `POST /api/vigil/auth/exchange`, **assinado com a sua nova chave de conta** (secção 4, `X-Vigil-Device` = a chave pública da conta), com o corpo:

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

A xdc-api verifica o código, `SHA-256(verifier)` contra o challenge guardado, que `sign_key` é igual ao cabeçalho, verifica a assinatura, e confirma que as duas chaves são válidas (ponto Ed25519 que não é de ordem pequena, chave X25519 que não é só zeros). Responde:

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- O **primeiro** dispositivo de uma conta, ou o primeiro depois de todos os dispositivos de confiança terem sido removidos, fica `trusted` e cria um cofre novo (secção 6). Se existia um cofre antigo sem nenhum dispositivo de confiança, a xdc-api apaga-o primeiro.
- Qualquer outro dispositivo fica `pending` até um dispositivo de confiança o aprovar (secção 7).

Valores de `return` aceites: `http://127.0.0.1:<1024..65535>/vigil-account` e `vigil://account`.

### 3.2 Conta X Delta Core (e-mail e password)

`POST /api/vigil/auth/password`, assinado como `/auth/exchange`, corpo `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. A xdc-api corre as verificações de início de sessão do próprio site (hash da password, limites por IP e por e-mail, contas desativadas, e o código de 6 dígitos quando a conta tem verificação em dois passos) e responde como `/auth/exchange`. Erros: `401 invalid_credentials` (o mesmo para um e-mail desconhecido, uma password errada ou uma conta desativada), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. A password só vai para a xdc-api por TLS e nunca é guardada nem registada pela app ou pelo módulo.

As contas são separadas por fornecedor: uma conta Google e uma conta X Delta Core são duas contas Vigil, mesmo com o mesmo e-mail. O módulo Vigil não guarda nenhum e-mail nem nome para a conta, só um HMAC de `(provider, subject)`.

## 4. Pedidos à conta assinados

Cada pedido depois do início de sessão leva:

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

A xdc-api rejeita o pedido (`401 invalid_signature`) se o relógio diferir mais de 60 segundos, se o nonce tiver sido usado por esse dispositivo nos últimos 10 minutos, se o dispositivo for desconhecido, ou se a assinatura falhar. As assinaturas são verificadas com verificação estrita. O base64url é sempre sem padding.

## 5. Endpoints

Os erros são `{"error": "<code>", "reference": "<request id>"}`. Os corpos são JSON, salvo indicação em contrário. Os corpos dos pedidos estão limitados a 256 KiB (caixa de correio: 64 KiB).

| Método e caminho | Quem | O que faz |
|---|---|---|
| `GET /auth/providers` | qualquer pessoa | `{"providers": ["google", "xdc"]}` (só os configurados). |
| `GET /auth/{p}/start` | qualquer pessoa | Secção 3. |
| `GET /auth/{p}/callback` | fornecedor | Secção 3. |
| `POST /auth/exchange` | novo dispositivo | Secção 3.1. |
| `POST /auth/password` | novo dispositivo | Secção 3.2. |
| `GET /account` | qualquer dispositivo | Este dispositivo, todos os dispositivos (`id, name, platform, state, sign_key, box_key, created, last_seen`) e `vault: {version, epoch, updated}`. |
| `POST /account/reset` | qualquer dispositivo | Corpo `{"confirm": "reset"}`. Recuperação: apaga o cofre, todos os outros dispositivos, ligações e caixas de correio; este dispositivo passa a ser o único de confiança, com uma nova época. |
| `DELETE /account` | de confiança | Apaga a conta e tudo o que está nela. |
| `DELETE /devices/self` | qualquer dispositivo | Este dispositivo sai da conta. |
| `DELETE /devices/{id}` | de confiança | Revoga outro dispositivo e roda a chave do cofre (secção 6.3). |
| `GET /vault` | de confiança | `{"version", "epoch", "blob", "wrap"}`: o texto cifrado e o registo de embrulho deste dispositivo para a época atual (ou `null`). |
| `PUT /vault` | de confiança | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. Caso contrário, `409 version_conflict`: a app volta a ler, junta e tenta de novo. |
| `POST /link` | pendente | Secção 7. |
| `GET /link` | pendente | Secção 7. |
| `POST /link/reveal` | pendente | Secção 7. |
| `GET /links` | de confiança | Pedidos de ligação abertos. |
| `POST /links/{id}/answer` | de confiança | Secção 7. |
| `GET /links/{id}` | de confiança | Secção 7. |
| `POST /links/{id}/approve` | de confiança | Secção 7. |
| `POST /links/{id}/reject` | de confiança | Secção 7. |
| `POST /mailbox/{device}` | de confiança | Secção 8. |
| `GET /mailbox` | de confiança | Secção 8. |

Todos os caminhos estão sob `/api/vigil`. Um dispositivo `pending` recebe `403 device_pending` em tudo o que está marcado como de confiança.

## 6. Cofre

### 6.1 Conteúdo

O texto em claro é JSON:

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` é a lista de dispositivos de confiança tal como os próprios dispositivos a acordaram, dentro do cofre autenticado. Um dispositivo só embrulha a chave do cofre para chaves desta lista, por isso a xdc-api não consegue introduzir uma chave.
- `handoff_key` é a chave pública de dispositivo **do Keel** do dispositivo, usada só para encontrar a caixa de correio de um computador a partir do seu QR code de entrega (secção 8). Cada dispositivo escreve a sua própria entrada quando passa a ser de confiança. Nunca é enviada em claro para a xdc-api.
- `servers[].devices` lista os dispositivos da conta que têm o seu próprio emparelhamento com o Keel para esse servidor, e `admins` aqueles cujo emparelhamento é Administrador (só eles o podem delegar a um computador). Um servidor desaparece do cofre quando nenhum dispositivo o tem. Os outros dispositivos mostram-no em **Noutros dispositivos**, sem acesso: um telemóvel emparelha-o lendo o QR code do Keel; um computador recebe-o de um telemóvel que é lá Administrador (secção 8.2), ou emparelha-o com um código do Keel (secção 1.1 do contrato).
- Nenhuma chave de dispositivo do Keel, id de dispositivo no Keel, papel ou assinatura é alguma vez escrito no cofre.

### 6.2 Cifra

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Ligar a versão aos AAD significa que a xdc-api não consegue apresentar um blob antigo como uma versão mais recente; a app também se lembra da versão mais alta que aceitou e recusa tudo o que for inferior. Os blobs têm no máximo 128 KiB.

A chave do cofre é embrulhada para a chave de caixa de cada dispositivo de confiança:

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Cada registo de embrulho é assinado pelo dispositivo de confiança que o fez, e a xdc-api e o destinatário verificam ambos essa assinatura:

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

O destinatário só aceita um embrulho de um dispositivo que esteja na sua própria lista de dispositivos do cofre (ou, ao entrar, do dispositivo que aprova com quem comparou os códigos).

### 6.3 Rotação

Revogar um dispositivo (`DELETE /devices/{id}`) leva uma nova chave do cofre no mesmo pedido: corpo `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` com um embrulho para cada dispositivo de confiança que fica. A xdc-api aplica-o numa só transação e recusa-o (`409`) a menos que os embrulhos cubram exatamente os dispositivos de confiança que ficam. O dispositivo revogado conhecia a chave antiga, por isso tudo o que é escrito depois fica com a nova. Um dispositivo que termina a própria sessão (`DELETE /devices/self`) não faz rotação; a revogação seguinte faz.

## 7. Adicionar um dispositivo

Um novo dispositivo inicia sessão e fica `pending`. Um dispositivo de confiança tem de o aprovar, depois de o utilizador confirmar que os dois ecrãs mostram os mesmos 6 dígitos. A troca é uma comparação numérica do tipo compromisso e depois revelação (commit-then-reveal), por isso uma xdc-api no meio não consegue escolher chaves que produzam um código coincidente (teria de adivinhar, 1 em um milhão por tentativa):

1. O **novo dispositivo** escolhe `r_new` (16 bytes aleatórios) e envia `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Resposta: `{"link": "al_<24 hex>", "expires"}` (10 minutos).
2. O **dispositivo de confiança** lista `GET /links`, o utilizador abre o pedido, e o dispositivo escolhe `r_old` (16 bytes) e envia `POST /links/{id}/answer {"rand": r_old}`.
3. O **novo dispositivo** consulta `GET /link` até receber o dispositivo que aprova (`id, sign_key, box_key, name, platform`) e `rand`, e depois envia `POST /link/reveal {"reveal": r_new}`. A xdc-api verifica-o contra o compromisso.
4. **Ambos** calculam e mostram

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   O dispositivo de confiança verifica ele próprio a revelação contra o compromisso antes de mostrar o que quer que seja.
5. Se os códigos coincidirem, o utilizador toca em **Aprovar** no dispositivo de confiança. Este acrescenta o novo dispositivo à lista de dispositivos do cofre, escreve o cofre e um embrulho assinado para a nova chave de caixa: `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. O dispositivo passa a `trusted`. **Recusar** apaga o pedido. O novo dispositivo mostra-o como recusado ou expirado e oferece terminar a sessão ou começar do zero (secção 1, regra 4); abrir de novo o ecrã da conta inicia um novo pedido.
6. O novo dispositivo lê `GET /vault`, verifica que o embrulho está assinado pelo dispositivo que aprova com quem comparou os códigos, e desembrulha a chave do cofre.

## 8. Caixa de correio de entrega

A secção 6.1 do contrato `vigil-pairing.md` não muda: o computador mostra o seu QR code `vigil://delegate`, o telemóvel delega no Keel e sela o pacote com o segredo `s` desse QR code. A caixa de correio só muda a forma como os bytes selados viajam quando os dois dispositivos são de confiança na mesma conta:

1. O telemóvel procura no seu cofre um dispositivo cuja `handoff_key` seja igual ao `k` do QR code. Se houver um, envia os bytes selados (exatamente o que enviaria por POST para `http://<h>/vigil/handoff`) com `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Caso contrário, usa a rede local como antes. Se a caixa de correio falhar, volta à rede local.
2. O computador, enquanto o seu QR code está no ecrã, consulta `GET /mailbox` a cada 3 segundos. A xdc-api devolve `{"messages": [{"id", "from", "created", "body"}]}` e **apaga-as** na mesma transação. O computador abre cada corpo com o segredo que só ele e o telemóvel conhecem, verifica cada `keel_sig` exatamente como na rede local, e depois fixa a chave e faz o seu primeiro pedido assinado ao Keel.

### 8.2 Entrega automática a um computador da conta

Quando o utilizador inicia sessão num computador com a mesma conta e o aprova no telemóvel (secção 7, 6 dígitos nos dois ecrãs), o telemóvel entrega-lhe os seus servidores sem QR code e sem rede partilhada:

1. O computador, quando passa a ser de confiança, escreve a sua própria entrada no cofre com `handoff_key` = a sua chave pública de dispositivo do Keel.
2. O telemóvel, enquanto a app está aberta (depois de cada sincronização, pelo menos uma vez por minuto), olha para cada computador do cofre que tem uma `handoff_key`. Para cada servidor onde o telemóvel tem um emparelhamento de **Administrador** e o computador ainda não está em `servers[].devices`, chama `POST /api/vigil/v1/devices` no Keel com essa chave, nome e plataforma (passo 2 do contrato 6.1). O Keel decide, como sempre; uma delegação não é repetida durante 15 minutos enquanto o computador não a recolher.
3. Não há segredo de QR code neste fluxo, por isso o telemóvel sela o pacote (o mesmo `{"v":1,"servers":[...]}` com `keel_sig`) para a **chave de caixa** do computador, que conhece a partir do cofre autenticado:

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. O telemóvel envia-o para a caixa de correio do computador. O computador consulta a sua caixa de correio a cada 10 segundos enquanto a app está aberta, abre o pacote com a sua chave de caixa e verifica cada `keel_sig` exatamente como diz o passo 4 do contrato 6.1, e depois fixa a chave e faz o seu primeiro pedido assinado ao Keel.

Os servidores onde o telemóvel é só **Operador** não podem ser delegados (o Keel recusa): o telemóvel lista-os como tal, e o computador mostra-os como «abrir no telemóvel para autorizar»; o computador também os pode emparelhar ele próprio com um código do Keel (secção 1.1 do contrato, «Adicionar com código»). O telemóvel mostra uma lista de todas as entregas e do seu estado. Um servidor emparelhado mais tarde no telemóvel é entregue da mesma forma na sincronização seguinte.

Limites: as mensagens expiram ao fim de **10 minutos**; corpo com no máximo **64 KiB**; no máximo 16 mensagens à espera por caixa de correio; um remetente pode enviar 30 mensagens por hora; `GET /mailbox` 120 vezes por minuto por dispositivo. A xdc-api só vê texto cifrado que não consegue abrir (nunca vê `s`).

## 9. Limites contra abuso e registos

- Por IP: início e callback do início de sessão 30 por 15 minutos, troca 20 por 15 minutos, pedidos assinados 600 por minuto.
- Por conta: no máximo 20 dispositivos, 3 pendentes ao mesmo tempo (os dispositivos pendentes expiram ao fim de 24 horas), uma ligação aberta por dispositivo pendente.
- Na app: um cofre tem no máximo 20 dispositivos e 256 servidores; um `409 version_conflict` é tentado de novo 3 vezes; e-mail até 254 e password até 1024 caracteres.
- Tempos da app: o novo dispositivo e o dispositivo que aprova consultam a ligação a cada 2 segundos; o ecrã da conta atualiza os pedidos abertos a cada 10 segundos; um telemóvel sincroniza ao arrancar, depois de cada alteração e a cada minuto; um computador sincroniza ao arrancar e depois de alterações, e verifica a sua caixa de correio a cada 10 segundos (a cada 3 segundos enquanto o seu QR code de entrega está no ecrã). Ainda não há notificações push.
- Registo de auditoria (`vigil_audit`): início de sessão, dispositivo acrescentado, aprovado, recusado, revogado, sessão terminada, cofre escrito, rotação, reposição, conta apagada, mensagem enviada para a caixa de correio. Cada linha tem a conta, o dispositivo, o evento, a hora e um HMAC do endereço IP. Texto cifrado, chaves, embrulhos, nonces, códigos e assinaturas nunca são registados.

## 10. Vetores de teste

`core/tests/vectors/account-v1.json` é gerado por `tools/gen_account_vectors.py` (Python + `cryptography`). O núcleo Rust reproduz cada valor; a xdc-api mantém uma cópia idêntica (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) e reproduz os que verifica: a mensagem e a assinatura do pedido, o challenge PKCE, o compromisso da ligação, a mensagem e a assinatura do embrulho.

## 11. Configuração

Servidor: `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET`; para a conta X Delta Core, `XDC_SITE_ENABLED=true` e `ConnectionStrings__Default`. Migrações: `dotnet Xdc.Api.dll migrate vigil`.

App: nenhuma. A app 0.2.0 não se liga ao servidor de contas. No desenho anterior a app usava `https://api.xdeltacore.com` (substituível por um `--dart-define=VIGIL_ACCOUNT_URL=...` em tempo de compilação, só em compilações de depuração).

## 12. Fora da v1

Além de a app já não incluir a conta, o desenho deixou de fora:

- Por agora, o iOS usa o mesmo início de sessão por loopback; o ASWebAuthenticationSession com `vigil://account` está previsto e já é aceite pelo backend.
- Notificações push para pedidos de ligação e mensagens da caixa de correio (a app consulta enquanto está aberta).
- Ligar um início de sessão Google e um X Delta Core a uma só conta Vigil.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
