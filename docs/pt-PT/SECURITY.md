<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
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
3. A correção é preparada em privado. Quando o problema está no protocolo de emparelhamento, é corrigido no Vigil e no XDC Keel ao mesmo tempo, porque os dois implementam o mesmo contrato.
4. É publicada uma versão e o [CHANGELOG](CHANGELOG.md) diz o que foi corrigido. És creditado se quiseres.

## Âmbito

Dentro do âmbito: as apps deste repositório, o núcleo Rust partilhado, o protocolo de emparelhamento e os pedidos assinados tal como implementados aqui, o armazenamento local de chaves e dados em cache, e tudo o que permita adicionar um dispositivo, agir ou continuar emparelhado sem as confirmações descritas na [arquitetura](../architecture.md) (em inglês).

Problemas no próprio XDC Keel podem ser enviados para o mesmo endereço.

## Versões suportadas

O Vigil está em desenvolvimento e ainda não tem nenhuma versão lançada. Quando houver versões, as correções de segurança vão para a mais recente.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
