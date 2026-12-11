<p align="right">
<a href="../account.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/account.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/account.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/account.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/account.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-account-fr.svg" width="100%" alt="XDC Vigil · Compte — tous les appareils, une seule liste. Compte facultatif : liste des serveurs chiffrée, approbation des appareils, transmission à l'ordinateur."/>

# Compte Vigil (spécification, absent de l'app)

> **Statut : ne fait pas partie de l'app.** Ceci est la spécification du module côté serveur (`Xdc.Modules.Vigil` dans xdc-api) que l'app actuelle n'utilise plus depuis la 0.2.0. L'app n'a pas de compte : rien en elle ne se connecte, ne synchronise une liste de serveurs ni n'utilise la boîte aux lettres du compte. Le code du compte a été retiré de l'app et du cœur Rust. Le design est conservé comme référence pour le module serveur et ses vecteurs de test, et pour un éventuel retour.
>
> Ce qui l'a remplacé est le lien direct téléphone-ordinateur (« Ligar telemóvel » sur l'ordinateur, « Computadores » sur le téléphone) : aucun compte et aucun relais, rien n'est stocké sur les serveurs de X Delta Core. Voir [Flux dans le README de l'app](../../app/README.md#flows). Tout ce qui suit décrit le design et le module serveur, pas le comportement actuel de l'app.
<img src="../assets/v1/flow-account-fr.svg" width="100%" alt="Compte Vigil : connexion avec Google ou le compte X Delta Core, le nouvel appareil attend, les deux écrans affichent les mêmes 6 chiffres et un appareil de confiance l'approuve, la liste des serveurs reste chiffrée, et le téléphone transmet des serveurs à l'ordinateur par la boîte aux lettres du compte."/>

Le compte Vigil a été conçu comme **facultatif** : il aurait synchronisé la liste des serveurs entre les appareils de l'utilisateur et permis au téléphone de transmettre un serveur à l'ordinateur sans être sur le même réseau. L'app fonctionne entièrement sans lui et, depuis la 0.2.0, elle ne l'inclut plus du tout.

Le backend est le module `vigil` de xdc-api (`/api/vigil`, ASP.NET Core, PostgreSQL), qui est toujours dans xdc-api (activé avec `VIGIL_ENABLED`). Le client était `account.rs` (les requêtes et le client du compte), `vault.rs` (la cryptographie du coffre-fort) et `link.rs` (l'ajout d'un appareil) dans le cœur Rust ; ces fichiers n'existent plus dans `core/src`. Les seuls restes côté client sont les vecteurs de test et leur générateur (section 10).

## 1. Règles

1. **Le compte ne donne jamais accès à aucun serveur.** Un serveur n'est toujours ajouté qu'avec un code de Keel (scanné comme code QR par un téléphone, ou collé sur un ordinateur, section 1.1 du contrat) et un administrateur qui approuve le code à 6 chiffres dans Keel (`vigil-pairing.md` dans [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server)), ou délégué à un ordinateur par un téléphone qui y détient le rôle administrateur. Chaque appareil garde sa propre clé Ed25519 de Keel. Les clés de Keel ne sont jamais synchronisées et jamais envoyées à xdc-api.
2. **Zéro connaissance.** xdc-api ne conserve la liste des serveurs que sous forme de texte chiffré, avec une clé de coffre-fort qu'il ne voit jamais.
3. **Aucun jeton porteur de longue durée.** Après la connexion, chaque requête du compte est signée par la propre clé de compte de l'appareil.
4. **Perdre tous les appareils fait perdre le coffre-fort.** Une récupération sans aucun appareil crée un nouveau coffre-fort, vide. L'app le dit avant de le faire.

Ce que xdc-api peut voir : qu'un compte existe pour un compte Google ou X Delta Core (conservé uniquement sous forme de HMAC du fournisseur et du sujet), les clés publiques, noms et plateformes des appareils, la dernière fois qu'ils ont été vus, la taille et la version du texte chiffré du coffre-fort, ainsi que la taille et l'heure des messages de la boîte aux lettres. Il ne peut voir ni noms de serveurs, ni URL, ni clés, ni rien de ce qui se trouve dans le coffre-fort ou dans une transmission.

Ce qu'un xdc-api malveillant ou compromis peut faire : refuser le service, supprimer le coffre-fort, ou rejouer un ancien coffre-fort (l'app refuse une version ou une époque inférieure à la plus élevée qu'elle a vue depuis sa connexion). Il ne peut pas lire le coffre-fort, ajouter son propre appareil sans qu'une personne compare 6 chiffres sur deux écrans, ni donner à un appareil l'accès à un serveur.

## 2. Clés sur chaque appareil

| Clé | Algorithme | Rôle | Stockage |
|---|---|---|---|
| Clé d'appareil Keel | Ed25519 | Signe les requêtes vers Keel (contrat d'appairage). Inchangée. | Coffre de clés de la plateforme |
| Clé de compte | Ed25519 | Signe chaque requête du compte. Distincte de la clé Keel, pour que xdc-api ne puisse pas relier un appareil à ses serveurs Keel. | Coffre de clés de la plateforme |
| Clé de boîte | X25519 | Reçoit la clé du coffre-fort. | Coffre de clés de la plateforme |
| Clé du coffre-fort | 32 octets aléatoires | Chiffre la liste des serveurs. La même sur chaque appareil de confiance. | Coffre de clés de la plateforme |

