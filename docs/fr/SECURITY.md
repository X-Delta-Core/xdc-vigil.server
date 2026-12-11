<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/SECURITY.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/SECURITY.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/SECURITY.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/SECURITY.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-security-fr.svg" width="100%" alt="XDC Vigil · Sécurité — signalez-le en privé. Comment signaler une faille et ce qui se passe ensuite."/>

# Politique de sécurité

Vigil détient des clés qui peuvent agir sur des serveurs. Une faille dans Vigil peut compter davantage qu'une faille dans la plupart des apps : les signalements sont donc bienvenus et pris au sérieux.

## Signaler une vulnérabilité

**N'ouvrez pas d'issue, de discussion ou de pull request publique pour une vulnérabilité.**

Envoyez un e-mail à **operations@xdeltacore.com** avec :

- ce qui est touché (app et plateforme, `vigil-core`, le protocole d'appairage ou sa partie côté Keel) et la version ou le commit ;
- les étapes pour la reproduire, ou une preuve de concept ;
- ce qu'un attaquant y gagne, et ce dont il a besoin au préalable (position sur le réseau, un appareil appairé, un accès physique…) ;
- si vous souhaitez être crédité, et sous quel nom.

Utilisez uniquement des serveurs et des appareils de test. N'accédez pas à des données qui ne sont pas les vôtres, ne dégradez pas les serveurs d'autrui, et laissez-nous un délai raisonnable pour corriger le problème avant d'en parler publiquement.

## Ce qui se passe ensuite

1. Vous recevez un accusé de réception.
2. Le signalement est reproduit et sa gravité évaluée.
3. La correction est préparée en privé. Quand le problème se trouve dans le protocole d'appairage, il est corrigé dans Vigil et dans [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) en même temps, car les deux implémentent le même contrat.
4. Une version est publiée et le [CHANGELOG](CHANGELOG.md) indique ce qui a été corrigé. Vous êtes crédité si vous le souhaitez.

## Périmètre

Dans le périmètre : les apps de ce dépôt, le cœur Rust partagé, le protocole d'appairage et les requêtes signées tels qu'implémentés ici, le système de mise à jour et la signature des versions, le lien direct téléphone-ordinateur (le code QR, la transmission scellée et son écoute sur l'ordinateur), le module de compte de l'API X Delta Core (`Xdc.Modules.Vigil`, que l'app actuelle n'utilise pas), le stockage local des clés et des données en cache, et tout ce qui permettrait à un appareil d'être ajouté, d'agir ou de rester appairé sans les confirmations décrites dans l'[architecture](architecture.md).

Les problèmes dans XDC Keel lui-même peuvent être envoyés à la même adresse.

<a name="private-network"></a>
## Réseau privé

Vigil ne parle à Keel que par un réseau privé partagé par le serveur et les appareils de l'utilisateur (Tailscale recommandé ; NetBird, ZeroTier, le réseau local ou un autre VPN). Keel refuse toute requête Vigil venant de l'extérieur des plages d'adresses privées, même correctement signée, de sorte que l'API des appareils n'est pas joignable depuis l'internet public. Un signalement qui atteint une route Vigil de Keel depuis l'internet public, ou qui amène l'app à envoyer une clé d'appareil ou une requête signée à une adresse publique qu'elle n'a pas reçue du code de Keel, entre dans le périmètre.

<a name="vigil-account"></a>
## Compte Vigil

L'app n'a plus de compte Vigil depuis la 0.2.0 : téléphones et ordinateurs sont reliés directement par code QR, sans compte et sans relais (voir [Flux](../../app/README.md#flows)). Le design du compte et son module serveur (`Xdc.Modules.Vigil` dans xdc-api) sont conservés comme spécification et pour un éventuel retour. Le design vise à ce qu'un serveur de compte compromis ne compromette ni les serveurs ni la liste des serveurs. Ce qu'il doit garantir, et ce qu'un signalement contre lui mettrait en défaut :

- **Il ne donne jamais accès à un serveur.** L'accès à un serveur exige toujours le code de Keel, le mot de passe de Keel et la 2FA, et un administrateur qui approuve le code à 6 chiffres dans Keel. Les clés d'appareil de Keel ne sont jamais synchronisées.
- **Zéro connaissance.** La liste des serveurs est chiffrée sur les appareils avec une clé de coffre-fort que le serveur du compte ne reçoit jamais ; il ne voit que du texte chiffré, des clés publiques, les noms et plateformes des appareils, ainsi que la taille et l'heure des messages.
- **Aucun appareil silencieux.** Un nouvel appareil reste en attente jusqu'à ce qu'un appareil de confiance l'approuve, après que l'utilisateur a comparé le même code à 6 chiffres sur les deux écrans. La comparaison suit le principe engagement puis révélation (commit-then-reveal), de sorte que le serveur ne peut pas choisir des clés qui font correspondre les codes.
- **Aucun rejeu.** L'app refuse un coffre-fort plus ancien que le plus récent qu'elle a vu (version et époque), et chaque enveloppe de la clé du coffre-fort est signée par l'appareil qui l'a créée.
- **Aucun jeton porteur.** Chaque requête du compte est signée par la clé de compte de l'appareil, avec une fenêtre de 60 secondes et un nonce à usage unique.

Les limites sont dites clairement : le serveur du compte peut refuser le service ou supprimer le coffre-fort, et perdre tous les appareils fait perdre le coffre-fort. Le design complet se trouve dans [account.md](account.md).

<a name="release-key"></a>
## Clé de publication

Vigil n'installe une mise à jour que si son manifeste est signé avec la **clé de publication** de X Delta Core (Ed25519). Voici comment cette clé est gérée :

- Elle est créée avec `python scripts/release.py keygen <file>`, qui refuse d'écrire à l'intérieur du dépôt. La graine privée n'existe que dans ce fichier, conservé hors ligne, et dans le secret GitHub `VIGIL_RELEASE_KEY` utilisé par le workflow de publication. Elle n'est jamais commitée.
- Sa moitié publique est épinglée dans `RELEASE_KEYS` dans `core/src/update.rs` (clé de publication 1, 2026-12-08), de sorte qu'elle fait partie de chaque build. Si cette liste était vide, chaque build refuserait toute mise à jour, et une version taguée s'arrêterait avant de compiler.
- Changer de clé implique de livrer une version qui épingle la nouvelle clé publique (et, pendant le changement, aussi l'ancienne), signée avec l'ancienne clé, avant que les versions ne soient signées avec la nouvelle.
- Si la graine privée a pu fuiter, prévenez-nous à l'adresse ci-dessus. Un build qui fait encore confiance à une clé compromise doit être remplacé à la main, à partir d'une version signée avec une nouvelle clé.
- Les builds de publication Android sont aussi signés avec un keystore fixe unique (secrets `ANDROID_KEYSTORE_*`) ; Android refuse une mise à jour signée avec un autre.

## Versions prises en charge

Vigil est en développement (0.x, version actuelle 0.2.0). Les correctifs de sécurité vont dans la plus récente version et parviennent aux apps installées par le système de mise à jour signé. Les installeurs ne sont pas signés avec un certificat Authenticode ou Apple Developer, si bien que Windows SmartScreen et macOS Gatekeeper avertissent ; les manifestes de mise à jour sont signés avec la clé de publication.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
