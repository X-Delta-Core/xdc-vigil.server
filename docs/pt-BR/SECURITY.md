<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/SECURITY.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/SECURITY.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/SECURITY.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/SECURITY.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-security-br.svg" width="100%" alt="XDC Vigil · Segurança — relate em privado. Como comunicar uma vulnerabilidade e o que acontece depois."/>

# Política de segurança

O Vigil guarda chaves que podem agir sobre servidores. Uma falha nele pode pesar mais do que uma falha na maioria dos apps, então os relatos são bem-vindos e levados a sério.

## Como relatar uma vulnerabilidade

**Não abra um issue, uma discussão ou um pull request público para uma vulnerabilidade.**

Envie um e-mail para **operations@xdeltacore.com** com:

- o que é afetado (app e plataforma, `vigil-core`, o protocolo de pareamento, ou o lado do Keel) e a versão ou o commit;
- os passos para reproduzir, ou uma prova de conceito;
- o que um atacante ganha, e do que ele precisa antes (posição na rede, um dispositivo pareado, acesso físico…);
- se você quer ser creditado, e com qual nome.

Use só servidores e dispositivos de teste. Não acesse dados que não são seus, não prejudique servidores de outras pessoas, e nos dê um prazo razoável para corrigir o problema antes de falar sobre ele publicamente.

## O que acontece depois

1. Você recebe uma confirmação de recebimento.
2. O relato é reproduzido e sua gravidade é avaliada.
3. A correção é preparada em privado. Quando o problema está no protocolo de pareamento, ele é corrigido no Vigil e no [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) juntos, porque os dois implementam o mesmo contrato.
4. Uma versão é publicada e o [CHANGELOG](CHANGELOG.md) diz o que foi corrigido. Você é creditado se quiser.

## Escopo

Dentro do escopo: os apps deste repositório, o núcleo Rust compartilhado, o protocolo de pareamento e os pedidos assinados como implementados aqui, o atualizador e a assinatura das versões, a ligação direta entre celular e computador (o QR code, a entrega selada e o seu receptor no computador), o módulo de conta da API da X Delta Core (`Xdc.Modules.Vigil`, que o app atual não usa), o armazenamento local de chaves e de dados em cache, e qualquer coisa que permita a um dispositivo ser adicionado, agir ou continuar pareado sem as confirmações descritas na [arquitetura](architecture.md).

Problemas no próprio XDC Keel podem ser enviados para o mesmo endereço.

<a name="private-network"></a>
## Rede privada

O Vigil só conversa com o Keel por uma rede privada compartilhada pelo servidor e pelos dispositivos do usuário (Tailscale recomendado; NetBird, ZeroTier, a rede local ou outra VPN). O Keel recusa todo pedido do Vigil vindo de fora das faixas de endereços privados, mesmo um assinado corretamente, então a API dos dispositivos não pode ser alcançada pela internet pública. Um relato que alcance uma rota do Vigil no Keel a partir da internet pública, ou que faça o app enviar uma chave de dispositivo ou um pedido assinado para um endereço público que ele não recebeu do código do Keel, está dentro do escopo.

<a name="vigil-account"></a>
## Conta Vigil

O app não tem conta Vigil desde a 0.2.0: celulares e computadores são ligados diretamente por QR code, sem conta e sem relay (veja [Fluxos](../../app/README.md#flows)). O design da conta e seu módulo de servidor (`Xdc.Modules.Vigil` no xdc-api) são mantidos como especificação e para um possível retorno. O design foi pensado para que um servidor de conta comprometido não comprometa servidores nem a lista de servidores. O que ela deve garantir, e o que um relato contra ela quebraria:

- **Ela nunca dá acesso a um servidor.** O acesso a um servidor continua exigindo o código do Keel, a senha e o 2FA do Keel, e um administrador que aprova o código de 6 dígitos no Keel. As chaves de dispositivo do Keel nunca são sincronizadas.
- **Conhecimento zero.** A lista de servidores é criptografada nos dispositivos com uma chave do cofre que o servidor da conta nunca recebe; ele vê só texto cifrado, chaves públicas, nomes e plataformas dos dispositivos, e os tamanhos e horários das mensagens.
- **Nenhum dispositivo silencioso.** Um novo dispositivo fica pendente até que um dispositivo confiável o aprove, depois que o usuário compara o mesmo código de 6 dígitos nas duas telas. A comparação é commit-then-reveal (compromisso e depois revelação), então o servidor não pode escolher chaves que façam os códigos coincidirem.
- **Nenhuma repetição.** O app recusa um cofre mais antigo que o mais recente que já viu (versão e época), e cada embrulho da chave do cofre é assinado pelo dispositivo que o fez.
- **Nenhum bearer token.** Cada pedido à conta é assinado pela chave de conta do dispositivo, com uma janela de 60 segundos e um nonce de uso único.

Os limites são ditos claramente: o servidor da conta pode recusar o serviço ou apagar o cofre, e perder todos os dispositivos perde o cofre. O design completo está em [account.md](account.md).

<a name="release-key"></a>
## Chave de release

O Vigil só instala uma atualização se o manifesto dela estiver assinado com a **chave de release** da X Delta Core (Ed25519). Como essa chave é tratada:

- Ela é criada com `python scripts/release.py keygen <file>`, que se recusa a gravar dentro do repositório. A semente privada fica só nesse arquivo, guardado offline, e no secret do GitHub `VIGIL_RELEASE_KEY` usado pelo workflow de release. Ela nunca é commitada.
- A metade pública é fixada em `RELEASE_KEYS` em `core/src/update.rs` (chave de release 1, 8/12/2026), então faz parte de cada build. Se essa lista estivesse vazia, todo build recusaria toda atualização, e uma versão com tag pararia antes de compilar.
- Trocar a chave significa publicar uma versão que fixa a nova chave pública (e, durante a troca, também a antiga), assinada com a chave antiga, antes de as versões passarem a ser assinadas com a nova.
- Se a semente privada puder ter vazado, avise-nos no endereço acima. Um build que ainda confia numa chave vazada deve ser substituído manualmente, a partir de uma versão assinada com uma chave nova.
- Os builds de release do Android também são assinados com um único keystore fixo (secrets `ANDROID_KEYSTORE_*`); o Android recusa uma atualização assinada com outro.

## Versões suportadas

O Vigil está em desenvolvimento (0.x, versão atual 0.2.0). As correções de segurança vão para a versão mais recente e chegam aos apps instalados pelo atualizador assinado. Os instaladores não são assinados com um certificado Authenticode ou da Apple Developer, então o Windows SmartScreen e o Gatekeeper do macOS emitem avisos; os manifestos de atualização são assinados com a chave de release.

<img src="../assets/v1/footer-br.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