Toutes les graines sont générées dans le cœur Rust à partir du CSPRNG du système et confiées à Dart pour être scellées par `flutter_secure_storage` (Keychain, Android Keystore, DPAPI). La graine d'appareil Keel n'est descellée que le temps d'un appel. Les clés du compte et la clé du coffre-fort restent dans la mémoire de l'app tant que l'utilisateur est connecté, et sont effacées à la déconnexion.

## 3. Connexion

Deux fournisseurs : **Google** (navigateur du système, section 3.1) et le **compte X Delta Core** (`xdc`, e-mail et mot de passe, section 3.2). `GET /auth/providers` liste ceux qui sont configurés.

### 3.1 Google (navigateur du système, PKCE)

L'app ne voit jamais de mot de passe ni de jeton Google. Elle utilise Google par l'intermédiaire de xdc-api dans le **navigateur du système**, avec une paire PKCE propre à l'app, comme dans la RFC 8252 :

1. L'app crée `verifier` (32 octets aléatoires, base64url) et `challenge = base64url(SHA-256(verifier))`. Elle démarre un écouteur de bouclage à usage unique sur `http://127.0.0.1:<random port>/vigil-account` (RFC 8252 section 7.3).
2. Elle ouvre `GET /api/vigil/auth/google/start?challenge=<challenge>&return=<loopback URL>` dans le navigateur du système.
3. xdc-api exécute le propre flux OAuth de Google (son propre state, cookie de liaison, PKCE et nonce, portée `openid`) avec le client dédié **Vigil** `VIGIL_GOOGLE_CLIENT_ID`. URI de redirection : `https://api.xdeltacore.com/api/vigil/auth/google/callback`.
4. En cas de succès, xdc-api trouve ou crée le compte pour `(provider, sub)` et redirige vers `<return>?code=<64 hex>` (ou `?error=sign_in_failed`). Le code est valable 60 secondes et une seule fois.
5. L'app appelle `POST /api/vigil/auth/exchange`, **signé avec sa nouvelle clé de compte** (section 4, `X-Vigil-Device` = la clé publique du compte), avec le corps :

```json
{"code": "<64 hex>", "verifier": "<verifier>", "sign_key": "<Ed25519 public key>", "box_key": "<X25519 public key>", "name": "Pixel 9 do Leon", "platform": "android"}
```

xdc-api vérifie le code, `SHA-256(verifier)` par rapport au challenge conservé, que `sign_key` est égale à l'en-tête et vérifie la signature, et que les deux clés sont valides (point Ed25519 qui n'est pas d'ordre faible, clé X25519 qui n'est pas entièrement nulle). Il répond :

