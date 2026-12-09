# Polvo OS

A lightweight Debian-based Linux distribution.

**Lightweight by design. Yours by nature.**

## Specifications

- Debian 13 Trixie
- AMD64 / x86_64
- Polvo Desktop 0.1 (sessão padrão: Niri + shell próprio em Rust),
  com experiência inspirada no GNOME (painel, dock, grade de
  aplicativos, visão geral e pesquisa); a sessão Niri original
  continua disponível no login; o GNOME de verdade (otimizado,
  sessão Wayland) também está disponível no login como alternativa
  — a sessão padrão continua o Polvo Desktop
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
├── config/hooks/                     (sem hooks na 0.1)
├── config/includes.chroot/           configs e assets da ISO (Niri, Waybar, Fuzzel, GTK, LightDM)
├── config/includes.binary/           (vazio por enquanto)
├── branding/                         identidade visual (papel de parede e ícone)
├── scripts/build-local.sh            build local
├── scripts/verify-iso.sh             checagem da ISO
├── docs/installation.md              instalar / Live USB / persistência
└── README.md
```

## Wi-Fi

Rede convencional do Debian: NetworkManager + drivers já incluídos
no kernel (Intel, Realtek e outros) e firmware do pacote
`firmware-realtek` (a dieta leve de 2026-12-07 removeu
`firmware-linux` e `firmware-iwlwifi`, então Wi-Fi Intel e GPU AMD
ficam sem firmware na 0.1).

O adaptador USB AIC8800DC **não é suportado na 0.1**. O driver
out-of-tree (`shenmintao/aic8800d80`) foi suspenso por decisão de
escopo em 2026-12-06 e o trabalho existente está preservado em
`archive/aic8800dc/` para uma versão futura — nada dele entra na
ISO 0.1.

## Status — ler antes de usar

- **0.1 é uma candidata, não um release.** A ISO é construída
  pelo GitHub Actions (release rolante `v0.1-candidate`) e já
  foi testada em VM e em hardware real: o desktop Niri abre no
  PC de teste (Intel HD, sem placa dedicada) e a sessão Wayland
  sobe com Waybar, Fuzzel, mako e nm-applet. A sessão padrão
  agora é o Polvo Desktop (Niri + shell próprio); o login gráfico
  com o shell subindo ainda não foi provado em hardware real.
- **Atalhos principais:** Mod+T terminal, Mod+D/Mod+R busca de
  aplicativos (Fuzzel), Mod+A grade de aplicativos, Mod+E arquivos,
  Mod+O visão geral, Mod+L bloqueio de tela, Alt+Tab alternar janelas.
- **Teste físico de Wi-Fi não feito** (sem hardware aqui).
- **LICENSE pendente:** nenhuma licença foi escolhida nesta
  entrega — não inventei uma. Decida a licença antes do primeiro
  release público.
