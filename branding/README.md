# Branding — Polvo OS

Identidade visual própria (azul-marinho + teal, tema escuro,
fonte Cantarell).

- `wallpapers/` — papéis de parede do Polvo OS (ainda não há arte final).
- `icons/` — ícones próprios / conjunto de ícones escolhido.
- `themes/` — tema GTK, cores e tipografia.

**Status em 2026-12-08: interface sobre o Niri.** O papel de
parede (`wallpapers/polvo-os-wallpaper.jpg`, fundo do mar com
silhueta de polvo) e o ícone (`icons/polvo.png`, polvo em teal
sobre azul-marinho) são assets reais, gerados para a 0.1, e entram
na ISO via `config/includes.chroot/` (papel de parede em
`/usr/share/backgrounds/`, ícone em `/usr/share/icons/hicolor/`).
A configuração da interface (barra superior Waybar, dock inferior
Waybar, visão geral do Niri, Fuzzel, tema Adwaita-dark, fonte
Cantarell) também vive em `config/includes.chroot/etc/skel/` — é
o que o usuário live recebe no primeiro boot. `themes/` continua
placeholder: um tema GTK próprio, desenhado do zero, ainda não
existe (a interface usa Adwaita-dark, do trixie).