```json
{"account": "<uuid>", "device": "ad_<24 hex>", "state": "trusted" | "pending", "vault": {"version": 0, "epoch": 1}}
```

- Le **premier** appareil d'un compte, ou le premier après la suppression de tous les appareils de confiance, est `trusted` et crée un nouveau coffre-fort (section 6). S'il existait un ancien coffre-fort sans plus aucun appareil de confiance, xdc-api le supprime d'abord.
- Tout autre appareil est `pending` jusqu'à ce qu'un appareil de confiance l'approuve (section 7).

Valeurs de `return` acceptées : `http://127.0.0.1:<1024..65535>/vigil-account` et `vigil://account`.

### 3.2 Compte X Delta Core (e-mail et mot de passe)

`POST /api/vigil/auth/password`, signé comme `/auth/exchange`, corps `{"email", "password", "totp"?, "sign_key", "box_key", "name", "platform"}`. xdc-api exécute les propres vérifications de connexion du site (hash du mot de passe, limites par IP et par e-mail, comptes désactivés, et le code à 6 chiffres quand le compte a la validation en deux étapes) et répond comme `/auth/exchange`. Erreurs : `401 invalid_credentials` (la même pour un e-mail inconnu, un mauvais mot de passe ou un compte désactivé), `401 totp_required`, `401 invalid_totp`, `429 rate_limit`. Le mot de passe ne va qu'à xdc-api par TLS et n'est jamais conservé ni journalisé par l'app ou le module.

Les comptes sont séparés par fournisseur : un compte Google et un compte X Delta Core sont deux comptes Vigil, même avec le même e-mail. Le module Vigil ne conserve ni e-mail ni nom pour le compte, seulement un HMAC de `(provider, subject)`.

## 4. Requêtes signées du compte

Chaque requête après la connexion porte :

| En-tête | Valeur |
|---|---|
| `X-Vigil-Device` | identifiant de l'appareil dans le compte (`ad_…`) ; pour `/auth/exchange`, la clé publique du compte |
| `X-Vigil-Time` | secondes Unix |
| `X-Vigil-Nonce` | 16 octets aléatoires, base64url |
| `X-Vigil-Signature` | signature Ed25519, base64url |

