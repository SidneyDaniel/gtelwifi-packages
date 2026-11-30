# CI e publicação

Em Actions, execute **Build ARMv7 package** e selecione `cliamp` para um build sem secrets. A validação de receitas e scripts também roda em push e pull request.

Para publicar, execute **Publish signed APK repository** no branch main. Ele recompila sem secrets, aguarda aprovação do proprietário no ambiente `apk-publication`, verifica os artefatos, reassina pacotes com `APK_SIGNING_KEY`, preserva versões existentes e assina o índice. A árvore é registrada em gh-pages e implantada pelo Pages Actions.

Os fontes locais pequenos foram preservados byte a byte, com SHA512 de cada APKBUILD e manifesto SHA256 da árvore. O kernel é obtido de commit fixo. pmaports está fixado em commit; pmbootstrap em tag 3.12.1. Os repositórios Alpine edge e a imagem Alpine de assinatura continuam mutáveis: o processo não promete builds idênticos indefinidamente. Quickshell requer as versões exatas do Qt registradas na receita, que podem sair dos mirrors edge.

O cache contém apenas downloads. Chroots, chaves, logs e diretórios pessoais não são publicados. Os artefatos expiram em 14 dias; pacotes promovidos permanecem no repositório Pages. Aumente pkgrel para qualquer alteração; nomes já publicados não podem ser reutilizados com bytes diferentes.

Os seletores kernel e device não substituem procedimentos de boot/flash; precisam de validação separada no aparelho. `device-nonfree-firmware` não é coletado para publicação.

Validação local:

```sh
python3 ci/validate.py
python3 -m unittest discover -s ci -p 'test_*.py' -v
shellcheck -x ci/*.sh
```

A assinatura de cada APK é verificada por apk no contêiner. A assinatura RSA do índice e todas as suas entradas são verificadas sem exigir uma base APK privilegiada; o índice e o APK também foram aceitos pelo apk 3.0.9 do tablet na publicação inicial. Veja docs/UPDATES.md para configuração, recuperação e chave pública.

A base pmaports inclui commits locais do port ausentes no servidor upstream. `vendor/pmaports-0564a3f.tar.gz` é um git archive exato do commit documentado (sem metadados Git), verificado por SHA256. A preparação cria um repositório Git efêmero desse snapshot para o pmbootstrap. pmbootstrap também é conferido pelo commit da tag.

O workflow promote.yml reaproveita apenas Cliamp de builds manuais confiáveis de main, verificando origem, ancestralidade do commit, job de build aprovado e hash dos artefatos. Mantém a mesma aprovação de publicação.
