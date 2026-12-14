#!/bin/sh
# verify-aic8800.sh — verificação pós-build do AIC8800DC.
#
# Uso:
#   ./scripts/verify-aic8800.sh --root <chroot-ou-sistema> [--kver 6.12.117+deb13-amd64]
#   ./scripts/verify-aic8800.sh --root /            # no próprio sistema
#
# Sem --root, assume /. Sem --kver, descobre o único kernel *-amd64
# em <root>/lib/modules. Não carrega módulos nem precisa de hardware:
# verifica arquivos, vermagic, depmod, firmware, udev, modprobe e NM.
# Saída 0 = passou; 1 = falhou.
set -eu

ROOT="/"
KVER=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --root) ROOT="$2"; shift 2 ;;
        --kver) KVER="$2"; shift 2 ;;
        -h|--help)
            sed -n '1,12p' "$0"; exit 0 ;;
        *) echo "argumento desconhecido: $1" >&2; exit 2 ;;
    esac
done

FAIL=0
check() { # check <descricao> <comando...>
    desc="$1"; shift
    if "$@" >/dev/null 2>&1; then echo "PASS $desc"; else echo "FAIL $desc"; FAIL=1; fi
}
check_msg() { # check_msg <descricao> <mensagem-de-falha>
    desc="$1"; msg="$2"
    echo "FAIL $desc ($msg)"; FAIL=1
}

if [ -z "$KVER" ]; then
    set -- "$ROOT"/lib/modules/*-amd64
    if [ "$1" = "$ROOT/lib/modules/*-amd64" ]; then
        echo "FAIL nenhum kernel *-amd64 em $ROOT/lib/modules"; exit 1
    fi
    if [ "$#" -ne 1 ]; then
        echo "FAIL mais de um kernel em $ROOT/lib/modules ($*) — passe --kver"; exit 1
    fi
    KVER="$(basename "$1")"
fi
echo "verificando AIC8800DC em root=$ROOT kernel=$KVER"

KO_DIR="$ROOT/lib/modules/$KVER/kernel/drivers/net/wireless/aic8800"
FDRV="$KO_DIR/aic8800_fdrv.ko"
LOADFW="$KO_DIR/aic_load_fw.ko"

check "módulo aic8800_fdrv.ko existe" test -f "$FDRV"
check "módulo aic_load_fw.ko existe" test -f "$LOADFW"

if [ -f "$FDRV" ]; then
    VERMAGIC="$(modinfo -F vermagic "$FDRV" 2>/dev/null || true)"
    case "$VERMAGIC" in
        "$KVER "*|"$KVER") echo "PASS vermagic = $VERMAGIC" ;;
        *) check_msg "vermagic compatível com $KVER" "módulo diz '$VERMAGIC'" ;;
    esac
    check "modinfo lista firmware aic8800DC/" sh -c "modinfo -F firmware '$FDRV' | grep -q '^aic8800DC/'"
    check "modalias inclui a69c:88dc" sh -c "modinfo -F alias '$FDRV' | grep -qi 'vA69Cp88DC'"
    check "modalias inclui 3625:0110 (TX1U Nano)" sh -c "modinfo -F alias '$FDRV' | grep -qi 'v3625p0110'"
    # aic_zlp_quirk NÃO é esperado para o DC — só para 368b:8d81/a69c:8d81 (BT).
    if [ -f "$KO_DIR/aic_zlp_quirk.ko" ]; then
        echo "INFO aic_zlp_quirk.ko presente (desnecessário para o DC, mas inofensivo)"
    fi
fi

check "depmod lista aic8800_fdrv" grep -q "aic8800_fdrv" "$ROOT/lib/modules/$KVER/modules.dep"
check "depmod lista aic_load_fw" grep -q "aic_load_fw" "$ROOT/lib/modules/$KVER/modules.dep"

# Resolução de dependências (modprobe --dry-run): lê modules.dep do chroot
# e resolve aic8800_fdrv. Nota: o modprobe do host lê a sua própria
# /etc/modprobe.d (não a do chroot), então o softdep aic_load_fw é
# conferido acima pelo arquivo, não aqui. LIMITE: --dry-run não carrega
# o módulo nem resolve símbolos contra o kernel — ver docs/wifi-aic8800dc.md §11.
if command -v modprobe >/dev/null 2>&1; then
    check "modprobe --dry-run resolve aic8800_fdrv" modprobe --set-version "$KVER" -d "$ROOT" --dry-run --show-depends aic8800_fdrv
else
    check_msg "modprobe --dry-run resolve aic8800_fdrv" "modprobe não encontrado no host"
fi

# Firmware: conferir contra o manifesto (22 arquivos).
MANIFEST="$(dirname "$0")/../config/aic8800/aic8800dc-firmware.txt"
if [ -f "$MANIFEST" ]; then
    MISSING=0
    while IFS= read -r f; do
        case "$f" in ''|\#*) continue ;; esac
        [ -f "$ROOT/lib/firmware/aic8800DC/$f" ] || { echo "FAIL firmware ausente: aic8800DC/$f"; MISSING=1; }
    done < "$MANIFEST"
    [ "$MISSING" -eq 0 ] && echo "PASS firmware aic8800DC completo (manifesto, 22 arquivos)" || FAIL=1
else
    echo "FAIL manifesto de firmware não encontrado: $MANIFEST"; FAIL=1
fi

check "udev aic.rules presente" sh -c "test -f '$ROOT/usr/lib/udev/rules.d/aic.rules' || test -f '$ROOT/lib/udev/rules.d/aic.rules'"
check "modprobe aic8800.conf presente" test -f "$ROOT/etc/modprobe.d/aic8800.conf"
check "modprobe conf cita aic_load_fw" grep -q "aic_load_fw" "$ROOT/etc/modprobe.d/aic8800.conf"

# NetworkManager tem que existir no sistema final (é ele que gerencia o Wi-Fi).
check "NetworkManager instalado" sh -c "test -x '$ROOT/usr/bin/nmcli' || test -x '$ROOT/usr/sbin/NetworkManager'"

# Ferramentas de build NÃO devem ter ficado na imagem final.
if [ -x "$ROOT/usr/bin/gcc" ] || [ -x "$ROOT/usr/bin/dkms" ]; then
    echo "FAIL ferramentas de compilação presentes na imagem (gcc/dkms) — o hook deveria tê-las removido"
    FAIL=1
else
    echo "PASS sem gcc/dkms na imagem final"
fi

if [ "$FAIL" -eq 0 ]; then echo "RESULTADO: PASS"; else echo "RESULTADO: FAIL"; fi
exit "$FAIL"
