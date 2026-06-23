#!/usr/bin/env bash
# =============================================================================
# manage.sh — Gestión del entorno SonarQube + PostgreSQL
# Uso: ./scripts/manage.sh <comando>
# =============================================================================

set -euo pipefail

# ─── Colores ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; RESET='\033[0m'

# ─── Helpers ──────────────────────────────────────────────────────────────────
info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; exit 1; }

# ─── Raíz del proyecto ────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

require_env_file() {
  [[ -f "$ROOT_DIR/.env" ]] || error ".env no encontrado. Copia .env.example → .env y ajusta los valores."
}

require_docker() {
  command -v docker &>/dev/null   || error "Docker no está instalado."
  docker compose version &>/dev/null || error "Docker Compose (plugin) no está disponible."
}

# ─── Comandos ─────────────────────────────────────────────────────────────────
cmd_start() {
  require_env_file
  require_docker
  info "Aplicando parámetros del kernel necesarios para Elasticsearch…"
  if [[ "$(uname -s)" == "Linux" ]]; then
    sudo sysctl -w vm.max_map_count=524288 &>/dev/null || warn "No se pudo ajustar vm.max_map_count (puede que no sea necesario)."
    sudo sysctl -w fs.file-max=131072      &>/dev/null || true
  fi
  info "Levantando SonarQube + PostgreSQL…"
  docker compose --env-file "$ROOT_DIR/.env" -f "$ROOT_DIR/docker-compose.yml" up -d
  success "Contenedores iniciados. Ejecuta './scripts/manage.sh wait' para esperar a que esté listo."
}

cmd_stop() {
  require_docker
  info "Deteniendo contenedores (los datos se conservan)…"
  docker compose -f "$ROOT_DIR/docker-compose.yml" stop
  success "Entorno detenido."
}

cmd_down() {
  require_docker
  warn "Esto elimina los contenedores (los volúmenes se conservan)."
  docker compose -f "$ROOT_DIR/docker-compose.yml" down
  success "Contenedores eliminados."
}

cmd_reset() {
  require_docker
  warn "⚠️  Esto borrará TODOS los datos (volúmenes incluidos). ¿Continuar? [s/N]"
  read -r answer
  [[ "$answer" =~ ^[sS]$ ]] || { info "Cancelado."; exit 0; }
  docker compose -f "$ROOT_DIR/docker-compose.yml" down -v
  success "Entorno reseteado por completo."
}

cmd_logs() {
  require_docker
  docker compose -f "$ROOT_DIR/docker-compose.yml" logs -f sonarqube
}

cmd_status() {
  require_docker
  docker compose -f "$ROOT_DIR/docker-compose.yml" ps
}

cmd_wait() {
  local url="http://localhost:${SONAR_PORT:-9000}/api/system/status"
  info "Esperando que SonarQube esté operativo en $url…"
  local retries=0
  until curl -sf "$url" 2>/dev/null | grep -q '"status":"UP"'; do
    ((retries++))
    if (( retries > 40 )); then
      error "Timeout. Revisa los logs: ./scripts/manage.sh logs"
    fi
    printf "."
    sleep 5
  done
  echo ""
  success "SonarQube listo → http://localhost:${SONAR_PORT:-9000}"
}

cmd_help() {
  echo ""
  echo -e "${CYAN}SonarQube IaC — manage.sh${RESET}"
  echo ""
  echo "Uso: ./scripts/manage.sh <comando>"
  echo ""
  printf "  %-10s %s\n" "start"  "Inicia SonarQube + PostgreSQL"
  printf "  %-10s %s\n" "stop"   "Detiene los contenedores (conserva datos)"
  printf "  %-10s %s\n" "down"   "Elimina contenedores (conserva volúmenes)"
  printf "  %-10s %s\n" "reset"  "Elimina TODO, incluidos los datos ⚠️"
  printf "  %-10s %s\n" "logs"   "Muestra los logs en tiempo real"
  printf "  %-10s %s\n" "status" "Estado de los contenedores"
  printf "  %-10s %s\n" "wait"   "Espera hasta que el servidor esté listo"
  printf "  %-10s %s\n" "help"   "Muestra esta ayuda"
  echo ""
}

# ─── Dispatcher ───────────────────────────────────────────────────────────────
case "${1:-help}" in
  start)  cmd_start  ;;
  stop)   cmd_stop   ;;
  down)   cmd_down   ;;
  reset)  cmd_reset  ;;
  logs)   cmd_logs   ;;
  status) cmd_status ;;
  wait)   cmd_wait   ;;
  help|*) cmd_help   ;;
esac