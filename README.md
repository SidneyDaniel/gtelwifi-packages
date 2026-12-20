# Pacotes postmarketOS para Samsung SM-T560

Receitas e automação de build para o Galaxy Tab E 9.6 Wi-Fi, arquitetura `armv7`.

Este repositório publica apenas código e documentação técnica revisados. Não contém EFS, firmware proprietário, credenciais, transcrições ou imagens pessoais do tablet.

## Instalar em outro SM-T560

**Experimental:** receitas e fontes são públicas; a interface completa ainda depende de helpers e configurações locais não empacotados. Não há imagem pronta para flash nem instalação completa validada em uma base limpa. Veja [reprodução e dependências pendentes](docs/REPRODUCIBILITY.md) antes de tentar instalar.

A [central de mídia ESCUTA](apps/media-centre/README.md) está versionada separadamente. A URL de pacotes abaixo fornece os pacotes publicados; ela não instala sozinha toda a personalização do tablet.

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

A receita opcional [gtelwifi-session](docs/UPDATES.md#mídia-e-energia-em-uma-sessão-existente) reúne as correções de mídia e energia para tablets já configurados. A instalação disponibiliza a prévia e a reversão por grupo. Confira a disponibilidade no índice assinado antes de instalar.

[Monitoramento diário e builds automáticos ARMv7](docs/UPDATES.md#verificação-automática-no-github) verificam Cliamp, Quickshell e SXMO DWM. Mudanças na receita da sessão também disparam um build. Publicação e atualização do tablet continuam separadas.
