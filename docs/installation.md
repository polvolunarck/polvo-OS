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
- O sistema entra no Live com Niri (compositor Wayland) + LightDM.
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

A interface Polvo OS já vem na ISO: Niri (compositor Wayland) com
barra superior escura (botão Atividades, espaços de trabalho,
relógio centralizado com calendário ao clicar, rede, áudio,
bateria e bandeja do sistema), dock em baixo com os aplicativos
abertos, visão geral (Mod+O ou botão Atividades), busca de
aplicativos com Fuzzel (Mod+D ou Mod+R), tema Adwaita-dark com
fonte Cantarell, papel de parede próprio.

- [ ] Niri abre com a interface Polvo OS (barra superior + dock inferior)
- [ ] Rede cabeada / Wi-Fi listada no NetworkManager (ícone na bandeja)
- [ ] Som (PipeWire) funcionando
- [ ] Instalador abre sem erro (modo texto)
- [ ] Mod+D abre a busca do Fuzzel
- [ ] Mod+O abre a visão geral
- [ ] Dock mostra os aplicativos abertos; clicar foca a janela
