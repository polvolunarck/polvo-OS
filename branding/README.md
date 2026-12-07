# Branding — Polvo OS

Identidade visual própria (não é só um tema do XFCE).

- `wallpapers/` — papéis de parede do Polvo OS (ainda não há arte final).
- `icons/` — ícones próprios / conjunto de ícones escolhido.
- `themes/` — tema GTK/Xfwm, cores e tipografia.

**Status em 2026-12-07: v1 da interface implementada.** O papel de
parede (`wallpapers/polvo-os-wallpaper.jpg`, fundo do mar com
silhueta de polvo) e o ícone (`icons/polvo.png`, polvo em teal
sobre azul-marinho) são assets reais, gerados para a 0.1, e entram
na ISO via `config/includes.chroot/` (papel de parede em
`/usr/share/backgrounds/`, ícone em `/usr/share/icons/hicolor/`).
A configuração da interface (barra superior, dock Plank, Rofi,
tema Adwaita-dark, fonte Cantarell) também vive em
`config/includes.chroot/etc/skel/` — é o que o usuário live
recebe no primeiro boot. `themes/` continua placeholder: um tema
GTK/Xfwm próprio, desenhado do zero, ainda não existe (a v1 usa
Adwaita-dark + Daloa, ambos do trixie).