Message signé (le format des requêtes Keel avec sa propre étiquette, pour qu'une signature destinée à l'un ne puisse jamais servir à l'autre) :

```
"XDC-VIGIL-ACCOUNT-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

xdc-api rejette la requête (`401 invalid_signature`) si l'horloge diffère de plus de 60 secondes, si le nonce a été utilisé par cet appareil au cours des 10 dernières minutes, si l'appareil est inconnu ou si la signature échoue. Les signatures sont vérifiées en mode strict. Le base64url est toujours sans remplissage.

## 5. Points d'accès

Les erreurs sont `{"error": "<code>", "reference": "<request id>"}`. Les corps sont en JSON sauf indication contraire. Les corps de requête sont plafonnés à 256 Kio (boîte aux lettres : 64 Kio).

| Méthode et chemin | Qui | Ce qu'il fait |
|---|---|---|
| `GET /auth/providers` | n'importe qui | `{"providers": ["google", "xdc"]}` (uniquement ceux qui sont configurés). |
| `GET /auth/{p}/start` | n'importe qui | Section 3. |
| `GET /auth/{p}/callback` | fournisseur | Section 3. |
| `POST /auth/exchange` | nouvel appareil | Section 3.1. |
| `POST /auth/password` | nouvel appareil | Section 3.2. |
| `GET /account` | tout appareil | Cet appareil, tous les appareils (`id, name, platform, state, sign_key, box_key, created, last_seen`) et `vault: {version, epoch, updated}`. |
| `POST /account/reset` | tout appareil | Corps `{"confirm": "reset"}`. Récupération : supprime le coffre-fort, tous les autres appareils, les liaisons et les boîtes aux lettres ; cet appareil devient le seul appareil de confiance, avec une nouvelle époque. |
| `DELETE /account` | de confiance | Supprime le compte et tout ce qu'il contient. |
| `DELETE /devices/self` | tout appareil | Cet appareil quitte le compte. |
| `DELETE /devices/{id}` | de confiance | Révoque un autre appareil et fait tourner la clé du coffre-fort (section 6.3). |
| `GET /vault` | de confiance | `{"version", "epoch", "blob", "wrap"}` : le texte chiffré et l'enveloppe de cet appareil pour l'époque en cours (ou `null`). |
| `PUT /vault` | de confiance | `{"version": current + 1, "epoch": current, "blob", "wraps"?: [...]}`. Sinon `409 version_conflict` : l'app relit, fusionne et réessaie. |
| `POST /link` | en attente | Section 7. |
| `GET /link` | en attente | Section 7. |
| `POST /link/reveal` | en attente | Section 7. |
| `GET /links` | de confiance | Demandes de liaison ouvertes. |
| `POST /links/{id}/answer` | de confiance | Section 7. |
| `GET /links/{id}` | de confiance | Section 7. |
| `POST /links/{id}/approve` | de confiance | Section 7. |
| `POST /links/{id}/reject` | de confiance | Section 7. |
| `POST /mailbox/{device}` | de confiance | Section 8. |
| `GET /mailbox` | de confiance | Section 8. |

Tous les chemins se trouvent sous `/api/vigil`. Un appareil `pending` reçoit `403 device_pending` pour tout ce qui est marqué « de confiance ».

## 6. Coffre-fort

### 6.1 Contenu

Le texte en clair est du JSON :

```json
{"v": 1,
 "devices": [{"id": "ad_…", "name": "…", "platform": "android", "sign_key": "…", "box_key": "…", "handoff_key": "…"}],
 "servers": [{"id": "<Keel server id>", "name": "…", "url": "https://…", "keel_key": "…", "kind": "mac-mini", "devices": ["ad_…"], "admins": ["ad_…"]}]}
```

- `devices` est la liste des appareils de confiance telle que les appareils eux-mêmes l'ont convenue, à l'intérieur du coffre-fort authentifié. Un appareil n'enveloppe la clé du coffre-fort que pour les clés de cette liste, de sorte que xdc-api ne peut pas y glisser une clé.
- `handoff_key` est la clé publique d'appareil **Keel** de l'appareil, utilisée uniquement pour trouver la boîte aux lettres d'un ordinateur à partir de son code QR de transmission (section 8). Chaque appareil écrit sa propre entrée dès qu'il est de confiance. Elle n'est jamais envoyée en clair à xdc-api.
- `servers[].devices` liste les appareils du compte qui détiennent leur propre appairage Keel pour ce serveur, et `admins` ceux dont l'appairage est administrateur (eux seuls peuvent le déléguer à un ordinateur). Un serveur disparaît du coffre-fort quand plus aucun appareil ne le détient. Les autres appareils l'affichent sous **Sur d'autres appareils**, sans accès : un téléphone l'appaire en scannant le code QR de Keel ; un ordinateur le reçoit d'un téléphone qui y est administrateur (section 8.2), ou l'appaire avec un code de Keel (section 1.1 du contrat).
- Aucune clé d'appareil Keel, aucun identifiant d'appareil chez Keel, aucun rôle ni aucune signature n'est jamais écrit dans le coffre-fort.

### 6.2 Chiffrement

```
data key  = HKDF-SHA256(ikm = vault key, salt = none, info = "XDC-VIGIL-VAULT-DATA-v1")
AAD       = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
blob      = 12-byte random nonce || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
```

Lier la version dans l'AAD signifie que xdc-api ne peut pas présenter un ancien blob comme une version plus récente ; l'app retient aussi la version la plus élevée qu'elle a acceptée et refuse toute version inférieure. Les blobs font au plus 128 Kio.

La clé du coffre-fort est enveloppée pour la clé de boîte de chaque appareil de confiance :

```
eph       = new X25519 key pair
shared    = X25519(eph private, recipient box key)          (all-zero result is refused)
wrap key  = HKDF-SHA256(ikm = shared, salt = eph public || recipient box key,
                        info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
wrapped   = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = recipient box key)   (92 bytes)
```

Chaque enveloppe est signée par l'appareil de confiance qui l'a créée, et xdc-api comme le destinataire vérifient cette signature :

```json
{"device": "<recipient>", "epoch": 1, "wrapped": "<base64url>", "by": "<signer device>", "sig": "<base64url>"}
```

```
sig = Ed25519(signer account key, "XDC-VIGIL-WRAP-SIG-v1\n" + account + "\n" + recipient + "\n" + epoch + "\n" + base64url(wrapped))
```

Le destinataire n'accepte une enveloppe que d'un appareil figurant dans sa propre liste d'appareils du coffre-fort (ou, lorsqu'il rejoint le compte, de l'approbateur avec lequel il a comparé les codes).

### 6.3 Rotation

Révoquer un appareil (`DELETE /devices/{id}`) transporte une nouvelle clé de coffre-fort dans la même requête : corps `{"epoch": current + 1, "vault": {"version": current + 1, "blob"}, "wraps": [...]}` avec une enveloppe pour chaque appareil de confiance restant. xdc-api l'applique en une seule transaction et la refuse (`409`) si les enveloppes ne couvrent pas exactement les appareils de confiance restants. L'appareil révoqué connaissait l'ancienne clé, donc tout ce qui est écrit ensuite l'est avec la nouvelle. Un appareil qui se déconnecte lui-même (`DELETE /devices/self`) ne déclenche pas de rotation ; la prochaine révocation le fait.

## 7. Ajout d'un appareil

Un nouvel appareil se connecte et est `pending`. Un appareil de confiance doit l'approuver, après que l'utilisateur a vérifié que les deux écrans affichent les mêmes 6 chiffres. L'échange est une comparaison numérique de type engagement puis révélation (commit-then-reveal), de sorte qu'un xdc-api placé au milieu ne peut pas choisir des clés qui produisent un code identique (il devrait deviner, 1 chance sur un million par tentative) :

1. Le **nouvel appareil** choisit `r_new` (16 octets aléatoires) et envoie `POST /link {"commit": base64url(SHA-256("XDC-VIGIL-LINK-COMMIT-v1" || r_new))}`. Réponse : `{"link": "al_<24 hex>", "expires"}` (10 minutes).
2. L'**appareil de confiance** liste `GET /links`, l'utilisateur ouvre la demande, l'appareil choisit `r_old` (16 octets) et envoie `POST /links/{id}/answer {"rand": r_old}`.
3. Le **nouvel appareil** interroge `GET /link` jusqu'à obtenir l'approbateur (`id, sign_key, box_key, name, platform`) et `rand`, puis envoie `POST /link/reveal {"reveal": r_new}`. xdc-api le vérifie par rapport à l'engagement.
4. **Les deux** calculent et affichent

```
sas = (first 4 bytes of SHA-256("XDC-VIGIL-LINK-v1\n" + account + "\n" + link + "\n"
        || new sign_key || new box_key || approver sign_key || approver box_key || r_new || r_old)
       as big-endian uint32) mod 1 000 000, zero-padded to 6 digits
```

   L'appareil de confiance vérifie lui-même la révélation par rapport à l'engagement avant d'afficher quoi que ce soit.
5. Si les codes correspondent, l'utilisateur touche **Approuver** sur l'appareil de confiance. Celui-ci ajoute le nouvel appareil à la liste des appareils du coffre-fort, écrit le coffre-fort et une enveloppe signée pour la nouvelle clé de boîte : `POST /links/{id}/approve {"vault": {"version", "blob"}, "wrap": {...}}`. L'appareil devient `trusted`. **Refuser** supprime la demande. Le nouvel appareil l'affiche comme refusée ou expirée et propose de se déconnecter ou de repartir de zéro (section 1, règle 4) ; rouvrir l'écran du compte lance une nouvelle demande.
6. Le nouvel appareil lit `GET /vault`, vérifie que l'enveloppe est signée par l'approbateur avec lequel il a comparé les codes, et désenveloppe la clé du coffre-fort.

## 8. Boîte aux lettres de transmission

La section 6.1 du contrat `vigil-pairing.md` est inchangée : l'ordinateur affiche son code QR `vigil://delegate`, le téléphone délègue auprès de Keel et scelle le paquet avec le secret `s` de ce code QR. La boîte aux lettres change seulement la façon dont les octets scellés voyagent quand les deux appareils sont de confiance dans le même compte :

1. Le téléphone cherche dans son coffre-fort un appareil dont la `handoff_key` est égale au `k` du code QR. S'il en trouve un, il envoie les octets scellés (exactement ce qu'il enverrait en POST à `http://<h>/vigil/handoff`) avec `POST /api/vigil/mailbox/{that device}`, `Content-Type: application/octet-stream`. Sinon, il utilise le réseau local comme avant. Si la boîte aux lettres échoue, il se rabat sur le réseau local.
2. L'ordinateur, tant que son code QR est à l'écran, interroge `GET /mailbox` toutes les 3 secondes. xdc-api renvoie `{"messages": [{"id", "from", "created", "body"}]}` et les **supprime** dans la même transaction. L'ordinateur ouvre chaque corps avec le secret que seuls lui et le téléphone connaissent, vérifie chaque `keel_sig` exactement comme sur le réseau local, puis épingle la clé et fait sa première requête signée à Keel.

