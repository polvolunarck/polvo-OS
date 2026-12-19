#!/bin/sh
# Polvo OS — finalização da instalação (Fase 36)
# Destino no repo: config/includes.installer/polvo-finish-install.sh
# Chamado pelo preseed/late_command, rodando no ambiente do
# debian-installer com o sistema instalado montado em /target.
#
# Por que existe (provado na instalação da Fase 34, RELATORIO.md):
# o live-installer copia o squashfs por cima do alvo DEPOIS das telas
# de usuário/idioma do instalador. Resultado medido no disco:
#   - o usuário criado no instalador ("teste") NÃO existia no sistema
#     instalado; só a conta live (com a senha do dono da ISO) entrou;
#   - /etc/default/locale ficou LANG=C.UTF-8 (greeter/GNOME em inglês)
#     mesmo escolhendo Português (Brasil) no instalador;
#   - /etc/default/keyboard ficou XKBLAYOUT=br sem variante abnt2;
#   - hostname ficou "debian";
#   - /etc/apt/sources.list ficou sem nenhuma fonte do Debian (só o
#     repo de terceiros do Niri): loja vazia ("No App Data Found") e
#     nenhum caminho de atualização.
# Este script reaplica as escolhas no alvo, no fim, quando nada mais
# vai sobrescrevê-las. Não apaga dados do usuário e é idempotente.
set -e
TARGET="${TARGET:-/target}"

# Valores das telas do instalador (debconf do d-i). Em teste fora do
# instalador, podem vir por variável de ambiente.
get() {
    if [ -n "$2" ]; then echo "$2";
    elif command -v debconf-get >/dev/null 2>&1; then debconf-get "$1" 2>/dev/null || true;
    fi
}
USERNAME="$(get passwd/username "${POLVO_USERNAME:-}")"
FULLNAME="$(get passwd/user-fullname "${POLVO_FULLNAME:-}")"
PASS_CRYPTED="$(get passwd/user-password-crypted "${POLVO_PASS_CRYPTED:-}")"
# A senha digitada nas telas fica em passwd/user-password (texto);
# user-password-crypted so existe quando vem preseedada. Na prova
# com rede da Fase 36 so o crypted era lido: veio vazio, o usuario
# nasceu com shadow "!" (bloqueado) e o login era impossivel.
PASS_PLAIN="$(get passwd/user-password "${POLVO_PASS_PLAIN:-}")"
# No late_command o debconf ja nao tem a senha (user-setup consumiu);
# quem guarda e a captura do partman/finish.d, na RAM do instalador.
if [ -z "$PASS_PLAIN" ] && [ -f /tmp/.polvo-user-pass ]; then
    PASS_PLAIN="$(cat /tmp/.polvo-user-pass)"
fi
# NAO apagar a captura: o finish pode rodar 2x (menu do instalador
# reexecutando o preseed) e a copia do squashfs pode sobrescrever o
# shadow entre as execucoes; sem a captura a 2a recria o usuario
# bloqueado (provado na prova com rede 3 da Fase 36). O arquivo
# vive so na RAM do instalador e morre com ele.
HOSTNAME_NEW="$(get netcfg/get_hostname "${POLVO_HOSTNAME:-polvo-os}")"
[ -n "$HOSTNAME_NEW" ] || HOSTNAME_NEW="polvo-os"

# 1. Usuário da pessoa no sistema instalado (se ainda não existir)
if [ -n "$USERNAME" ] && ! grep -q "^${USERNAME}:" "$TARGET/etc/passwd"; then
    in-target useradd -m -s /bin/bash -c "$FULLNAME" \
        -G sudo,cdrom,audio,video,plugdev,netdev,scanner "$USERNAME"
