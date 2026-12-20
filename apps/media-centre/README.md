# Central de mídia do SM-T560

Aplicativo independente em Quickshell/QtQuick, tela cheia 1280×800, interface por toque. Abre pelo menu **Central de mídia** ou pelo comando `gtelwifi-central-midia`. Fechar a tela mantém a reprodução; o botão Desligar controla a fonte selecionada.

## Recursos

- Cliamp: ligar daemon sem terminal, pausar/retomar, próxima/anterior entre favoritas, busca de rádios e reprodução por toque.
- Importa os favoritos existentes de `~/.config/cliamp/radio_favorites.toml`. Novas estrelas da central são salvas em `~/.config/gtelwifi-media/favorites.json`; elas não são sincronizadas para a TUI do Cliamp. A API do Cliamp 2.3.0 limpa os índices de busca após `provider.search`, impedindo usar `provider.favorite` com os resultados novos. Remover uma favorita importada usa o ID estável da API e também a remove no Cliamp.
- Spotify Connect: ligar/desligar o cliente existente, pausar/retomar e anterior/próxima. Aceita link ou URI de faixa, álbum ou playlist via `soloist ctl play`. Conta/login continuam geridos pelo cliente instalado e pelo Spotify do celular; não há navegador de biblioteca nem busca de músicas Spotify nesta versão.
- Visual ESCUTA inspirado no Caelestia: capa em destaque, navegação em cápsulas e fundo com a arte do álbum. Capa Spotify de 640 px quando disponível, com fallback à URL original; removida a redução a 96 px. Sem blur por shader.
- Animação ASCII decorativa a aproximadamente 6 FPS, somente enquanto a fonte está reproduzindo e a janela está visível. Não mede amplitude nem frequências do áudio.
- Teclado embutido para busca por toque. Campos de rádio e Spotify independentes.
- Menu Som: volume por barra de toque e botões −/+, percentual real do mixer e seleção entre alto-falante e saídas A2DP conectadas. Reutiliza o helper de áudio existente. Ao trocar saída, a central reabre os clientes e tenta restaurar a rádio ou faixa Spotify e posição; a fila/contexto Spotify pode ser substituída pela faixa atual. Cliamp aberto em terminal deve ser fechado antes da troca.

## Arquivos e instalação

`media.qml`, `MediaButton.qml`, `CoverImage.qml`, `VirtualKeyboard.qml` em `~/.config/gtelwifi-media/`.
`gtelwifi-media` e `gtelwifi-central-midia` executáveis em `~/.local/bin/`.
`gtelwifi-central-midia.desktop` em `~/.local/share/applications/`.

O projeto assume o usuário `user` em `/home/user` e os helpers `gtelwifi-soloist-ctl`, `spotclient`, `gtelwifi-audio-control.sh` já instalados. Usa Python 3.11+ (tomllib), flock, xdotool e Quickshell com backend X11/software. Não compila nem instala pacotes de sistema.

O DWM SXMO instalado implementa fullscreen apenas como estado. O launcher foca somente a nova janela, confirma o foco, aplica a ação já existente Super+f para torná-la flutuante e ajusta sua geometria. Não altera a configuração do DWM ou a barra. A escala Qt 0.5 corresponde ao DPI desta tela. Há trava para uma única instância.

## Verificações em 01/12/2026

- Python compila com `python3 -m py_compile gtelwifi-media`; launcher passa `sh -n` e QML passa `qmlformat` com plataforma offscreen.
- Quickshell carregou sem erros de QML; janela real conferida em 1280×800; screenshot inspecionado.
- Lista das três favoritas já existentes; busca Dance Wave; estrela adicionada e removida (lista original restaurada); reprodução iniciada por toque simulado; próxima rádio mudou o stream via API.
- Spotify recebeu música escolhida pelo usuário; capa/título/artista reais renderizados, incluindo troca de faixa. Cliques X11 no botão pausaram e retomaram; reprodução deixada ativa.
- Fechar e abrir pelo item desktop preservou Spotify tocando; fonte Spotify selecionada automaticamente na reabertura.
- Ligar/desligar do cliente exercitado durante preparação. Reprodução audível final e toque físico precisam de confirmação do usuário. Link/URI Spotify e recuperação após queda de rede não tiveram teste completo nesta etapa.

Estado inicial: nenhuma reprodução ativa; saída configurada para caixa Bluetooth indisponível. Estado final: saída interna selecionada, Spotify ativo e central aberta. Não houve alteração no painel existente, kernel, boot ou pacotes.

Para remover: feche a central e remova apenas os arquivos acima. Preserve `favorites.json` se quiser manter as estrelas. A remoção da interface não encerra Spotify; use o botão Desligar ou o controle do cliente.

## Referências consultadas

