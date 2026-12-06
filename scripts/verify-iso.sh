#!/bin/sh
# verify-iso.sh — verificação básica da ISO gerada (sem boot).
# Uso: ./scripts/verify-iso.sh [--iso caminho-da-iso] [--qemu]
#      ./scripts/verify-iso.sh [caminho-da-iso] [--qemu]
# Verifica: arquivo existe, é uma ISO híbrida e SHA256SUMS confere
# (se existir).
# Boot em QEMU NÃO é feito aqui por padrão — ver a opção --qemu.
set -eu

ISO="live-image-amd64.hybrid.iso"
QEMU=0

while [ "$#" -gt 0 ]; do
    case "$1" in
        --qemu) QEMU=1; shift ;;
        --iso) ISO="$2"; shift 2 ;;
        -h|--help)
            sed -n '1,8p' "$0"; exit 0 ;;
        --*) echo "argumento desconhecido: $1" >&2; exit 2 ;;
        *) ISO="$1"; shift ;;
    esac
done

FAIL=0

[ -f "$ISO" ] || { echo "FAIL ISO não encontrada: $ISO" >&2; exit 1; }
echo "ISO: $ISO ($(du -h "$ISO" | cut -f1))"

if command -v file >/dev/null 2>&1; then
    file "$ISO"
    file "$ISO" | grep -qi "ISO 9660" || { echo "FAIL: não parece uma ISO 9660" >&2; FAIL=1; }
else
    echo "INFO: 'file' não disponível, pulando checagem de tipo"
fi

if [ -f SHA256SUMS ]; then
    sha256sum -c SHA256SUMS || FAIL=1
else
    echo "INFO: SHA256SUMS ausente — gerando conferência avulsa:"
    sha256sum "$ISO"
fi

if [ "$QEMU" -eq 1 ]; then
    echo "QEMU: boot de fumaça (não validado neste ambiente — exige qemu-system-x86_64 e OVMF)"
    command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "FAIL: qemu-system-x86_64 não instalado" >&2; exit 1; }
    # Boot só até o login, sem interação: ajuste -m/-smp conforme a máquina.
    timeout 180 qemu-system-x86_64 -m 2048 -cdrom "$ISO" -boot d -display none -serial stdio || true
    echo "INFO: verifique na saída acima se o boot chegou ao login/lightdm"
fi

[ "$FAIL" -eq 0 ] && echo "RESULTADO: PASS" || { echo "RESULTADO: FAIL"; exit 1; }
