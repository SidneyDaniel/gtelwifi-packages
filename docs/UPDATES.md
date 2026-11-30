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
