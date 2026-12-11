# Vigil e Keel — o que falta

Atualização de 9 de dezembro de 2026 à nota de trabalho do Claude. O repositório local `xdc-dash.server` corresponde ao Keel no GitHub.

Atualização de 11 de dezembro de 2026. Desde 9 de dezembro: a versão 0.2.0 foi etiquetada a 10 de dezembro (`v0.2.0`; a página de Releases do GitHub é que confirma se os ficheiros assinados foram publicados, o que não se verifica a partir do código). Nos telemóveis existe agora bloqueio da app por PIN (comprimento mínimo indicado pelo Keel) com biometria opcional (`app/lib/widgets/device_lock.dart`; no computador não há bloqueio da app). A ligação privada passou a ser verificada separadamente da telemetria e os dados do servidor ficam escondidos quando a verificação falha. A chave de lançamento está fixada em `core/src/update.rs`, por isso as atualizações assinadas dentro da app estão ativas. Continuam por fazer o ensaio físico em Android e macOS, a confirmação de duas releases consecutivas e as melhorias listadas abaixo, incluindo a confirmação biométrica de cada ação (o bloqueio por PIN não a substitui).

## Vigil

- [x] Ligação direta por QR entre telemóvel e computador, sem conta Vigil nem serviço de retransmissão. Cada dispositivo tem a sua chave e o Keel decide que acessos pode delegar. A ligação guarda material de emparelhamento no armazenamento seguro local.
- [x] Novos QR de ligação ao computador anunciam endereços Tailscale. Os QR já guardados continuam a funcionar com os endereços privados que anunciaram.
- [x] O trabalho retomado inclui origem das novas delegações por código, remoção sincronizada, interface de atualização e instalador próprio do Windows. Os emparelhamentos anteriores à gravação de origens continuam com a regra de compatibilidade existente.
- [x] Código antigo de conta removido da app e do núcleo Rust. O núcleo passou 62 testes locais, incluindo validação de versões, assinaturas, emparelhamento e acesso ao painel apenas pelo túnel.
- [x] A build Windows e o empacotamento do instalador passaram localmente. Os testes Flutter confirmaram a atualização sobre uma instalação simulada e a reversão quando a versão nova não arranca. A extração do ZIP foi corrigida para o PowerShell do Windows. Os testes de interface e as capturas de telemóvel passaram.
- [x] O APK de depuração ARM64 compilou com a plataforma Android SDK 36. A ferramenta ADB não apresentou um telemóvel ligado para o ensaio físico.
- [ ] Validar em Android e Windows físicos, em redes diferentes com a mesma tailnet. Ler QR, delegar e remover um servidor, desligar o Tailscale de cada lado e confirmar o comportamento. Repetir em macOS e verificar permissões de rede e firewall. Testar no iPhone após disponibilizar uma build assinada.
- [ ] Publicar e confirmar duas releases consecutivas. Instalar a primeira e atualizar para a segunda em Windows, Android e macOS, incluindo reinício e recuperação numa atualização interrompida. Confirmar o SHA do commit, tag, manifesto assinado e artefactos publicados. Para Android, confirmar que os APK usam a mesma chave e que o código de versão sobe. Confirmar Authenticode e notarização macOS conforme o canal de distribuição. A distribuição iOS ainda exige TestFlight ou App Store.
- [ ] Definir a transição de protótipo para estável. O protótipo usa o número da execução como patch, por isso uma versão estável do mesmo major/minor com patch inferior será rejeitada como downgrade.
- [ ] Melhorias em aberto da nota original: sincronização em segundo plano, notificações, histórico de métricas, atualização automática do estado do túnel, vistas de frota e traduções da app. Avaliar a revogação individual de telemóveis sem recolher nomes desnecessários.

## Dash / Keel

- [x] A abertura do Keel pelo Vigil exige o túnel ativo. O link de sessão tem validade curta e é aceite no host do túnel. A API de dispositivos mantém-se na rede privada e o host público do túnel deixa de dispensar essa exigência.
- [x] O painel web pelo Tailscale fica desativado por padrão quando o controlo de acesso por túnel está ativo. A preferência explícita do administrador prevalece. Mantêm-se o acesso administrativo por SSH e os outros fornecedores de rede já configurados.
- [x] Marca padrão Keel aplicada através da API de branding, incluindo entrada, barra lateral, favicon, monitor e páginas públicas. As escolhas de marca guardadas, logótipos carregados e cores personalizadas mantêm precedência.
- [x] Testes de integração confirmaram a restrição de rede da API, a rejeição do acesso direto, a sessão por link de uso único e a precedência das marcas antigas. Testes de sintaxe JavaScript e as assinaturas de código passaram.
- A repetição da suite geral registou duas falhas intermitentes, no botão da consola do monitor e no limite de pedidos do gateway. Ambos os testes passaram numa execução isolada.
- [ ] Confirmar em instalação de teste com Tailscale Serve e cloudflared reais. Verificar que o IP Tailscale bloqueia o painel com a configuração de túnel ativa e acesso privado ao painel desligado. Confirmar que o túnel válido funciona, incluindo fecho, expiração e link de uso único. Verificar uma instalação com marca personalizada antes e depois da atualização.
- [ ] Definir política de retenção e minimização no Keel. Embora a ligação do Vigil dispense conta própria, o Keel ainda mantém contas administrativas, chaves e informação de dispositivos emparelhados (incluindo nome, plataforma, IP e última atividade) e auditoria. Rever os campos opcionais e os prazos antes de assumir ausência de dados pessoais. Manter as chaves e o vínculo de autorização enquanto forem necessários para revogação.
- [ ] Rever com os administradores qualquer migração para Tailscale obrigatório em instalações já configuradas com outras VPN, LAN ou acesso direto. As preferências dessas instalações continuam a valer.
- [ ] Decidir a evolução do túnel público temporário e o histórico de métricas que suportaria os gráficos no Vigil.

## Commits sugeridos

- Vigil — `Concluir ligação direta por Tailscale, instalador Windows e atualizações por release`
- Dash / Keel — `Exigir túnel para abrir o Keel pelo Vigil e aplicar a nova marca padrão`

## Identidade, diagnóstico e túneis por servidor

- [x] Símbolos Vigil e Keel alinhados em grafite e dourado, com ícones e ecrãs de abertura do Vigil regenerados. As escolhas de tema e as marcas personalizadas do Keel têm precedência.
- [x] Interface móvel com pesquisa, entrada animada e atualização em primeiro plano. O Diagnóstico nas duas interfaces mostra histórico de CPU, memória e disco, tráfego, sites e um resumo copiável.
- [x] O túnel reutiliza apenas o serviço ativo da própria instância. A origem segue `XDC_PORT` e o endereço HTTPS vem dos registos do arranque atual. A demonstração também mantém um estado separado por servidor.
- [ ] Verificar dois hosts Keel em simultâneo numa tailnet e testar a abertura, fecho e expiração dos dois túneis reais. A porta 8095 pode ser a mesma em hosts diferentes. Várias instâncias no mesmo host exigem serviços, portas e dados separados.
- [ ] Fazer o ensaio físico em Android e as compilações iOS/macOS antes da publicação. O diagnóstico usa o histórico quando a versão do Keel o fornece.