### 8.2 Transmission automatique à un ordinateur du compte

Quand l'utilisateur se connecte sur un ordinateur avec le même compte et l'approuve sur le téléphone (section 7, 6 chiffres sur les deux écrans), le téléphone lui transmet ses serveurs sans code QR et sans réseau partagé :

1. L'ordinateur, une fois de confiance, écrit sa propre entrée dans le coffre-fort avec `handoff_key` = sa clé publique d'appareil Keel.
2. Le téléphone, tant que l'app est ouverte (après chaque synchronisation, au moins une fois par minute), examine chaque ordinateur du coffre-fort qui a une `handoff_key`. Pour chaque serveur où le téléphone détient un appairage **administrateur** et où l'ordinateur ne figure pas encore dans `servers[].devices`, il appelle `POST /api/vigil/v1/devices` de Keel avec cette clé, ce nom et cette plateforme (contrat 6.1, étape 2). Keel décide, comme toujours ; une délégation n'est pas répétée pendant 15 minutes tant que l'ordinateur ne l'a pas récupérée.
3. Il n'y a pas de secret de code QR dans ce flux ; le téléphone scelle donc le paquet (le même `{"v":1,"servers":[...]}` avec `keel_sig`) pour la **clé de boîte** de l'ordinateur, qu'il connaît grâce au coffre-fort authentifié :

