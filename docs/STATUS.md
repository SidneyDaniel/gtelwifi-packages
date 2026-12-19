# Estado técnico e pendências

Consolidado em 2026-11-30 a partir de registros locais até 2026-11-18. O SSH USB respondeu após reconexão em 30/11: armv7, kernel 3.10.17, apk-tools 3.0.9-r0, Cliamp 2.3.0-r1 e Quickshell 0.3.2-r0. A chave pública do CI foi instalada e verificada. Os demais estados abaixo são históricos, não testes repetidos nesta etapa.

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

## CI em 30/11

Receitas, validação de checksums, cinco testes de manipulação dos pacotes e ShellCheck passaram no GitHub. Build remoto Cliamp concluído (run 46428953153). Pacote 2.3.0-r1 promovido pelo run 46432334884; APK e índice assinados publicados no Pages. No tablet, apk verify aceitou o pacote, apk update aceitou o índice, apk policy mostrou a URL permanente e a simulação seletiva terminou sem mudanças, pois a versão instalada já é a mesma. Os arquivos de interface e helpers pessoais ainda não são empacotados pelo CI; manter como próxima tarefa separada.

## Kernel experimental 3.10.17-r10 — 19/12/2026

A receita para o SM-T560 habilita namespaces e adapta `memfd_create` e os quatro selos de arquivo tradicionais para ARMv7. O código de memória compartilhada deriva do [Linux v3.18](https://github.com/torvalds/linux/tree/v3.18) e do [Linux v4.4.302](https://github.com/gregkh/linux/blob/v4.4.302/mm/shmem.c). As adaptações de UID/GID preservam exFAT e a contabilidade de rede. O sdcardfs legado do Android foi desativado. MMC, VFAT e exFAT continuam habilitados.

A imagem local passou nas verificações de estrutura, símbolos, ramdisk e tabela SPRD. O tablet permanece na r9. O boot da r10, o isolamento do WebKit e a abertura do Badwolf ainda precisam de teste físico. Revisar a exposição de namespaces de usuário neste kernel antigo e os avisos de build antes do uso. A geração do APK é independente da gravação da partição KERNEL.