fi
# Senha sempre aplicada (tambem repara conta ja existente bloqueada).
# Texto puro so transita pelo pipe do chpasswd dentro do instalador;
# nunca vai para log nem para o disco em claro.
PASS_APPLIED=""
if [ -n "$USERNAME" ] && grep -q "^${USERNAME}:" "$TARGET/etc/passwd"; then
    if [ -n "$PASS_CRYPTED" ]; then
        in-target usermod -p "$PASS_CRYPTED" "$USERNAME" && PASS_APPLIED="hash"
    elif [ -n "$PASS_PLAIN" ]; then
        printf '%s:%s\n' "$USERNAME" "$PASS_PLAIN" | in-target chpasswd && PASS_APPLIED="chpasswd"
    fi
fi
PASS_PLAIN=""

# 2. Conta live não vai para o disco da pessoa: se o usuário criado
#    não for a conta live, remove a conta live e a home dela. (A ISO
#    é pública; a conta live carrega o hash da senha do dono.)
LIVE_USER="${POLVO_LIVE_USER:-polvolunarck}"
if [ -n "$USERNAME" ] && [ "$USERNAME" != "$LIVE_USER" ] \
   && grep -q "^${LIVE_USER}:" "$TARGET/etc/passwd"; then
    in-target userdel -r "$LIVE_USER" || true
fi

# 3. Idioma, teclado ABNT2 e hostname no alvo
printf 'LANG=pt_BR.UTF-8\n' > "$TARGET/etc/default/locale"
# /etc/locale.conf vence o default no systemd/greeter: na prova com
# rede ele ficou LANG=C.UTF-8 e o greeter abriu em ingles.
printf 'LANG=pt_BR.UTF-8\nLANGUAGE=pt_BR:pt\n' > "$TARGET/etc/locale.conf"
cat > "$TARGET/etc/default/keyboard" <<'EOF'
# KEYBOARD CONFIGURATION FILE
XKBMODEL="pc105"
XKBLAYOUT="br"
XKBVARIANT="abnt2"
XKBOPTIONS=""
BACKSPACE="guess"
EOF
printf '%s\n' "$HOSTNAME_NEW" > "$TARGET/etc/hostname"
if grep -q '^127\.0\.1\.1' "$TARGET/etc/hosts"; then
    sed -i "s/^127\\.0\\.1\\.1.*/127.0.1.1\t$HOSTNAME_NEW/" "$TARGET/etc/hosts"
else
    printf '127.0.1.1\t%s\n' "$HOSTNAME_NEW" >> "$TARGET/etc/hosts"
fi
ln -sf /usr/share/zoneinfo/America/Sao_Paulo "$TARGET/etc/localtime"

# 4. Fontes apt do Debian (a loja e o atualizador dependem disto).
#    O repo de terceiros do Niri continua no arquivo dele.
# Linha cdrom ativa no sources.list faz o apt pedir a midia
# (prova com rede: ficou ativa junto das fontes novas).
if [ -f "$TARGET/etc/apt/sources.list" ]; then
    sed -i 's|^deb cdrom:|# deb cdrom:|' "$TARGET/etc/apt/sources.list"
fi
mkdir -p "$TARGET/etc/apt/sources.list.d"
cat > "$TARGET/etc/apt/sources.list.d/debian.sources" <<'EOF'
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

# 5. Atalho "Instalar" não fica no sistema já instalado
rm -f "$TARGET/usr/share/applications/debian-installer-launcher.desktop"

mkdir -p "$TARGET/var/log"
{
    echo "polvo-finish-install: usuario=$USERNAME hostname=$HOSTNAME_NEW"
    if [ -n "$PASS_APPLIED" ]; then echo "senha: aplicada via $PASS_APPLIED"; else echo "senha: NAO aplicada (debconf sem senha) - login impossivel"; fi
    grep -E "^(${USERNAME}|${LIVE_USER}):" "$TARGET/etc/passwd" || true
} >> "$TARGET/var/log/polvo-finish-install.log" 2>/dev/null || true
echo "polvo-finish-install: ok (usuario=$USERNAME hostname=$HOSTNAME_NEW)"
