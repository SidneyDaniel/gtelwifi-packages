# Atualizações assinadas

Repositório: https://sidneydaniel.github.io/gtelwifi-packages/packages/edge

O cliente acrescenta `/armv7/APKINDEX.tar.gz`. Não acrescente armv7 na linha de `/etc/apk/repositories`. O primeiro índice e Cliamp 2.3.0-r1 foram publicados e verificados no tablet em 30/11/2026.

## Confiança inicial

Baixe a chave pública de `https://raw.githubusercontent.com/SidneyDaniel/gtelwifi-packages/main/keys/gtelwifi-ci.rsa.pub`, confira o SHA-256 abaixo por este documento revisado e copie-a para `/etc/apk/keys/gtelwifi-ci.rsa.pub` com modo 0644. Nunca use `--allow-untrusted` para contornar assinatura.

```text
98c6561297576d108a412cbbccf8547bb61d30cd6117d0ddd28f44be183316df  gtelwifi-ci.rsa.pub
```

No tablet, depois da publicação:

```sh
curl -fL https://raw.githubusercontent.com/SidneyDaniel/gtelwifi-packages/main/keys/gtelwifi-ci.rsa.pub -o /tmp/gtelwifi-ci.rsa.pub
printf '%s  %s\n' '98c6561297576d108a412cbbccf8547bb61d30cd6117d0ddd28f44be183316df' /tmp/gtelwifi-ci.rsa.pub | sha256sum -c -
sudo install -m 0644 /tmp/gtelwifi-ci.rsa.pub /etc/apk/keys/gtelwifi-ci.rsa.pub
sudo cp -p /etc/apk/repositories /etc/apk/repositories.before-gtelwifi-ci
```

Adicione uma única linha ao arquivo `/etc/apk/repositories`:

```text
https://sidneydaniel.github.io/gtelwifi-packages/packages/edge
```

```sh
sudo apk update
sudo apk upgrade --simulate cliamp
sudo apk upgrade cliamp
```

O comando seleciona o pacote alvo, mas dependências resolvidas pelo APK também podem mudar; confira a simulação. Para uma nova receita gerar upgrade, aumente `pkgrel` ou `pkgver`. Não substitua um `.apk` mantendo o mesmo nome e versão. Não use `apk upgrade --prune`, que já removeu componentes personalizados deste port.

## Assinatura no CI

`APK_SIGNING_KEY` é um secret criptografado do repositório, autorizado pelo proprietário. A chave pública está em `keys/`; a privada nunca entra em commits, artefatos ou logs. Build de PR não recebe essa chave. Publicação ocorre por execução manual no branch main, com aprovação do proprietário no ambiente `apk-publication` antes da assinatura. A cópia local de recuperação é guardada fora deste repositório com modo 0600.

## Recuperação e rotação

Antes de atualizar, mantenha o `.apk` anterior e acesso SSH/recovery. Prefira corrigir a receita e publicar com release maior. Um downgrade precisa de versão exata disponível e simulação prévia. Para rotacionar a assinatura, distribua primeiro a nova chave pública, valide nos clientes e só depois troque o secret; retire a antiga após migração.

Quickshell usa APIs privadas do Qt: não atualizar sem validar a combinação de versões. O kernel exige revisão separada do boot e das partições: instalar o APK não comprova que a imagem de boot foi atualizada.

## Referências

- https://github.com/alpinelinux/apk-tools/blob/master/doc/apk-repositories.5.scd
- https://github.com/alpinelinux/abuild/blob/master/abuild-sign.in

## Estado da instalação inicial — 30/11/2026

A URL já está configurada no tablet, e a chave pública já foi instalada. `apk update`, `apk policy cliamp`, `apk verify` do APK publicado e `apk upgrade --simulate cliamp` passaram. Backup dos repositórios: `/etc/apk/repositories.before-gtelwifi-ci-20261130`. Não foi necessário reinstalar Cliamp, pois a versão instalada e a publicada são ambas 2.3.0-r1.

Para promover um Cliamp já compilado sem repetir o build, execute o workflow **Promote verified Cliamp build**, informe o run_id do build manual de main e aprove o ambiente apk-publication. O workflow confere origem, branch, ancestralidade do commit, resultado do job e checksums antes de assinar. Para alterações novas, aumente pkgrel e use **Publish signed APK repository**.

## Mídia e energia em uma sessão existente

A receita `gtelwifi-session` é para um SM-T560 ARMv7 já configurado. O build de teste do GitHub não adiciona pacotes ao índice assinado. **Só use os comandos de instalação depois da publicação assinada.** A atualização do Cliamp, por si só, não atualiza os scripts. Não há gatilho de instalação no perfil, reinício de serviço ou alteração de boot.

```sh
sudo apk update
apk policy gtelwifi-session
sudo apk add --simulate gtelwifi-session
# Após conferir a transação, na primeira instalação
sudo apk add gtelwifi-session
# Nas próximas versões, revisar antes de executar
sudo apk upgrade --simulate gtelwifi-session
sudo apk upgrade gtelwifi-session
```

