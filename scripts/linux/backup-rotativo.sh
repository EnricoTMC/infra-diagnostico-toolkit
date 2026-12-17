#!/usr/bin/env bash
#
# backup-rotativo.sh
# Backup automatizado de diretórios em Linux com compactação (.tar.gz), log e política de retenção.
#
# Uso:
#   ./backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7
#   ./backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7 --dry-run
#

set -euo pipefail

ORIGEM=""
DESTINO=""
DIAS_RETENCAO=7
DRY_RUN=false

mostrar_ajuda() {
  cat <<EOF
Uso: $0 --origem <dir> --destino <dir> [--dias <N>] [--dry-run]

Opções:
  --origem,  -o   Diretório de origem a ser compactado (obrigatório)
  --destino, -d   Diretório de destino onde os arquivos .tar.gz serão salvos (obrigatório)
  --dias,    -r   Dias de retenção antes da limpeza automática (padrão: 7)
  --dry-run, -n   Simula o processo sem gravar ou remover arquivos
  --help,    -h   Exibe esta ajuda
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --origem|-o)
      ORIGEM="${2:-}"
      shift 2
      ;;
    --destino|-d)
      DESTINO="${2:-}"
      shift 2
      ;;
    --dias|-r)
      DIAS_RETENCAO="${2:-7}"
      shift 2
      ;;
    --dry-run|-n)
      DRY_RUN=true
      shift
      ;;
    --help|-h)
      mostrar_ajuda
      exit 0
      ;;
    *)
      echo "Erro: opção desconhecida '$1'" >&2
      mostrar_ajuda >&2
      exit 1
      ;;
  esac
done

if [ -z "$ORIGEM" ] || [ -z "$DESTINO" ]; then
  echo "Erro: --origem e --destino são obrigatórios." >&2
  mostrar_ajuda >&2
  exit 1
fi

if [ ! -d "$ORIGEM" ]; then
  echo "Erro: diretório de origem não encontrado: $ORIGEM" >&2
  exit 1
fi

if ! [[ "$DIAS_RETENCAO" =~ ^[0-9]+$ ]]; then
  echo "Erro: --dias deve ser um número inteiro positivo." >&2
  exit 1
fi

TIMESTAMP="$(date '+%Y%m%d-%H%M%S')"
NOME_BASE="$(basename "${ORIGEM%/}")"
ARQUIVO_BACKUP="${DESTINO%/}/backup-${NOME_BASE}-${TIMESTAMP}.tar.gz"
ARQUIVO_LOG="${DESTINO%/}/backup.log"

registrar_log() {
  local msg
  msg="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
  echo "$msg"
  if [ "$DRY_RUN" = false ]; then
    echo "$msg" >> "$ARQUIVO_LOG"
  fi
}

if [ "$DRY_RUN" = true ]; then
  echo "[DRY-RUN] Origem      : $ORIGEM"
  echo "[DRY-RUN] Destino     : $DESTINO"
  echo "[DRY-RUN] Arquivo     : $ARQUIVO_BACKUP"
  echo "[DRY-RUN] Retenção    : remover backups 'backup-${NOME_BASE}-*.tar.gz' com mais de ${DIAS_RETENCAO} dia(s)"
  exit 0
fi

mkdir -p "$DESTINO"

registrar_log "Iniciando backup de '$ORIGEM' para '$ARQUIVO_BACKUP'..."
tar -czf "$ARQUIVO_BACKUP" -C "$(dirname "${ORIGEM%/}")" "$NOME_BASE"

TAMANHO="$(du -h "$ARQUIVO_BACKUP" | awk '{print $1}')"
registrar_log "Backup concluído com sucesso ($TAMANHO): $ARQUIVO_BACKUP"

REMOVIDOS=0
while IFS= read -r antigo; do
  rm -f "$antigo"
  registrar_log "Retenção: removido backup expirado -> $antigo"
  REMOVIDOS=$((REMOVIDOS + 1))
done < <(find "$DESTINO" -maxdepth 1 -type f -name "backup-${NOME_BASE}-*.tar.gz" -mtime +"$DIAS_RETENCAO")

registrar_log "Política de retenção (${DIAS_RETENCAO}d) aplicada. Arquivos removidos: $REMOVIDOS."
