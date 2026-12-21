#!/bin/sh
# Polvo OS — Fase 38: gera os pacotes nossos (.deb) da fase.
# Uso: sh packages/build-packages.sh <dir-saida>
# Gera: polvo-os (metapacote/marcador), polvo-os-keyring,
# polvo-os-config, polvo-desktop (reempacotado versionado).
# O driver polvo-aic8800dc-<kernel> e gerado no hook 0200 (precisa
# compilar contra os headers dentro do chroot) e instalado antes
# do metapacote pelo hook 0210.
set -eu
OUT="${1:?uso: build-packages.sh <dir-saida>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# No chroot (hook 0210, sem workflow novo) nao ha arquivo FASE:
# a fase vem de /etc/polvo-fase ou da variavel POLVO_FASE.
if [ -n "${POLVO_FASE:-}" ]; then FASE="$POLVO_FASE"
elif [ -f "$ROOT/FASE" ]; then FASE="$(tr -d '[:space:]' < "$ROOT/FASE")"
else FASE="$(tr -d '[:space:]' < /etc/polvo-fase)"; fi
PUBKEY="${POLVO_PUBKEY:-$ROOT/packages/polvo-os-archive-keyring.asc}"
[ -f "$PUBKEY" ] || PUBKEY=/usr/lib/polvo/polvo-os-archive-keyring.asc
KERNEL="6.12.117+deb13-amd64"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdeb() { # $1 = dir da arvore (com DEBIAN/control)
    # umask do build (0007) deixaria a chave 660 e o _apt nao
    # conseguiria ler o keyring (assinatura recusada, provado VM)
    find "$1" -type d -exec chmod 755 {} +
    find "$1" -type f -exec chmod a+r {} +
    chmod 755 "$1" "$1/DEBIAN"
    dpkg-deb --build --root-owner-group "$1" "$OUT" >/dev/null
}

# ---------------- polvo-os-keyring ----------------
D="$WORK/keyring"; mkdir -p "$D/DEBIAN" "$D/usr/share/keyrings" "$D/etc/apt/trusted.gpg.d" \
    "$D/etc/apt/sources.list.d" "$D/usr/share/doc/polvo-os-keyring"
gpg --dearmor < "$PUBKEY" \
    > "$D/usr/share/keyrings/polvo-os-archive-keyring.gpg"
cat > "$D/etc/apt/sources.list.d/polvo.sources" <<'EOF'
Types: deb
URIs: https://polvolunarck.github.io/polvo-OS-apt/
Suites: polvo
Components: main
Signed-By: /usr/share/keyrings/polvo-os-archive-keyring.gpg
EOF
cat > "$D/DEBIAN/control" <<EOF
Package: polvo-os-keyring
Version: $FASE
Architecture: all
Maintainer: Polvo OS <polvo-os@localhost>
Description: Chave publica e fonte apt do Polvo OS
 Chave de assinatura do repositorio apt do Polvo OS e o arquivo
 de fonte (deb822) que aponta para ele. A confianca nasce da ISO.
EOF
mkdeb "$D"

# ---------------- polvo-os-config ----------------
D="$WORK/config"; mkdir -p "$D/DEBIAN" "$D/etc/apt/sources.list.d" \
    "$D/etc/apt/preferences.d" "$D/etc/apt/apt.conf.d" \
    "$D/usr/share/polvo" "$D/usr/share/applications" "$D/usr/bin" \
    "$D/usr/lib/polvo" "$D/usr/share/polkit-1/actions" \
    "$D/usr/share/keyrings" "$D/etc/apt/trusted.gpg.d"
printf '%s\n' "$FASE" > "$D/etc/polvo-fase"
cat > "$D/etc/apt/sources.list.d/debian.sources" <<'EOF'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
# Fonte Dux Labs (Niri), mesma do build; chave publica embarcada.
DUXKEY="${POLVO_DUXKEY:-$ROOT/config/archives/dux-labs.key.chroot}"
if [ -f "$DUXKEY" ]; then
    gpg --dearmor < "$DUXKEY" > "$D/etc/apt/trusted.gpg.d/dux-labs.gpg" 2>/dev/null || \
        cp "$DUXKEY" "$D/etc/apt/trusted.gpg.d/dux-labs.gpg"
else
    # No chroot a chave Dux ja esta no apt (archives do live-build)
    gpg --dearmor < /usr/lib/polvo/dux-labs.asc > "$D/etc/apt/trusted.gpg.d/dux-labs.gpg"
