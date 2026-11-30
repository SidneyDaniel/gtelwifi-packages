# Estado técnico e pendências

Consolidado em 2026-11-30 a partir de registros locais até 2026-11-18. O SSH USB não respondeu na preparação do CI; estado atual não confirmado.

| Área | Evidência histórica | Pendente |
|---|---|---|
| Sistema | postmarketOS, Xorg, DWM/SXMO, Quickshell no SM-T560 | Revalidar boot e recuperação com versões publicadas |
| Cliamp | Rádio, ALSA 44,1 kHz e visualizador a 12 FPS confirmados | Comparar pacote CI com versão instalada |
| Bluetooth | LG-PK3 pareada, A2DP e tom confirmados; menus testados | Recuperação após desconexão e longa duração |
| Spotify | Reprodução interna e Bluetooth confirmadas, runtime isolado, ponte FIFO testada | Renovação do build Soloist que expira; boot e recuperação após desconexão física |
| Interface | Favoritos, brilho, volume, calendário, clima e controles presentes | Toque físico e regressões de cada fluxo |
| Composição | Lampejo de borda e fundo dos submenus investigados | Correção visual comprovada; picom isolado proposto |
| Suspensão | Investigação realizada | Suspender/retomar não comprovado |
| Navegador | Limitações do hardware/kernel identificadas | Opção moderna responsiva não comprovada |
| Data/hora | Chrony com `-F 0`, fuso e menu testados | Reinício e toque físico |

## Documentação que faltava

O resumo antigo era de 10/11 e misturava tarefas históricas com pendências. Esta matriz consolida o que foi confirmado e o que ainda exige teste. As notas privadas do port permanecem no projeto local, fora do GitHub.

## Critério de release

Registrar commit das receitas, versões, hashes dos pacotes, resultado do CI e teste no aparelho. Manter build de teste separado de promoção para o canal de atualização. Não marcar um teste visual ou de boot como aprovado somente porque compilou.