Como `user`, sem sudo, confira os grupos separadamente.

```sh
gtelwifi-session plan media
gtelwifi-session plan power
```

Cada prévia mostra os arquivos diferentes e o comando de aplicação com um identificador calculado sobre o conteúdo. Compare versões locais com `diff -u ~/.local/bin/gtelwifi-media /usr/share/gtelwifi-session/gtelwifi-media` ou o par correspondente. A aplicação substitui os arquivos listados por inteiro. Se houver personalizações, revise-as antes de aplicar. Um arquivo modificado após a prévia invalida o identificador. Arquivos ausentes, de outro usuário ou redirecionados impedem a aplicação do grupo.

- `media` entrega o controle da Central e o inicializador do Soloist. Preserva favoritas, conta e saída escolhida. Requer a Central, Cliamp, BlueALSA, FFmpeg compatível e o runtime Soloist já configurados. O diagnóstico da próxima partida fica no link privado `~/.cache/gtelwifi-media/spotify-startup`, com horários e nomes de etapas. O controle local pode responder antes da ativação pelo celular.
- `power` entrega o painel Quickshell, lançador, menu, helpers de energia/suspensão e dois atalhos. Preserva as preferências individuais. Requer a configuração prévia de X11, elogind, permissões e helpers do port. Painel e lançador podem carregar as alterações na próxima sessão. Não instala regras de privilégio.
- O pacote não inclui o cliente proprietário, o Badwolf experimental, configurações pessoais, imagens de boot ou kernel. A fixação do kernel permanece independente.

O backup fica em `~/.local/state/gtelwifi-session/<grupo>/`. Para restaurar a última troca, execute `gtelwifi-session rollback media` ou `gtelwifi-session rollback power` antes de remover o APK. A restauração recusa alterações posteriores e cria outro backup. Remover o APK sozinho não restaura o perfil.

## Verificação automática no GitHub

[ARMv7 update candidates](https://github.com/SidneyDaniel/gtelwifi-packages/actions/workflows/updates.yml) roda diariamente às 09h23 UTC (06h23 em Brasília) na branch principal. O horário é o agendado, sujeito à fila do GitHub. Para verificar antes, abra **Run workflow** em `main` e escolha `all` ou um nome. O tablet pode ficar desligado.

| Seleção | Origem e limites |
|---|---|
| `cliamp` | Até 100 releases do projeto bjarneo/cliamp. Ignora rascunhos, prévias e versões sem três números. Mantém a linha 2.x enquanto a Central usa IPC v2. Verifica métodos essenciais e aplica o patch de 12 FPS sem tolerância a contexto divergente. |
| `quickshell` | Tags do espelho quickshell-mirror/quickshell. Na série 0.x, só aceita atualizações dentro da mesma versão menor. Consulta o índice Alpine edge/community armv7 e compara Qt Base, Declarative e os dois pacotes private-dev com as versões fixadas. Uma divergência exige revisão manual. |
| `sxmo-dwm-gtelwifi-gaps` | Tags numéricas do fork SXMO no SourceHut. Testa os patches locais em ordem antes da compilação. |
| `gtelwifi-session` | Compila a receita revisada em pushes para main que alterem a receita ou o controle da Central. Também pode ser executado manualmente. Não faz parte da busca diária `all`. |

A página **Summary** mostra a receita atual, a candidata e a versão mais nova. Verde pode significar que nada precisava ser compilado ou que a mudança de série/ABI requer revisão. Verifique o resumo e o passo de build. Falhas de rede, patch, contrato da Central ou compilação são reportadas no job do pacote. Os demais continuam independentemente.

O job de fonte externa confere o commit da tag após o download e prepara um arquivo de fonte com `git archive`. As alterações de versão, checksums e receita ficam no runner descartável. O artefato `candidate-*` contém APK de teste, receita, patches e metadados de origem. O arquivo `candidate.json` identifica o commit upstream e o hash da fonte. `source-commit.txt` identifica o commit deste repositório. A verificação estática inclui versão, arquitetura e executável ARM32. Ainda são necessários testes reais de compatibilidade. A consulta de tags e hashes não autentica a identidade dos autores.

A tarefa agendada pula uma candidata enquanto houver artefato correspondente (retenção solicitada de 60 dias). Uma execução manual permite repetir o teste. A compilação usa o GitHub Actions, sem uma sessão de IA. O consumo de minutos e armazenamento segue as condições da conta.

### Publicação continua separada

A automação tem acesso de leitura ao repositório, sem chave de publicação. Não altera `main`, `gh-pages`, o índice assinado ou o tablet. Nem o kernel nem o pacote de dispositivo são elegíveis. A promoção direta rejeita execuções de `updates.yml`, inclusive manuais. Para distribuir uma candidata, revise a diferença, obtenha a fonte do commit indicado, confira os hashes, atualize a receita e o manifesto em uma mudança revisada e use o fluxo de publicação protegido. Não instale um artefato de teste com verificação de assinatura desabilitada.
