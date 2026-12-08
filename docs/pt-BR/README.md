<p align="right">
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-translation-en.svg" width="100%" alt="XDC Vigil — servidores sempre à vista. Notch no computador e app no celular para o XDC Keel. Em desenvolvimento."/>

# XDC Vigil

**O app companheiro do [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server): seus servidores sempre à vista, no computador e no celular.** No macOS e no Windows ele fica no notch da câmera (ou numa pequena cápsula preta no topo da tela), com um símbolo por servidor. No celular (Android primeiro, iOS depois) mostra a frota, os alertas, os túneis e as ações rápidas.

> **Status: em desenvolvimento (0.1.0, não lançado).** Ainda não há nenhuma versão para baixar. As imagens são ilustrações de conceito com dados de demonstração, não capturas de um app pronto.

> Este é um resumo. A documentação completa e de referência está em [inglês](../../README.md).

<img src="../assets/v1/screen-ring-en.svg" width="100%" alt="A gaveta da frota: cada máquina aparece como três anéis (disco, memória, CPU) em volta da sua imagem (ilustração de conceito com dados de demonstração)."/>

## O que faz

- **Notch:** um símbolo por máquina. Cinza quando está tudo bem, âmbar para aviso, coral para crítico. Passe o mouse para ler o estado de cada uma; clique para abrir a gaveta da frota.
- **Anéis por servidor:** disco, memória e CPU em volta da imagem da máquina; a que precisa de atenção aparece maior e no centro.
- **Página da máquina, análise da frota e app no celular**, com ações confirmadas no dispositivo e executadas e registradas pelo Keel.

## Parear por QR code

Um servidor só pode ser adicionado **lendo, com o celular, o QR code mostrado no XDC Keel desse servidor**. Não existe campo para digitar um endereço, token ou senha.

1. No Keel, em **Configurações → Vigil**, um administrador digita de novo a senha e o código 2FA e escolhe o papel (operador ou administrador). O QR code vale **120 segundos** e é de **uso único**.
2. O celular lê o QR code, fixa a chave pública do Keel e envia sua própria chave Ed25519 (a chave privada nunca sai do aparelho).
3. O celular confere a assinatura do Keel e mostra um código de 6 dígitos.
4. O administrador compara o código nas duas telas e clica em **Aprovar** no Keel.
5. O computador recebe servidores por **delegação**: mostra seu próprio QR code e o celular pareado o registra no Keel.

O protocolo exato está em [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (em inglês).

## Segurança

- Nenhuma porta nova é aberta no servidor por causa do Vigil.
- Chaves privadas protegidas pelo cofre de chaves de cada plataforma; o Keel guarda só chaves públicas.
- Cada pedido é assinado, tem validade curta e um nonce de uso único: não há tokens para roubar.
- Nada muda sem confirmação no dispositivo e registro na auditoria do Keel. Um dispositivo perdido é revogado no Keel na hora.

Vulnerabilidades: não abra um issue público, veja [SECURITY.md](../../SECURITY.md).

## Plataformas

| Plataforma | Status |
|---|---|
| macOS (notch) · Windows (cápsula e área de notificação) · Android | Em desenvolvimento |
| iOS | Depois |
| Agente Vigil (Mac ou PC sem Keel) · relay e notificações push | Previsto |

## Documentos (em inglês)

[Requisitos de produto](../prd.md) · [Arquitetura](../architecture.md) · [Design system](../design-system.md) · [Changelog](../../CHANGELOG.md) · [Contribuir](CONTRIBUTING.md)

## Licença

Código público para ler e usar de graça, inclusive dentro de uma empresa, sob a [XDC Source-Available License 1.0](../../LICENSE). Não é open source: não pode ser modificado, revendido, redistribuído nem oferecido como serviço.

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
