#!/usr/bin/env bash
# ============================================================
#  PESCADO - simulador de páginas de login para clase de
#  concienciación de ciberseguridad / auditoría.
#
#  Uso:  ./pescado.sh
#  Salir en cualquier momento:  Ctrl + C
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FONT_DIR="$SCRIPT_DIR/fonts"
FONT_FILE="$FONT_DIR/ANSI Shadow.flf"
FONT_FALLBACK="shadow"

PORT="8080"
SERVER_PID=""
CLOUDFLARED_PID=""
SITE_DIR=""
SITE_REDIRECT=""

c_reset=$'\e[0m'; c_bold=$'\e[1m'; c_dim=$'\e[2m'
c_cyan=$'\e[96m'; c_green=$'\e[92m'; c_yellow=$'\e[93m'; c_red=$'\e[91m'
c_blue=$'\e[94m'; c_magenta=$'\e[95m'

# ------------------------------------------------------------
banner() {
  clear
  local title="Pescado"
  local art=""
  if [[ -f "$FONT_FILE" ]]; then
    art="$(figlet -w 120 -f "$FONT_FILE" "$title" 2>/dev/null)"
  fi
  if [[ -z "$art" ]]; then
    art="$(figlet -w 120 -f "$FONT_FALLBACK" "$title" 2>/dev/null)"
  fi
  echo
  while IFS= read -r line; do
    printf '%s%s%s\n' "${c_cyan}${c_bold}" "$line" "${c_reset}"
  done <<< "$art"
  printf '%s%s  simulador de páginas de login · uso educativo%s\n\n' "${c_dim}" "═" "${c_reset}"
}

# ------------------------------------------------------------
pick_port() {
  PORT="$(python3 - "$PORT" <<'PY'
import socket, sys
p = int(sys.argv[1])
while p < 65535:
    with socket.socket() as s:
        try:
            s.bind(("0.0.0.0", p))
            print(p); sys.exit(0)
        except OSError:
            p += 1
print(8080)
PY
)"
}

# ------------------------------------------------------------
install_cloudflared() {
  local arch=""
  case "$(uname -m)" in
    aarch64|arm64) arch="arm64" ;;
    x86_64|amd64)  arch="amd64" ;;
    *)             arch="386" ;;
  esac
  local bin="$HOME/.local/bin/cloudflared"
  mkdir -p "$HOME/.local/bin"
  echo
  printf '%s[!]%s cloudflared no está instalado.\n' "$c_red" "$c_reset"
  printf '    Se instalará en: %s\n' "$HOME/.local/bin/cloudflared"
  read -p "    ¿Descargarlo ahora? [s/N]: " -r ok
  [[ "${ok,,}" != "s" ]] && { echo "Cancelado."; exit 1; }
  echo "Descargando cloudflared (linux-$arch)..."
  curl -fsSL --max-time 120 -o "$bin" \
    "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$arch" || {
      echo "Fallo en la descarga."; exit 1; }
  chmod +x "$bin"
  echo "Instalado en $bin"
}

# ------------------------------------------------------------
require_cloudflared() {
  if command -v cloudflared >/dev/null 2>&1; then
    CLOUDFLARED_BIN="$(command -v cloudflared)"
  elif [[ -x "$HOME/.local/bin/cloudflared" ]]; then
    CLOUDFLARED_BIN="$HOME/.local/bin/cloudflared"
  else
    install_cloudflared
    CLOUDFLARED_BIN="$HOME/.local/bin/cloudflared"
  fi
}

