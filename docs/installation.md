# Instalação do Polvo OS 0.1 Live

## 1. Gravar o Live USB

Baixe `live-image-amd64.hybrid.iso` (artefato do GitHub Actions) e
confira o SHA256:

```sh
sha256sum -c SHA256SUMS
```

Grave no pendrive (substitua `/dev/sdX` pelo dispositivo certo —
**isso apaga o pendrive**):

```sh
sudo dd if=live-image-amd64.hybrid.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Ou use um gravador gráfico (Balena Etcher, Rufus em modo DD).

## 2. Boot

- Boot pelo pendrive (UEFI ou BIOS — a ISO é híbrida).
- O sistema entra no Live com o Polvo Desktop (Niri + shell próprio) + LightDM.
- Usuário live padrão do Debian Live: `user` (senha `live`).

## 3. Persistência (opcional)

Colocar `persistence` no `bootappend-live` **não cria** a partição
persistente sozinho. Depois de gravar a ISO, crie no pendrive uma
partição adicional:

1. Sistema de arquivos `ext4`.
2. Rótulo (label) `persistence`.
3. Arquivo `/persistence.conf` nessa partição, com o conteúdo:

```text
/ union
```

Sem o espaço antes de `union` — o conteúdo é exatamente `/ union`.
Com isso, alterações no sistema Live sobrevivem ao reboot.

## 4. Instalar no disco

No sistema Live, use o instalador Debian Live
(`debian-installer-launcher`, no menu / área de trabalho). O
instalador copia o sistema live para o disco — incluindo o
NetworkManager, o firmware e as configurações de rede.

Depois de instalar, remova o pendrive e reinicie.

## 5. Wi-Fi

Wi-Fi com drivers já incluídos no kernel do Debian (Intel, Realtek
e outros) funciona pelo NetworkManager, no Live e no sistema
instalado: procure redes no applet ou com
`nmcli device wifi list`.

O adaptador USB AIC8800DC **não é suportado na 0.1** — o driver
foi suspenso e está preservado em `archive/aic8800dc/` para uma
versão futura.

## 6. Primeiro boot — o que conferir

A sessão padrão já vem na ISO: Polvo Desktop (Niri + shell próprio
em Rust) com painel superior (relógio, indicadores, botão Atividades),
dock inferior, grade de aplicativos, visão geral e configurações
rápidas; tema Adwaita-dark com fonte Cantarell, papel de parede
próprio. A sessão Niri original (Waybar + Fuzzel) continua disponível
no seletor de sessão do login, assim como o GNOME de verdade
(otimizado, sessão Wayland) — para usá-lo, saia da sessão, escolha
"GNOME" no seletor de sessão do LightDM e entre. Atenção: no
hardware-alvo (Ironlake, OpenGL 2.1) o GNOME Shell usa renderização
por software (llvmpipe) e tende a ser pesado; o Polvo Desktop
continua sendo a sessão padrão e recomendada.

- [ ] Polvo Desktop abre com o shell próprio (painel + dock inferior)
- [ ] Rede cabeada / Wi-Fi listada no NetworkManager (ícone na bandeja)
- [ ] Som (PipeWire) funcionando
- [ ] Instalador abre sem erro (modo texto)
- [ ] Mod+D abre a busca do Fuzzel
- [ ] Mod+O abre a visão geral
- [ ] Dock mostra os aplicativos abertos; clicar foca a janela
