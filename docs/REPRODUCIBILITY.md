# Reprodução e distribuição pública

Estado em 01/12/2026: projeto experimental validado em um Samsung Galaxy Tab E 9.6 Wi-Fi **SM-T560 (gtelwifi), ARMv7**. O código é público, mas a experiência completa ainda não é uma instalação autônoma reproduzida em um segundo aparelho. Não tratar SM-T561 ou outros modelos como equivalentes.

## O que pode ser reproduzido hoje

- Receitas de kernel, device, Cliamp, Quickshell e DWM: `recipes/`.
- Automação de compilação e publicação: [ci/README.md](../ci/README.md).
- Instalação de atualizações assinadas em um sistema compatível já preparado: [UPDATES.md](UPDATES.md).
- Fontes da central ESCUTA, controles de mídia, fila Spotify e interface: [apps/media-centre](../apps/media-centre/README.md).

Clonar o repositório preserva o código, não clona a configuração do tablet utilizado no desenvolvimento. Para registrar uma reprodução, anotar `git rev-parse HEAD`, versões dos pacotes, hashes dos APKs e resultados no aparelho. Há fontes e ferramentas fixadas no CI, mas Alpine edge e alguns artefatos externos mudam: não há promessa de compilação idêntica byte a byte.

## Dependências ainda fora do pacote público da interface

| Parte | Dependência atual | Necessário para instalação limpa |
|---|---|---|
| Sessão gráfica | Xorg, SXMO/DWM, Quickshell 0.3.2, Qt compatível e escala do tablet | Perfil de sessão versionado, dependências e instalação testada |
| Central ESCUTA | caminhos `/home/user`, Python 3.11+, xdotool e flock | Pacote/instalador com verificação de dependências e suporte a usuário configurável |
| Rádio e saída interna | Cliamp e arquivos ALSA de roteamento/mixer | Distribuir configurações genéricas e restauração de mixer |
| Bluetooth | kernel/controlador, BlueZ, BlueALSA, serviços e helpers `gtelwifi-bluetooth-toggle.sh`, `gtelwifi-connection-menu.sh` e `gtelwifi-audio-control.sh` | Publicar helpers revisados, permissões e inicialização, sem endereço de caixa pessoal fixo |
| Spotify | Soloist ARMv7, runtime isolado, `spotclient`, `gtelwifi-soloist`, `gtelwifi-soloist-ctl` e configuração individual | Procedimento de obtenção/versionamento, login próprio e renovação do cliente que expira |
| Clima | helper `gtelwifi-painel-data`, curl/jq e localização configurada | Helper público e escolha da localização por usuário |
| Port completo | boot, firmware, sessão, toque, bloqueio e configurações locais | Guia de preparação/recuperação e perfil completo revisado |

A central não fornece sozinha o driver Bluetooth, a configuração ALSA ou o cliente Spotify. Copiar apenas os QMLs não entrega todos os recursos. Uma chave de API ou autenticação do desenvolvedor nunca deve ser distribuída junto do projeto.

## Sequência para uma release instalável

1. Consolidar e revisar os helpers/configurações usados no tablet; remover credenciais, dispositivos pareados, localização pessoal, atalhos particulares e permissões amplas de sudo. Definir permissões específicas para cada operação necessária.
2. Empacotar interface e integrações com dependências explícitas; separar Spotify opcional e firmware de terceiros conforme seus requisitos de distribuição. Preservar as licenças de cada componente.
3. Documentar a preparação de um SM-T560 limpo, usuário, sessão gráfica, boot e recuperação com versões efetivamente testadas. Não publicar comandos de flash inferidos de outro modelo.
4. Instalar em uma base limpa e validar boot, toque, áudio interno, rádio, fila Spotify, Bluetooth/A2DP, volume, reconexão e atualização/downgrade.
5. Publicar release identificada por commit, versões e hashes, com limitações conhecidas e guia de instalação. Disponibilizar apenas a chave pública de assinatura; cada instalação faz sua própria autenticação Spotify e pareamento Bluetooth.

Ainda não existe uma imagem completa pronta para flash ou um comando único que instale toda a experiência. Os APKs publicados e o resultado no tablet do desenvolvedor não comprovam essa instalação limpa. Contribuições e testes em um segundo SM-T560 devem informar versão/commit e a etapa executada, sem enviar credenciais ou dumps pessoais.
