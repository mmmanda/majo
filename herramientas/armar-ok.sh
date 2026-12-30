#!/bin/bash
# Arma la versión web de Object Khaos SIN tocar su código (lo llama publicar.sh).
# - Lee ~/juegos/todos/object-show-online (worktree de solo lectura que prepara publicar.sh).
# - Compila client/dist con npm ci + vite build en una copia aparte (~/juegos/ok-build), así node_modules no ensucia el worktree.
# - Solo vuelve a compilar si cambió la carpeta del juego. El resultado queda en ~/juegos/ok-dist.
set -euo pipefail
J=/home/bondisar/juegos
C=$(git -C $J/todos rev-parse HEAD:object-show-online)
if [ -f $J/ok-dist/.commit ] && [ "$(cat $J/ok-dist/.commit)" = "$C" ]; then echo "Object Khaos ya armado ($C)"; exit 0; fi
echo "Armando Object Khaos $C ..."
mkdir -p $J/ok-build
rsync -a --delete --exclude node_modules --exclude client/dist --exclude client/android --exclude desktop $J/todos/object-show-online/ $J/ok-build/
cd $J/ok-build
# (sin .env: ningún VITE_* del servidor; el juego queda con su configuración por defecto)
npm ci --ignore-scripts --no-audit --no-fund --loglevel=error
(cd client && npx vite build --logLevel warn)
rm -rf $J/ok-dist.nuevo && cp -r client/dist $J/ok-dist.nuevo && echo "$C" > $J/ok-dist.nuevo/.commit
rm -rf $J/ok-dist && mv $J/ok-dist.nuevo $J/ok-dist
echo "Object Khaos armado en $J/ok-dist"