fi
# Trava (cinto extra, ADR 0047 §3.3): o metapacote generico do
# Debian nunca entra; o kernel versionado que o polvo-os pede
# tem outro nome e nao e afetado.
cat > "$D/etc/apt/preferences.d/polvo-kernel" <<'EOF'
Package: linux-image-amd64
Pin: release *
Pin-Priority: -1
EOF
# Atualizacao nao pode travar esperando resposta de conffile.
cat > "$D/etc/apt/apt.conf.d/52polvo-atualizador" <<'EOF'
Dpkg::Options { "--force-confold"; };
EOF
cat > "$D/usr/share/polvo/os-release" <<EOF
PRETTY_NAME="Polvo OS — Fase $FASE"
NAME="Polvo OS"
VERSION_ID="$FASE"
VERSION="$FASE"
ID=polvo
ID_LIKE=debian
HOME_URL="https://github.com/polvolunarck/polvo-OS"
SUPPORT_URL="https://github.com/polvolunarck/polvo-OS"
BUG_REPORT_URL="https://github.com/polvolunarck/polvo-OS/issues"
EOF
cat > "$D/usr/bin/polvo-atualizar" <<'EOS'
#!/bin/sh
# Botao "Atualizar o sistema" (Fase 38). No live nao atualiza:
# o kernel que boota e o do pendrive (ADR 0047 §5.2).
if grep -qw 'boot=live' /proc/cmdline 2>/dev/null || [ -d /run/live ]; then
    MSG="Voce esta no modo live (pendrive). Para atualizar sem regravar o pendrive, instale o Polvo OS no HD e use este botao no sistema instalado. No live, a forma de atualizar e gravar a ISO da fase nova."
    if command -v zenity >/dev/null 2>&1; then
        zenity --info --title="Atualizar o sistema" --text="$MSG" 2>/dev/null || true
    elif command -v notify-send >/dev/null 2>&1; then
        notify-send "Atualizar o sistema" "$MSG" || true
    else
        echo "$MSG"
    fi
    exit 0
fi
exec gnome-software --mode=updates
EOS
chmod 755 "$D/usr/bin/polvo-atualizar"
cat > "$D/usr/share/applications/polvo-atualizar.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Atualizar o sistema
Comment=Ver e instalar atualizacoes do Polvo OS
Exec=polvo-atualizar
Icon=system-software-update
Terminal=false
Categories=System;Settings;
Keywords=atualizar;update;upgrade;
EOF
# Reparo pos-falha (ADR 0047 §4.3), via polkit, argumentos fixos.
cat > "$D/usr/lib/polvo/polvo-reparar" <<'EOS'
#!/bin/sh
set -x
export DEBIAN_FRONTEND=noninteractive
dpkg --configure -a
apt-get -f install -y
# se o reparo removeu o metapacote (config meio-atualizado),
# traz ele de volta: sem polvo-os a trava some
apt-get install -y --no-install-recommends polvo-os || true
apt-get check
EOS
chmod 755 "$D/usr/lib/polvo/polvo-reparar"
cat > "$D/usr/share/polkit-1/actions/org.polvo.reparar.policy" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<policyconfig>
  <action id="org.polvo.reparar">
    <description>Reparar atualizacao do Polvo OS</description>
    <message>Autentique para reparar a atualizacao</message>
    <defaults>
      <allow_any>auth_admin</allow_any>
      <allow_inactive>auth_admin</allow_inactive>
      <allow_active>auth_admin_keep</allow_active>
    </defaults>
    <annotate key="org.freedesktop.policykit.exec.path">/usr/lib/polvo/polvo-reparar</annotate>
  </action>
</policyconfig>
EOF
cat > "$D/DEBIAN/postinst" <<'EOS'
#!/bin/sh
set -e
# os-release nosso via divert (o /usr/lib/os-release e do
# base-files; o divert faz a atualizacao dele nao desfazer).
if ! dpkg-divert --list /usr/lib/os-release | grep -q polvo-os-config; then
    dpkg-divert --package polvo-os-config --add --rename \
        --divert /usr/lib/os-release.debian /usr/lib/os-release || true
fi
cp /usr/share/polvo/os-release /usr/lib/os-release
# Teclado ABNT2 so se ainda nao houver layout definido (nao
# desfaz escolha da pessoa a cada atualizacao de config).
if [ ! -f /etc/default/keyboard ] || \
   ! grep -q '^XKBLAYOUT=..' /etc/default/keyboard; then
    cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="br"
XKBVARIANT="abnt2"
XKBOPTIONS=""
BACKSPACE="guess"
EOF
fi
# Linha cdrom ativa faria o apt pedir a midia.
if [ -f /etc/apt/sources.list ]; then
    sed -i 's|^deb cdrom:|# deb cdrom:|' /etc/apt/sources.list || true
    # debian.sources ja cobre o Debian; linha duplicada no
    # sources.list (live) so gera aviso do apt
    sed -i 's|^deb http://deb.debian.org|# deb http://deb.debian.org|; s|^deb http://security.debian.org|# deb http://security.debian.org|' \
        /etc/apt/sources.list || true
