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
#
# SEM set -e, de proposito: este script roda como preseed/late_command
# dentro do finish-install.d/07preseed. Se ele sair com codigo != 0, o
# 07preseed pede "left unconfigured" e o instalador ABORTA o resto do
# finish-install (07rootskel, 10update-initramfs, 20final-message...),
# caindo no Menu principal em loop, sem a tela "Instalacao completada"
# (provado na prova com rede da Fase 36, ISO bfe5f2ad). Por isso cada
# passo registra o proprio erro no log do alvo e o script SEMPRE sai
# com 0 no fim: falha aqui vira log claro, nao instalacao travada.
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
USER_ERROR=""
if [ -n "$USERNAME" ] && ! grep -q "^${USERNAME}:" "$TARGET/etc/passwd" 2>/dev/null; then
    in-target useradd -m -s /bin/bash -c "$FULLNAME" \
        -G sudo,cdrom,audio,video,plugdev,netdev,scanner "$USERNAME" \
        || USER_ERROR="useradd falhou"
fi
# Senha sempre aplicada (tambem repara conta ja existente bloqueada).
# Texto puro so transita pelo pipe do chpasswd dentro do instalador;
# nunca vai para log nem para o disco em claro.
#
# NUNCA via in-target: o in-target exporta DEBCONF_READFD=0, ou seja o
# stdin dele E o canal debconf. O pipe "user:senha | in-target
# chpasswd" era consumido pelo debconf (syslog da prova com rede da
# Fase 36: "debconf-get: return: line 88: Illegal number:
# teste36:<senha>"), o chpasswd do alvo nao recebia nada, a conta
# ficava shadow "!" e o pipeline ainda retornava 0, entao o log dizia
# "aplicada" com o login impossivel. A rota direta e
# "printf ... | chroot /target chpasswd": o chroot (busybox, presente
# no initrd do d-i) nao tem canal debconf, o stdin do pipe chega
# intacto ao chpasswd do alvo, e a senha em claro nunca toca o disco
# (arquivo temporario no alvo gravaria texto puro no disco da pessoa).
# O hash preseedado vai pelo mesmo caminho com chpasswd -e, em vez de
# usermod -p, para o hash nao ir em argv (visivel no syslog).
CHROOT_BIN="$(command -v chroot 2>/dev/null || echo /usr/sbin/chroot)"
# Confere no shadow do alvo se a conta tem senha utilizavel, sem
# imprimir hash nem senha: campo vazio, "!", "*" ou com prefixo de
# bloqueio ("!$6$...") = login impossivel.
shadow_ok() {
    _field="$(awk -F: -v u="$USERNAME" '$1 == u { print $2; exit }' \
        "$TARGET/etc/shadow" 2>/dev/null)"
    case "$_field" in
        ''|'!'*|'*'*) return 1 ;;
        *) return 0 ;;
    esac
}
# Aplica "usuario:valor" via chroot e so retorna sucesso se o
# chpasswd sair 0 E o shadow confirmar (nao confiar no codigo do
# pipeline sozinho: foi o que mascarou a falha do in-target).
# $1 = valor (texto puro ou hash), $2 = "-e" se ja for hash.
apply_pass() {
    if [ -n "$2" ]; then
        printf '%s:%s\n' "$USERNAME" "$1" \
            | "$CHROOT_BIN" "$TARGET" chpasswd -e
    else
        printf '%s:%s\n' "$USERNAME" "$1" \
            | "$CHROOT_BIN" "$TARGET" chpasswd
    fi
    _rc=$?
    [ "$_rc" -eq 0 ] && shadow_ok
}
PASS_APPLIED=""
PASS_ERROR=""
if [ -z "$USERNAME" ]; then
    PASS_ERROR="sem usuario do instalador (debconf vazio)"
elif ! grep -q "^${USERNAME}:" "$TARGET/etc/passwd" 2>/dev/null; then
    PASS_ERROR="usuario nao existe no alvo (${USER_ERROR:-sem useradd})"
