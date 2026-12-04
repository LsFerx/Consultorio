#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
[ -f backend.pid ] && kill "$(cat backend.pid)" 2>/dev/null && rm -f backend.pid && echo "Backend detenido." || echo "El backend no estaba corriendo."