# ------------------------------------------------------------
cleanup() {
  trap - INT TERM
  [[ -n "$CLOUDFLARED_PID" ]] && kill "$CLOUDFLARED_PID" 2>/dev/null
  [[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null
  wait 2>/dev/null
  printf '\n\n%sPescado detenido. Hasta la próxima.%s\n' "$c_yellow" "$c_reset"
  exit 130
}
trap cleanup INT TERM

# ------------------------------------------------------------
lan_url() {
  local ip
  ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  [[ -z "$ip" ]] && ip="127.0.0.1"
  printf '%s' "$ip"
}

# ------------------------------------------------------------
start_server() {
  pick_port
  echo
  printf '%s[*]%s Lanzando servidor en el puerto %s...\n' "$c_green" "$c_reset" "$PORT"
  PESCADO_PORT="$PORT" PESCADO_SITE="$SITE_DIR" PESCADO_REDIRECT="$SITE_REDIRECT" \
    python3 "$SCRIPT_DIR/server.py" &
  SERVER_PID=$!
  sleep 1.5
}

# ------------------------------------------------------------
run_local() {
  start_server
  local ip
  ip="$(lan_url)"
  echo
  printf '%s────────────────────────────────────────────────────────%s\n' "$c_bold" "$c_reset"
  printf '%s  [1] LOCAL%s\n' "$c_green" "$c_reset"
  printf '      http://localhost:%s/\n' "$PORT"
  printf '%s  [2] MISMA RED (para el resto del aula)%s\n' "$c_cyan" "$c_reset"
  printf '      http://%s:%s/\n' "$ip" "$PORT"
  printf '%s────────────────────────────────────────────────────────%s\n' "$c_bold" "$c_reset"
}

# ------------------------------------------------------------
run_cloudflared() {
  require_cloudflared
  start_server
  echo
  printf '%s[*]%s Creando túnel Cloudflare...\n' "$c_green" "$c_reset"
  local logfile
  logfile="$(mktemp /tmp/pescado-cf.XXXXXX.log)"
  "$CLOUDFLARED_BIN" tunnel --url "http://localhost:$PORT" --no-autoupdate >"$logfile" 2>&1 &
  CLOUDFLARED_PID=$!
  printf '    Esperando URL pública %s...\n' "$c_dim"
  local url=""
  for _ in $(seq 1 45); do
    url="$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$logfile" | head -1)"
    [[ -n "$url" ]] && break
    sleep 1
  done
  echo
  printf '%s────────────────────────────────────────────────────────%s\n' "$c_bold" "$c_reset"
  printf '%s  URL PÚBLICA (teléfonos de los alumnos)%s\n' "$c_green" "$c_reset"
  if [[ -n "$url" ]]; then
    printf '      %s%s%s\n' "$c_bold" "$url" "$c_reset"
  else
    printf '%s    Cloudflare aún conectando...%s\n' "$c_yellow" "$c_reset"
  fi
  printf '%s────────────────────────────────────────────────────────%s\n' "$c_bold" "$c_reset"
}

# ------------------------------------------------------------
menu_site() {
  while true; do
    printf '\n%s[0]%s Facebook\n' "$c_cyan" "$c_reset"
    printf '%s[1]%s OnlyFans\n' "$c_cyan" "$c_reset"
    printf '%s[2]%s Salir\n' "$c_red" "$c_reset"
    printf '\n%sElige la página a simular [0-2]:%s ' "$c_yellow" "$c_reset"
    read -r op
    case "$op" in
      0) SITE_DIR="$SCRIPT_DIR/sites/facebook";  SITE_REDIRECT="https://www.facebook.com/login";  return ;;
      1) SITE_DIR="$SCRIPT_DIR/sites/onlyfans";  SITE_REDIRECT="https://onlyfans.com/";            return ;;
      2) echo "Adiós."; exit 0 ;;
      *) echo "Opción inválida." ;;
    esac
  done
}

menu_mode() {
  while true; do
    printf '\n%s[0]%s Local / misma red\n' "$c_green" "$c_reset"
    printf '%s[1]%s Internet (Cloudflare / alumnos con móvil)\n' "$c_magenta" "$c_reset"
    printf '\n%s¿Cómo quieres servirlo? [0-1]:%s ' "$c_yellow" "$c_reset"
    read -r op
    case "$op" in
      0) run_local ;;
      1) run_cloudflared ;;
      *) echo "Opción inválida."; continue ;;
    esac
    break
  done
}

# ------------------------------------------------------------
main() {
  banner
  echo "   "
  sleep 2
  printf '%sComenzando...%s\n\n' "$c_bold" "$c_reset"

  command -v figlet >/dev/null 2>&1 || echo "(figlet no encontrado, el menú sigue arriba igualmente)"
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Necesitas python3. Instálalo y vuelve a ejecutar."
    exit 1
  fi
  if ! python3 -c "import aiohttp" >/dev/null 2>&1; then
    echo "Falta el módulo 'aiohttp':  pip install aiohttp"
    exit 1
  fi

  echo "   Simulador de páginas de login  ·  solo para entornos controlados."
  menu_site
  menu_mode

  printf '\n%s Esperando conexiones... Pulsa Ctrl + C para terminar.%s\n' "$c_dim" "$c_reset"
  while true; do sleep 3600; done
}

main "$@"