- API remota oficial Cliamp: https://github.com/bjarneo/cliamp/blob/main/docs/remote-control.md
- Headless: https://github.com/bjarneo/cliamp/blob/main/docs/headless.md
- Padrões de metadados/capa Quickshell: https://quickshell.org/docs/v0.3.1/types/Quickshell.Services.Mpris/MprisPlayer/
- Referência de serviço de players Caelestia: https://github.com/caelestia-dots/shell/blob/main/services/Players.qml

A implementação usa a API Cliamp V2 e o controle Soloist existente; não depende de MPRIS ou de instalar Caelestia.

## Atualização visual e áudio — 01/12/2026

Interface conferida por captura real em 1280×800, sem erros de QML no recarregamento final. Controle de volume exercitado pela interface (67 → 73%, quantização do mixer) e restaurado a 67%. Seleção da saída já ativa validada sem interromper reprodução. Testes isolados validaram rejeição de saída indisponível antes de tocar nos players, restauração de faixa/posição Spotify após troca simulada e validação dos limites de volume. Não havia caixa Bluetooth conectada nesta etapa: a troca física A2DP e a retomada audível precisam ser conferidas com ela ligada.

Referências visuais: [Caelestia Media](https://github.com/caelestia-dots/shell/blob/main/modules/dashboard/Media.qml) e [controles Quickshell no r/unixporn](https://www.reddit.com/r/unixporn/comments/1rlxgby/hyprland_a_beautiful_music_player_and_an_updated/). Implementação própria adaptada ao renderizador por software do tablet.

## Fila Spotify e indicadores no rodapé

O cartão lateral do Spotify exibe até 15 próximas faixas fornecidas pelo Soloist, com título/artista, rolagem, atualização a cada 10 segundos e botão Atualizar. A API não oferece salto direto por UID: tocar em uma entrada avança pela fila até ela, verificando cada transição e preservando a ordem restante. A ação tem limite de espera e rejeita uma seleção que ficou desatualizada. Selecionar uma música retoma a reprodução mesmo se estava pausada. Não substitui a playlist por um URI avulso.

Rodapé: temperatura ambiente e umidade do local já configurado no helper do painel, mais percentual e estado de carga lidos de `/sys/class/power_supply/battery/`. Indicadores atualizados a cada 30 segundos; consulta meteorológica reutiliza o cache por 15 minutos. Valores ausentes aparecem como travessão. A temperatura exibida é do clima, não do processador ou bateria. A central depende também do helper existente `gtelwifi-painel-data`.

Validação no tablet: escolha da segunda entrada por clique X11 iniciou essa faixa e manteve as seguintes na ordem; indicadores reais renderizados em captura 1280×800. Testes isolados conferiram avanço do prefixo da fila sem substituir contexto e rejeição de UID obsoleto sem enviar comandos. Verificações de áudio anteriores continuam passando.

Referências oficiais: [fila JSON e controles CLI](https://developer.spotify.com/documentation/soloist/reference/soloist-ctl), [comandos disponíveis e entradas da fila](https://developer.spotify.com/documentation/soloist/reference/websocket-api).

## Bluetooth na central

Botão Bluetooth junto aos indicadores do rodapé abre/fecha um popup no mesmo estilo do menu Som. Os dois popups são mutuamente exclusivos. Permite ligar/desligar, buscar aparelhos próximos, habilitar visibilidade temporária por 2 minutos, listar pareados/descobertos e conectar/desconectar. Reutiliza `gtelwifi-bluetooth-toggle.sh` e `gtelwifi-connection-menu.sh`; novos pareamentos seguem o fluxo existente, que pode abrir um terminal para confirmação. Para ouvir na caixa, selecione a saída no menu Som após conectar.

A lista é atualizada ao abrir e a cada 8 segundos enquanto o popup está visível. Ações validam endereços MAC, recusam aparelhos ausentes da lista e verificam o estado final em vez de presumir sucesso pelo retorno do helper. O pedido de ligar/desligar é explícito e idempotente.

Validação: popup real inspecionado em 1280×800; LG-PK3 pareada exibida como desconectada; desligar e religar exercitados pela interface e confirmados no controlador, terminando ligado. Testes isolados cobrem MAC inválido, aparelho desconhecido, pedido de energia idempotente e erro de conexão. A conexão física com a caixa depende de ela estar ligada e disponível; não foi confirmada nesta etapa.

## Atualização dos helpers

A receita [gtelwifi-session](../../docs/UPDATES.md#mídia-e-energia-em-uma-sessão-existente) inclui este gtelwifi-media e o lançador Soloist. O teste de CI exige que as cópias do controle da Central sejam idênticas. A rádio verifica o destino A2DP e identifica seu daemon pelo socket do perfil. O lançador separa a prontidão do PulseAudio, resposta local, login e ativação do dispositivo.
