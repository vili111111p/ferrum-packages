#!/usr/bin/env bash
# A frissítések kulcsainak elkészítése és átadása a GitHubnak. Egyszer kell lefuttatni.
# A titkos kulcsok csak ezen a gépen és a GitHub titokszéfjében lesznek meg.
set -euo pipefail
d="$HOME/ferrum-kulcsok"
[ "$(id -u)" != 0 ] || { echo "Ne rootként futtasd."; exit 1; }
umask 077
mkdir -p "$d"
if [ ! -s "$d/alairo-titkos.asc" ]; then
  GNUPGHOME="$(mktemp -d)"; export GNUPGHOME
  trap 'gpgconf --kill all; rm -rf "$GNUPGHOME"' EXIT
  gpg --batch --quiet --passphrase '' --pinentry-mode loopback --quick-generate-key "Ferrum OS csomagok" ed25519 sign never
  gpg --batch --armor --export-secret-keys >"$d/.uj"
  gpg --batch --list-keys --with-colons | awk -F: '$1=="fpr"{print $10; exit}' >"$d/ujjlenyomat.txt"
  mv "$d/.uj" "$d/alairo-titkos.asc"
fi
[ -s "$d/feltolto" ] || ssh-keygen -q -t ed25519 -N '' -C "Ferrum csomagfeltoltes" -f "$d/feltolto"

command -v wl-copy >/dev/null || { echo "A vágólaphoz kell egy apró program (wl-clipboard):"; sudo pacman -S --needed --noconfirm wl-clipboard; }

lepes() { # szöveg, fájl, cím
  echo; echo "$1"
  wl-copy --type text/plain <"$2"
  xdg-open "$3" >/dev/null 2>&1 || true
  echo "   Oldal: $3"
  read -rp "   Ha a GitHubon elmentetted, nyomj Entert… " _ </dev/tty
}
echo "Három mentés lesz a GitHubon. Az értéket mindig kimásolom, neked csak be kell illeszteni (Ctrl+V)."
lepes "1/3  Title: frissites    Key: Ctrl+V    Pipáld be: Allow write access    majd Add key" \
  "$d/feltolto.pub" "https://github.com/vili111111p/ferrum-packages/settings/keys/new"
lepes "2/3  Name: FERRUM_DEPLOY_KEY    Secret: Ctrl+V    majd Add secret" \
  "$d/feltolto" "https://github.com/vili111111p/distro/settings/secrets/actions/new"
lepes "3/3  Name: FERRUM_SIGN_KEY    Secret: Ctrl+V    majd Add secret" \
  "$d/alairo-titkos.asc" "https://github.com/vili111111p/distro/settings/secrets/actions/new"
wl-copy --clear
echo
echo "Kész. Az aláírókulcs ujjlenyomata (ez nem titkos): $(cat "$d/ujjlenyomat.txt")"
echo "Mentsd el a $d mappát egy pendrive-ra, és senkinek ne küldd el."