elif [ -n "$PASS_CRYPTED" ]; then
    if apply_pass "$PASS_CRYPTED" "-e"; then
        PASS_APPLIED="hash"
    else
        PASS_ERROR="chpasswd -e rc=$_rc e/ou shadow bloqueado apos aplicar"
    fi
elif [ -n "$PASS_PLAIN" ]; then
    if apply_pass "$PASS_PLAIN" ""; then
        PASS_APPLIED="chpasswd"
    else
        # Reserva: o chpasswd em texto puro passa pelo PAM do alvo;
        # se o PAM do alvo falhar, gera o hash dentro do alvo com o
        # openssl (stdin, sem debconf) e aplica com chpasswd -e, que
        # nao usa PAM. Hash so vive em variavel na RAM do instalador.
        _hash="$(printf '%s\n' "$PASS_PLAIN" \
            | "$CHROOT_BIN" "$TARGET" openssl passwd -6 -stdin 2>/dev/null)"
        case "$_hash" in
            '$6$'*)
                if apply_pass "$_hash" "-e"; then
                    PASS_APPLIED="chpasswd-openssl"
                else
                    PASS_ERROR="chpasswd e reserva openssl falharam (rc=$_rc) e/ou shadow bloqueado"
                fi
                ;;
            *)
                PASS_ERROR="chpasswd rc=$_rc, reserva openssl indisponivel e/ou shadow bloqueado"
                ;;
        esac
        _hash=""
    fi
elif shadow_ok; then
    # Sem fonte de senha nesta execucao, mas a conta ja tem senha
    # utilizavel (ex.: 2a execucao apos uma 1a que aplicou): ok.
    PASS_APPLIED="ja-aplicada"
else
    PASS_ERROR="sem senha (debconf/captura vazios) e shadow bloqueado"
fi
PASS_PLAIN=""
PASS_CRYPTED=""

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

# Fonte apt do Polvo OS: guardada na imagem pelo hook 0210
# (ativa no chroot quebraria o apt da etapa binaria do
# live-build enquanto o repo publico nao existe).
if [ -f "$TARGET/usr/share/polvo/polvo.sources" ]; then
    cp "$TARGET/usr/share/polvo/polvo.sources" \
        "$TARGET/etc/apt/sources.list.d/polvo.sources" || true
fi
if [ -f "$TARGET/usr/share/polvo/polvo-kernel" ]; then
    mkdir -p "$TARGET/etc/apt/preferences.d"
    cp "$TARGET/usr/share/polvo/polvo-kernel" \
        "$TARGET/etc/apt/preferences.d/polvo-kernel" || true
fi

# 5. Atalho "Instalar" não fica no sistema já instalado
rm -f "$TARGET/usr/share/applications/debian-installer-launcher.desktop"

mkdir -p "$TARGET/var/log"
{
    echo "polvo-finish-install: usuario=$USERNAME hostname=$HOSTNAME_NEW"
    if [ -n "$USER_ERROR" ]; then echo "usuario: ERRO - $USER_ERROR"; fi
    if [ -n "$PASS_APPLIED" ]; then echo "senha: aplicada via $PASS_APPLIED (shadow conferido)"; else echo "senha: ERRO NAO aplicada - $PASS_ERROR - login impossivel"; fi
    grep -E "^(${USERNAME}|${LIVE_USER}):" "$TARGET/etc/passwd" || true
} >> "$TARGET/var/log/polvo-finish-install.log" 2>/dev/null || true
if [ -n "$PASS_APPLIED" ]; then
    echo "polvo-finish-install: ok (usuario=$USERNAME hostname=$HOSTNAME_NEW)"
else
    echo "polvo-finish-install: ERRO senha nao aplicada ($PASS_ERROR); seguindo para nao abortar o finish-install" >&2
fi
# Sempre 0: ver o comentario no topo. Erro vira log, nao menu em loop;
# o resto do finish-install (initramfs, mensagem final) tem que rodar.
exit 0
