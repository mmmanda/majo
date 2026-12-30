#!/bin/bash
# Publica la web de MaJo (wiki + juegos jugables) en https://135.181.107.239/majo/
#   bash ~/juegos/publicar.sh            -> arma con lo que hay en las carpetas
#   bash ~/juegos/publicar.sh --traer    -> antes hace git pull (solo avance rápido) en cada carpeta
# Fuentes:
#   majo/    repo mmmanda/majo, rama claude/wiki-hetzner (la wiki y la portada)
#   todos/   worktree SOLO DE LECTURA de repo/ con la rama única de mmmanda/Juegos (claude/magical-pasteur-nz1dtb):
#            todos los juegos salen de ahí. Si no existe, se crea solo.
# Object Khaos: se publica y se lee, pero NUNCA se modifica su código desde acá.
# Su versión web sale de ok-dist con ok-web.js inyectado (sin multijugador ni pedidos a Firebase).
set -euo pipefail
cd /home/bondisar/juegos
exec 9>.publicar.candado; flock 9
if [ "${1:-}" = "--traer" ]; then
  (cd majo && git pull -q --ff-only) || echo "No se pudo traer majo (sigue con lo que hay)"
fi
# los juegos: con --traer se actualizan; sin --traer quedan como estaban
RAMA=claude/magical-pasteur-nz1dtb
if [ "${1:-}" = "--traer" ] || [ ! -d todos ]; then
  git -C repo fetch -q origin "+refs/heads/$RAMA:refs/remotes/origin/$RAMA" || echo "No se pudieron traer los juegos (sigue con lo que hay)"
  if [ -d todos ]; then git -C todos checkout -q --detach "origin/$RAMA"
  else git -C repo worktree add -q --detach "$PWD/todos" "origin/$RAMA"; fi
fi
N=publico.nuevo
rm -rf "$N"; mkdir -p "$N/jugar"
rsync -a --exclude .git --exclude README.md --exclude CLAUDE.md --exclude herramientas majo/ "$N/"
copiar() { rsync -a --delete "$1/" "$N/jugar/$2/"; }
copiar todos/chulins-adventure/web chulins-adventure
copiar todos/joshua-2d/web joshua-2d
copiar todos/pancho/web pancho
copiar todos/juego jary
copiar todos/majo-maker/web majo-maker
copiar todos/novela/web el-ultimo-timbre
# versión en los archivos de la novela: el navegador no usa copias viejas (JS, CSS y sprites)
sed -i "s/__V__/$(date +%s)/g" "$N/jugar/el-ultimo-timbre/index.html"
# Object Khaos: se compila solo si cambió su carpeta
bash majo/herramientas/armar-ok.sh || echo "No se pudo armar Object Khaos (se publica la versión anterior si existe)"
if [ -d ok-dist ]; then
  rsync -a --delete --exclude .commit ok-dist/ "$N/jugar/object-khaos/"
  cp majo/herramientas/ok-web.js "$N/jugar/object-khaos/web-solo.js"
  sed -i "s#<script type=\"module\"#<script src=\"./web-solo.js\"></script>\n    <script type=\"module\"#" "$N/jugar/object-khaos/index.html"
fi
# en el celular: pantalla completa y horizontal al primer toque (jugar/pantalla.js viene del repo majo; este script está en majo/herramientas)
for f in "$N"/jugar/*/index.html; do
  grep -q 'pantalla.js' "$f" || sed -i 's#</body>#<script src="../pantalla.js"></script>\n</body>#' "$f"
done
# Pancho en la web: sin multijugador (window.WEB_BUILD lo esconde; el servidor pancho-red queda para Android)
f="$N/jugar/pancho/index.html"
grep -q WEB_BUILD "$f" || sed -i "0,/<script src=/s##<script>window.WEB_BUILD = true;</script>\n<script src=#" "$f"
chmod -R go+rX "$N"
rm -rf publico.viejo
[ -d publico ] && mv publico publico.viejo
mv "$N" publico
rm -rf publico.viejo
echo "Publicado: https://135.181.107.239/majo/"
