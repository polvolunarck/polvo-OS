#!/bin/sh
# Encerra a sessão gráfica atual e volta ao greeter do LightDM,
# onde dá para escolher outra sessão (Polvo Desktop, GNOME, Niri...).
set -eu
if [ -n "${XDG_SESSION_ID:-}" ]; then
    exec loginctl terminate-session "$XDG_SESSION_ID"
fi
if [ -n "${NIRI_SOCKET:-}" ] && command -v niri >/dev/null 2>&1; then
    exec niri msg action quit --skip-confirmation
fi
exec loginctl terminate-session self
