#!/bin/sh
# build-local.sh — build local do Polvo OS (rode como root, num host Debian).
# Requer: live-build. Gera live-image-amd64.hybrid.iso no diretório do projeto.
# Para o build oficial, use o GitHub Actions (.github/workflows/build-iso.yml).
set -eu
cd "$(dirname "$0")/.."

command -v lb >/dev/null 2>&1 || { echo "live-build não instalado: apt install live-build" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "rode como root (lb build precisa de root)" >&2; exit 1; }

lb clean --purge 2>/dev/null || lb clean || true
lb config

# O lb build roda com a saída redirecionada para build.log, NÃO num
# pipeline com `tee`: em /bin/sh (dash) não existe `pipefail` nem
# PIPESTATUS, e o código de saída de `lb build | tee build.log` é o
# do `tee` — uma falha do build seria declarada sucesso. Aqui o
# código de saída é o do `lb build`, e o log fica salvo do mesmo jeito.
echo "Compilando (log em build.log)..."
if lb build >build.log 2>&1; then
    :
else
    STATUS=$?
    echo "ERRO: lb build falhou (código $STATUS) — ver build.log" >&2
    tail -n 50 build.log >&2 || true
    exit "$STATUS"
fi

# Só declarar a ISO gerada depois de conferir que ela existe e é
# mesmo uma ISO 9660: um `lb build` pode sair com 0 sem produzir
# a ISO (ou produzir um arquivo inválido).
ISO="$(ls -1 ./*.hybrid.iso 2>/dev/null | head -n 1 || true)"
if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "ERRO: lb build terminou com sucesso, mas nenhuma ISO .hybrid.iso foi encontrada — ver build.log" >&2
    exit 1
fi
if command -v file >/dev/null 2>&1; then
    file "$ISO" | grep -qi "ISO 9660" || { echo "ERRO: $ISO não parece uma ISO 9660 — ver build.log" >&2; exit 1; }
fi
echo "ISO gerada: $ISO ($(du -h "$ISO" | cut -f1))"
