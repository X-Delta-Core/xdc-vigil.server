<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/SECURITY.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/SECURITY.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/SECURITY.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/SECURITY.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-security-pt.svg" width="100%" alt="XDC Vigil · Segurança — reporta em privado. Como comunicar uma vulnerabilidade e o que acontece a seguir."/>

# Política de segurança

O Vigil guarda chaves que podem agir sobre servidores. Uma falha nele pode pesar mais do que na maioria das apps, por isso os relatos são bem-vindos e levados a sério.

## Reportar uma vulnerabilidade

**Não abras um issue, discussão ou pull request público para uma vulnerabilidade.**

Envia um e-mail para **operations@xdeltacore.com** com:

- o que é afetado (app e plataforma, `vigil-core`, o protocolo de emparelhamento, ou o lado do Keel) e a versão ou commit;
- os passos para reproduzir, ou uma prova de conceito;
- o que um atacante ganha, e o que precisa antes (posição na rede, um dispositivo emparelhado, acesso físico…);
- se queres ser creditado, e com que nome.

Usa apenas servidores e dispositivos de teste. Não acedas a dados que não são teus, não degrades servidores de outras pessoas, e dá-nos um tempo razoável para corrigir antes de falares publicamente do problema.

## O que acontece a seguir

1. Recebes uma confirmação de receção.
2. O relato é reproduzido e a gravidade avaliada.
3. A correção é preparada em privado. Quando o problema está no protocolo de emparelhamento, é corrigido no Vigil e no [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ao mesmo tempo, porque os dois implementam o mesmo contrato.
4. É publicada uma versão e o [CHANGELOG](CHANGELOG.md) diz o que foi corrigido. És creditado se quiseres.

## Âmbito

Dentro do âmbito: as apps deste repositório, o núcleo Rust partilhado, o protocolo de emparelhamento e os pedidos assinados tal como implementados aqui, o atualizador e a assinatura das versões, a ligação direta telemóvel-computador (o QR code, a entrega selada e o seu recetor no computador), o módulo de contas da API da X Delta Core (`Xdc.Modules.Vigil`, que a app atual não usa), o armazenamento local de chaves e dados em cache, e tudo o que permita adicionar um dispositivo, agir ou continuar emparelhado sem as confirmações descritas na [arquitetura](architecture.md).

Problemas no próprio XDC Keel podem ser enviados para o mesmo endereço.

<a name="private-network"></a>
## Rede privada

O Vigil só fala com o Keel através de uma rede privada partilhada pelo servidor e pelos dispositivos do utilizador (recomenda-se o Tailscale; NetBird, ZeroTier, a rede local ou outra VPN). O Keel recusa qualquer pedido do Vigil vindo de fora das gamas de endereços privados, mesmo um corretamente assinado, por isso a API dos dispositivos não é alcançável a partir da internet pública. Está no âmbito um relatório que chegue a uma rota do Vigil no Keel a partir da internet pública, ou que leve a app a enviar uma chave de dispositivo ou um pedido assinado para um endereço público que não tenha recebido do código do Keel.

<a name="vigil-account"></a>
## Conta Vigil

A app não tem conta Vigil desde a 0.2.0: telemóveis e computadores ligam-se diretamente por QR code, sem conta e sem relay (vê [Fluxos](../../app/README.md#flows)). O desenho da conta e o seu módulo de servidor (`Xdc.Modules.Vigil` no xdc-api) mantêm-se como especificação e para um possível regresso. O desenho pretende que um servidor de contas comprometido não comprometa os servidores nem a lista de servidores. O que deve garantir, e o que um relato contra ela quebraria:

- **Nunca dá acesso a um servidor.** O acesso a um servidor continua a exigir o código do Keel, a password do Keel e o 2FA, e um administrador que aprova o código de 6 dígitos no Keel. As chaves de dispositivo do Keel nunca são sincronizadas.
- **Conhecimento zero.** A lista de servidores é cifrada nos dispositivos com uma chave do cofre que o servidor de contas nunca recebe; ele vê só texto cifrado, chaves públicas, nomes e plataformas dos dispositivos, e tamanhos e horas das mensagens.
- **Nenhum dispositivo silencioso.** Um novo dispositivo fica pendente até um dispositivo de confiança o aprovar, depois de o utilizador comparar o mesmo código de 6 dígitos nos dois ecrãs. A comparação é do tipo compromisso e depois revelação (commit-then-reveal), por isso o servidor não pode escolher chaves que façam os códigos coincidir.
- **Nenhuma repetição.** A app recusa um cofre mais antigo do que o mais recente que já viu (versão e época), e cada embrulho da chave do cofre é assinado pelo dispositivo que o fez.
- **Nenhum token ao portador.** Cada pedido à conta é assinado pela chave de conta do dispositivo, com uma janela de 60 segundos e um nonce de uso único.

Os limites são ditos com clareza: o servidor de contas pode recusar o serviço ou apagar o cofre, e perder todos os dispositivos é perder o cofre. O desenho completo está em [account.md](account.md).

<a name="release-key"></a>
## Chave de lançamento

O Vigil só instala uma atualização se o seu manifesto estiver assinado com a **chave de lançamento** da X Delta Core (Ed25519). Como essa chave é tratada:

- É criada com `python scripts/release.py keygen <file>`, que se recusa a escrever dentro do repositório. A semente privada existe só nesse ficheiro, guardado offline, e no segredo do GitHub `VIGIL_RELEASE_KEY` usado pelo workflow de lançamento. Nunca entra no repositório.
- A sua metade pública está fixada em `RELEASE_KEYS` em `core/src/update.rs` (chave de lançamento 1, 2026-12-08), por isso faz parte de cada compilação. Se essa lista estivesse vazia, cada compilação recusaria todas as atualizações, e uma versão etiquetada pararia antes de compilar.
- Mudar a chave obriga a publicar uma versão que fixe a nova chave pública (e, durante a mudança, também a antiga), assinada com a chave antiga, antes de as versões passarem a ser assinadas com a nova.
- Se a semente privada puder ter sido divulgada, avisa-nos no endereço acima. Uma compilação que ainda confie numa chave divulgada deve ser substituída à mão, a partir de uma versão assinada com uma chave nova.
- As compilações de lançamento Android são também assinadas com um keystore fixo (segredos `ANDROID_KEYSTORE_*`); o Android recusa uma atualização assinada com outro.

## Versões suportadas

O Vigil está em desenvolvimento (0.x, versão atual 0.2.0). As correções de segurança vão para a versão mais recente e chegam às apps instaladas através do atualizador assinado. Os instaladores não têm assinatura de código com um certificado Authenticode ou Apple Developer, por isso o SmartScreen do Windows e o Gatekeeper do macOS avisam; os manifestos de atualização são assinados com a chave de lançamento.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