fi
exit 0
EOS
chmod 755 "$D/DEBIAN/postinst"
cat > "$D/DEBIAN/control" <<EOF
Package: polvo-os-config
Version: $FASE
Architecture: all
Maintainer: Polvo OS <polvo-os@localhost>
Depends: polvo-os-keyring
Description: Configuracao do sistema Polvo OS (Fase $FASE)
 Fontes apt (Debian, Dux Labs, Polvo), trava do metapacote de
 kernel do Debian, marcador de fase, os-release, botao
 Atualizar e reparo de atualizacao.
EOF
mkdeb "$D"

# ---------------- polvo-desktop versionado ----------------
# Reempacota o .deb commitado so trocando a versao (sai do
# 0.1.0-1 congelado; o apt passa a enxergar atualizacao).
SRC_DEB="$(ls "$ROOT"/config/packages.chroot/polvo-desktop_*.deb 2>/dev/null | head -1)"
mkdir -p "$WORK/desktop"
if [ -n "$SRC_DEB" ]; then
    dpkg-deb -R "$SRC_DEB" "$WORK/desktop"
else
    # No chroot: reempacota a partir dos arquivos ja instalados
    # (lista do dpkg), sem precisar do .deb original.
    mkdir -p "$WORK/desktop/DEBIAN"
    dpkg-query -L polvo-desktop | while IFS= read -r f; do
        if [ -f "$f" ] && [ ! -L "$f" ]; then
            mkdir -p "$WORK/desktop$(dirname "$f")"
            cp -p "$f" "$WORK/desktop$f"
        elif [ -L "$f" ]; then
            mkdir -p "$WORK/desktop$(dirname "$f")"
            cp -P "$f" "$WORK/desktop$f"
        fi
    done
    dpkg-query -s polvo-desktop | sed -n '1,/^Description:/p' \
        | grep -vE '^(Status|Conffiles):' > "$WORK/desktop/DEBIAN/control"
    for sc in postinst prerm postrm; do
        [ -f "/var/lib/dpkg/info/polvo-desktop.$sc" ] && \
            cp "/var/lib/dpkg/info/polvo-desktop.$sc" "$WORK/desktop/DEBIAN/$sc" && \
            chmod 755 "$WORK/desktop/DEBIAN/$sc"
    done
fi
sed -i "s/^Version:.*/Version: 0.1.0+polvo$FASE/" \
    "$WORK/desktop/DEBIAN/control"
mkdeb "$WORK/desktop"

# ---------------- polvo-os (metapacote / trava) ----------------
D="$WORK/meta"; mkdir -p "$D/DEBIAN" "$D/usr/share/metainfo" \
    "$D/usr/share/doc/polvo-os"
cat > "$D/usr/share/metainfo/org.polvo.os.metainfo.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<component type="operating-system">
  <id>org.polvo.os</id>
  <name>Polvo OS</name>
  <summary>Sistema Polvo OS — Fase $FASE</summary>
  <description><p>Atualizacao do sistema Polvo OS para a Fase $FASE, incluindo kernel e driver Wi-Fi combinando.</p></description>
  <releases><release version="$FASE"/></releases>
</component>
EOF
# polvo-desktop >= 0.1.0-1 (nao +polvo$FASE): na ISO o desktop
# instalado e o .deb base de config/packages.chroot e a etapa
# binaria do live-build o reinstala; exigir +polvo$FASE fazia o
# apt tentar downgrade removendo este metapacote (run
# 50783965725). O .deb +polvo$FASE (conteudo identico) vai p/ o
# pool e entra como atualizacao normal. Apertar p/ +polvo$FASE
# quando o .deb base de packages.chroot ja for o versionado.
cat > "$D/DEBIAN/control" <<EOF
Package: polvo-os
Version: $FASE
Architecture: all
Maintainer: Polvo OS <polvo-os@localhost>
Depends: linux-image-$KERNEL, polvo-aic8800dc-$KERNEL, polvo-os-config (= $FASE), polvo-os-keyring (>= $FASE), polvo-desktop (>= 0.1.0-1), packagekit, gnome-software, gnome-software-plugin-deb
Conflicts: linux-image-amd64
Description: Polvo OS — Fase $FASE (metapacote)
 Marcador da fase e trava kernel x driver Wi-Fi: kernel novo
 so entra junto do driver AIC8800DC compilado para ele.
EOF
mkdeb "$D"

ls -l "$OUT"