```
shared = X25519(eph, box key)
key    = HKDF-SHA256(shared, salt = eph public || box key, info = "XDC-VIGIL-HANDOFF-BOX-v1" || computer Keel key)
sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD = computer Keel key)
```

4. Le téléphone le dépose dans la boîte aux lettres de l'ordinateur. L'ordinateur interroge sa boîte aux lettres toutes les 10 secondes tant que l'app est ouverte, ouvre le paquet avec sa clé de boîte et vérifie chaque `keel_sig` exactement comme le dit l'étape 4 du contrat 6.1, puis épingle la clé et fait sa première requête signée à Keel.

Les serveurs sur lesquels le téléphone n'est qu'**opérateur** ne peuvent pas être délégués (Keel refuse) : le téléphone les liste comme tels, et l'ordinateur les affiche comme « abrir no telemóvel para autorizar » (ouvrir sur le téléphone pour autoriser) ; l'ordinateur peut aussi les appairer lui-même avec un code de Keel (section 1.1 du contrat, « Adicionar com código »). Le téléphone affiche la liste de chaque livraison et de son état. Un serveur appairé plus tard sur le téléphone est livré de la même façon à la synchronisation suivante.

Limites : les messages expirent au bout de **10 minutes** ; corps de **64 Kio** au plus ; au plus 16 messages en attente par boîte aux lettres ; un expéditeur peut déposer 30 messages par heure ; `GET /mailbox` 120 fois par minute et par appareil. xdc-api ne voit que du texte chiffré qu'il ne peut pas ouvrir (il ne voit jamais `s`).

