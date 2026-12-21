#!/bin/sh
# Polvo OS — Fase 38: monta o repositorio apt assinado.
# Uso: POLVO_GPG_KEY=<fpr-ou-uid> sh packages/make-apt-repo.sh <dir-debs> <dir-repo>
# Estrutura: dists/polvo (InRelease assinado) + pool/main.
# A chave privada NUNCA vai para o repo: ela vem do ambiente
# (secret do Actions no repo polvo-OS-apt, ou GNUPGHOME local).
set -eu
DEBS="${1:?dir dos .deb}"; REPO="${2:?dir do repo}"
: "${POLVO_GPG_KEY:?defina POLVO_GPG_KEY (fingerprint da chave)}"
mkdir -p "$REPO/dists/polvo/main/binary-amd64" "$REPO/pool/main"
for deb in "$DEBS"/*.deb; do
    pkg="$(dpkg-deb -f "$deb" Package)"
    first="$(printf '%s' "$pkg" | cut -c1)"
    mkdir -p "$REPO/pool/main/$first/$pkg"
    cp "$deb" "$REPO/pool/main/$first/$pkg/"
done
cd "$REPO"
apt-ftparchive packages pool > dists/polvo/main/binary-amd64/Packages
gzip -9kf dists/polvo/main/binary-amd64/Packages
xz -9kf dists/polvo/main/binary-amd64/Packages 2>/dev/null || true
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="Polvo OS" \
    -o APT::FTPArchive::Release::Label="Polvo OS" \
    -o APT::FTPArchive::Release::Suite="polvo" \
    -o APT::FTPArchive::Release::Codename="polvo" \
    -o APT::FTPArchive::Release::Architectures="amd64" \
    -o APT::FTPArchive::Release::Components="main" \
    release dists/polvo > dists/polvo/Release
# Valid-Until longo (90 dias): fases sao espacadas; o workflow
# de publicacao re-assina a cada publicacao.
VU="$(date -u -d '+90 days' '+%a, %d %b %Y %H:%M:%S UTC' 2>/dev/null || date -u -v+90d '+%a, %d %b %Y %H:%M:%S UTC')"
sed -i "s/^Components: main$/Components: main\nValid-Until: $VU/" dists/polvo/Release
gpg --batch --yes ${POLVO_GPG_PASSPHRASE_FILE:+--pinentry-mode loopback --passphrase-file "$POLVO_GPG_PASSPHRASE_FILE"} \
    --default-key "$POLVO_GPG_KEY" --clearsign \
    -o dists/polvo/InRelease dists/polvo/Release
echo "repo apt montado em $REPO (suite polvo, assinado)"
find . -type f | sort
