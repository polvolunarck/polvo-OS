# Polvo OS

A lightweight Debian-based Linux distribution.

**Lightweight by design. Yours by nature.**

## Specifications

- Debian 13 Trixie
- AMD64 / x86_64
- XFCE desktop, com experiência própria (visão geral de aplicativos,
  dock, painel superior e pesquisa centralizada — em construção)
- GNOME-inspired interface
- Live USB, com persistência opcional
- Debian Live Installer
- Persistent storage support

## Build

The ISO is built using Debian live-build through GitHub Actions.

```sh
# local (host Debian, como root)
./scripts/build-local.sh
# GitHub Actions: Actions → Build Polvo OS → Run workflow
```

Saída: `live-image-amd64.hybrid.iso` + `SHA256SUMS`.
Ver `docs/installation.md`.

## Project

Polvo OS 0.1 Live.

Desenvolvimento no Termux (`git`, `gh`, `openssh`, `nano`) +
compilação no GitHub Actions. O Termux **não compila** a ISO —
ele só edita o projeto e envia ao GitHub.

## Estrutura

```text
polvo-os/
├── .github/workflows/build-iso.yml   build no GitHub Actions
├── auto/config                       live-build (trixie, amd64, iso-hybrid)
├── archive/aic8800dc/                driver Wi-Fi AIC8800DC (suspenso na 0.1, preservado)
├── config/package-lists/polvo.list.chroot
├── config/hooks/live/                (vazio na 0.1)
├── config/includes.chroot/           (vazio na 0.1)
├── config/includes.binary/           (vazio por enquanto)
├── branding/                         identidade visual (placeholder)
├── scripts/build-local.sh            build local
├── scripts/verify-iso.sh             checagem da ISO
├── docs/installation.md              instalar / Live USB / persistência
└── README.md
```

## Wi-Fi

Rede convencional do Debian: NetworkManager + drivers já incluídos
no kernel (Intel, Realtek e outros) e firmware dos pacotes
`firmware-linux*`, `firmware-iwlwifi` e `firmware-realtek`.

O adaptador USB AIC8800DC **não é suportado na 0.1**. O driver
out-of-tree (`shenmintao/aic8800d80`) foi suspenso por decisão de
escopo em 2026-12-06 e o trabalho existente está preservado em
`archive/aic8800dc/` para uma versão futura — nada dele entra na
ISO 0.1.

## Status — ler antes de usar

- **Primeiro build da ISO ainda não testado** (nem local, nem no
  GitHub Actions). A lista de pacotes foi verificada contra o
  índice do Debian Trixie em 2026-12-06 (todos existem), mas só
  o build real prova a ISO.
- O teste de compilação do driver AIC8800DC num chroot Trixie
  6.12.x, iniciado antes da suspensão do driver, pode terminar
  normalmente; o relatório dele fica em
  `archive/aic8800dc/TEST-REPORT.md`, separado da 0.1.
- **Teste físico de Wi-Fi não feito** (sem hardware aqui).
- **LICENSE pendente:** nenhuma licença foi escolhida nesta
  entrega — não inventei uma. Decida a licença antes do primeiro
  release público.
- Esta árvore foi reconstruída neste ambiente porque o repositório
  original do Polvo OS não foi localizado (nem no disco, nem
  público no GitHub). Não faça push sem revisar: copie os arquivos
  para o repositório real (`Polvo-OS`) ou adote esta árvore.
