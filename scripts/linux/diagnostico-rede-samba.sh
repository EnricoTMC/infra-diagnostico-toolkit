#!/usr/bin/env bash
#
# diagnostico-rede-samba.sh
# Coleta rápida de diagnóstico de rede, sistema e serviço Samba (SMB/CIFS) em servidores Linux.
#
# Uso:
#   ./diagnostico-rede-samba.sh
#   ./diagnostico-rede-samba.sh --exportar
#

set -u

EXPORTAR=false
HOST_EXTERNO="1.1.1.1"
DOMINIO_DNS="google.com"

for arg in "$@"; do
  case "$arg" in
    --exportar|-e)
      EXPORTAR=true
      ;;
    --help|-h)
      echo "Uso: $0 [--exportar]"
      echo "  --exportar, -e   Salva o resultado em um arquivo .txt no diretório atual."
      exit 0
      ;;
    *)
      echo "Opção desconhecida: $arg (use --help para ajuda)" >&2
      exit 1
      ;;
  esac
done

executar_diagnostico() {
  local data_hora
  data_hora="$(date '+%Y-%m-%d %H:%M:%S')"

  echo "===================================================================="
  echo "  DIAGNÓSTICO LINUX: SISTEMA, REDE E SAMBA - $data_hora"
  echo "===================================================================="

  echo ""
  echo "--- 1. SISTEMA E RECURSOS ---"
  echo "Hostname : $(hostname)"
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    echo "Sistema  : ${PRETTY_NAME:-Desconhecido}"
  fi
  echo "Kernel   : $(uname -r)"
  echo "Uptime   : $(uptime -p 2>/dev/null || uptime)"

  echo ""
  echo "Memória:"
  free -h

  echo ""
  echo "Armazenamento (sistemas de arquivos principais):"
  df -h -x tmpfs -x devtmpfs -x squashfs 2>/dev/null || df -h

  echo ""
  echo "--- 2. REDE (INTERFACES, ROTA PADRÃO E DNS) ---"
  if command -v ip >/dev/null 2>&1; then
    echo "Interfaces:"
    ip -br addr
    echo ""
    echo "Rotas:"
    ip route
  else
    echo "Comando 'ip' não encontrado."
  fi

  echo ""
  echo "Servidores DNS (/etc/resolv.conf):"
  if [ -r /etc/resolv.conf ]; then
    grep -E '^\s*nameserver' /etc/resolv.conf || echo "Nenhum nameserver configurado."
  else
    echo "Arquivo /etc/resolv.conf não acessível."
  fi

  echo ""
  echo "--- 3. TESTES DE CONECTIVIDADE EM CAMADAS ---"
  local gateway=""
  if command -v ip >/dev/null 2>&1; then
    gateway="$(ip route show default 2>/dev/null | awk '/default/ {print $3; exit}')"
  fi

  if [ -n "$gateway" ]; then
    if ping -c 2 -W 2 "$gateway" >/dev/null 2>&1; then
      echo "Gateway ($gateway)        : OK"
    else
      echo "Gateway ($gateway)        : FALHA"
    fi
  else
    echo "Gateway                   : NÃO IDENTIFICADO"
  fi

  if ping -c 2 -W 2 "$HOST_EXTERNO" >/dev/null 2>&1; then
    echo "Internet IP ($HOST_EXTERNO)     : OK"
  else
    echo "Internet IP ($HOST_EXTERNO)     : FALHA (ou bloqueio de ICMP)"
  fi

  if getent hosts "$DOMINIO_DNS" >/dev/null 2>&1; then
    local ip_dns
    ip_dns="$(getent hosts "$DOMINIO_DNS" | awk '{print $1; exit}')"
    echo "Resolução DNS ($DOMINIO_DNS): OK -> $ip_dns"
  else
    echo "Resolução DNS ($DOMINIO_DNS): FALHA"
  fi

  echo ""
  echo "--- 4. SAMBA (SMB/CIFS) E COMPARTILHAMENTOS ---"
  if command -v smbd >/dev/null 2>&1 || [ -f /etc/samba/smb.conf ]; then
    if command -v systemctl >/dev/null 2>&1; then
      for svc in smbd nmbd winbind; do
        if systemctl list-unit-files "${svc}.service" >/dev/null 2>&1; then
          local estado
          estado="$(systemctl is-active "$svc" 2>/dev/null || echo 'inativo')"
          echo "Serviço ${svc} : $estado"
        fi
      done
    fi

    if command -v ss >/dev/null 2>&1; then
      echo ""
      echo "Portas SMB (139 / 445):"
      ss -tlnp 2>/dev/null | grep -E ':(139|445)\b' || echo "Nenhuma porta SMB em escuta."
    fi

    if command -v testparm >/dev/null 2>&1; then
      echo ""
      echo "Validação de sintaxe (testparm -s):"
      if testparm -s >/dev/null 2>&1; then
        echo "Sintaxe do /etc/samba/smb.conf: OK"
        echo "Compartilhamentos declarados:"
        testparm -s 2>/dev/null | grep -E '^\[.+\]$' || true
      else
        echo "ALERTA: Erro detectado na validação do smb.conf (rode 'testparm' para detalhes)."
      fi
    else
      echo "Utilitário 'testparm' não instalado (pacote samba-common-bin)."
    fi
  else
    echo "Samba não detectado neste host."
  fi

  echo ""
  echo "Diagnóstico concluído."
}

if [ "$EXPORTAR" = true ]; then
  ARQUIVO="diagnostico-$(hostname)-$(date '+%Y%m%d-%H%M%S').txt"
  executar_diagnostico | tee "$ARQUIVO"
  echo ""
  echo "Relatório salvo em: $ARQUIVO"
else
  executar_diagnostico
fi
