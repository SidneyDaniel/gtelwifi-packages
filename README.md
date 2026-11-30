# Pacotes postmarketOS para Samsung SM-T560

Receitas e automação de build para o Galaxy Tab E 9.6 Wi-Fi, arquitetura `armv7`.

Este repositório publica apenas código e documentação técnica revisados. Não contém EFS, firmware proprietário, credenciais, transcrições ou imagens pessoais do tablet.

## Atualizar o tablet

O repositório precisa primeiro ter pacotes e índice assinados publicados e sua chave pública instalada no dispositivo. Veja [atualização](docs/UPDATES.md).

```sh
sudo apk update
sudo apk upgrade cliamp
```

`apk update` atualiza os índices; `apk upgrade` instala as versões novas. Evite atualizar todos os pacotes de Alpine edge indiscriminadamente: Quickshell usa APIs privadas do Qt e requer versões compatíveis.

## Desenvolvimento

- [Estado e pendências](docs/STATUS.md)
- [Operação, assinatura e atualização](docs/UPDATES.md)
- Workflows e receitas ficam em `.github/workflows`, `ci` e `recipes`.

A compilação valida o pacote; instalação, áudio por toque, retomada da suspensão e boot precisam de validação no aparelho. Pacote de kernel não garante atualização da partição de boot.