## 9. Limites contre les abus et journalisation

- Par IP : début de connexion et callback 30 par 15 minutes, échange 20 par 15 minutes, requêtes signées 600 par minute.
- Par compte : au plus 20 appareils, 3 en attente à la fois (les appareils en attente expirent au bout de 24 heures), une liaison ouverte par appareil en attente.
- Dans l'app : un coffre-fort contient au plus 20 appareils et 256 serveurs ; un `409 version_conflict` est réessayé 3 fois ; e-mail jusqu'à 254 caractères et mot de passe jusqu'à 1024.
- Délais de l'app : le nouvel appareil et l'appareil qui approuve interrogent la liaison toutes les 2 secondes ; l'écran du compte actualise les demandes ouvertes toutes les 10 secondes ; un téléphone se synchronise au démarrage, après chaque modification et toutes les minutes ; un ordinateur se synchronise au démarrage et après les modifications, et consulte sa boîte aux lettres toutes les 10 secondes (toutes les 3 secondes tant que son code QR de transmission est à l'écran). Il n'y a pas encore de notifications push.
- Journal d'audit (`vigil_audit`) : connexion, appareil ajouté, approuvé, refusé, révoqué, déconnecté, coffre-fort écrit, rotation, réinitialisation, compte supprimé, message déposé. Chaque ligne contient le compte, l'appareil, l'événement, l'heure et un HMAC de l'adresse IP. Le texte chiffré, les clés, les enveloppes, les nonces, les codes et les signatures ne sont jamais journalisés.

## 10. Vecteurs de test

`core/tests/vectors/account-v1.json` est généré par `tools/gen_account_vectors.py` (Python + `cryptography`). Le cœur Rust reproduit chaque valeur ; xdc-api en garde une copie identique (`dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json`) et reproduit celles qu'il vérifie : le message et la signature de requête, le challenge PKCE, l'engagement de liaison, le message et la signature d'enveloppe.

## 11. Configuration

Serveur : `VIGIL_ENABLED=true`, `ConnectionStrings__Vigil`, `API_ORIGIN`, `DATA_ENCRYPTION_KEY`, `VIGIL_GOOGLE_CLIENT_ID`, `VIGIL_GOOGLE_CLIENT_SECRET` ; pour le compte X Delta Core, `XDC_SITE_ENABLED=true` et `ConnectionStrings__Default`. Migrations : `dotnet Xdc.Api.dll migrate vigil`.

App : aucune. L'app 0.2.0 ne se connecte pas au serveur du compte. Dans le design antérieur, l'app utilisait `https://api.xdeltacore.com` (remplaçable par `--dart-define=VIGIL_ACCOUNT_URL=...` à la compilation, uniquement dans les builds de débogage).

## 12. Hors de la v1

En plus du fait que l'app n'inclut plus le compte, le design a laissé de côté :

- iOS utilise pour l'instant la même connexion par bouclage ; ASWebAuthenticationSession avec `vigil://account` est prévu et déjà accepté par le backend.
- Notifications push pour les demandes de liaison et les messages de la boîte aux lettres (l'app interroge le serveur tant qu'elle est ouverte).
- Relier une connexion Google et une connexion X Delta Core à un seul compte Vigil.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
