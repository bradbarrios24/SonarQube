#!/usr/bin/env bash
# =============================================================================
# analyze.sh — Ejecuta SonarScanner CLI sobre un proyecto local
# Uso: ./scripts/analyze.sh --token <TOKEN> [--project-dir <ruta>]
# =============================================================================

set -euo pipefail

# ─── Colores ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; RESET='\033[0m'
info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; exit 1; }

# ─── Valores por defecto ──────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_DIR="$(pwd)"
SONAR_TOKEN=""
SONAR_PORT="${SONAR_PORT:-9000}"

# ─── Parseo de argumentos ─────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --token)       SONAR_TOKEN="$2";    shift 2 ;;
    --project-dir) PROJECT_DIR="$2";   shift 2 ;;
    --port)        SONAR_PORT="$2";    shift 2 ;;
    *) error "Argumento desconocido: $1. Uso: analyze.sh --token <TOKEN> [--project-dir <ruta>]" ;;
  esac
done

[[ -n "$SONAR_TOKEN" ]]  || error "El token es obligatorio: --token <VALOR>"
[[ -d "$PROJECT_DIR" ]]  || error "Directorio de proyecto no encontrado: $PROJECT_DIR"
[[ -f "$PROJECT_DIR/sonar-project.properties" ]] \
  || error "sonar-project.properties no encontrado en $PROJECT_DIR"

# ─── Detectar sistema operativo para red ──────────────────────────────────────
if [[ "$(uname -s)" == "Linux" ]]; then
  NETWORK_FLAG="--network host"
  SONAR_HOST_URL="http://localhost:${SONAR_PORT}"
else
  # Docker Desktop: usar host.docker.internal
  NETWORK_FLAG=""
  SONAR_HOST_URL="http://host.docker.internal:${SONAR_PORT}"
fi

info "Proyecto  : $PROJECT_DIR"
info "Servidor  : $SONAR_HOST_URL"
info "Ejecutando SonarScanner CLI…"

docker run --rm \
  -e SONAR_HOST_URL="$SONAR_HOST_URL" \
  -e SONAR_TOKEN="$SONAR_TOKEN" \
  -v "$PROJECT_DIR:/usr/src" \
  $NETWORK_FLAG \
  sonarsource/sonar-scanner-cli

success "Análisis completado → ${SONAR_HOST_URL}/projects"