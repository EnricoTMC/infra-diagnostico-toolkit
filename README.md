# infra-diagnostico-toolkit

[![CI - Validação de Scripts](https://github.com/EnricoTMC/infra-diagnostico-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/EnricoTMC/infra-diagnostico-toolkit/actions/workflows/ci.yml)

Juntei aqui scripts em PowerShell e Bash, guias rápidos e um lab em Docker que montei com base na minha rotina de suporte técnico N1/N2 e estudos de redes, Windows, Active Directory e Linux (Samba).

A ideia é ter à mão comandos prontos para coletar informações de máquina/rede rápido em chamados, automatizar backup simples no Linux e testar permissões de compartilhamento sem precisar subir uma VM inteira.

## O que tem no repositório

```text
infra-diagnostico-toolkit/
├── .github/workflows/ci.yml               # Valida os scripts .sh com bash -n e ShellCheck
├── scripts/
│   ├── windows/
│   │   ├── diagnostico-estacao.ps1        # Coleta dados de SO, RAM, disco, IP, DNS, gateway e AD
│   │   └── auditoria-ad.ps1               # Lista contas bloqueadas, inativas e senhas expiradas no AD
│   └── linux/
│       ├── diagnostico-rede-samba.sh      # Checa recursos, rede, serviços Samba e sintaxe (testparm)
│       └── backup-rotativo.sh             # Backup em .tar.gz com log e limpeza de arquivos antigos
├── labs/
│   └── samba-docker/                      # Container Samba para testar acesso e permissões SMB
└── docs/
    ├── checklist-troubleshooting-redes.md # Passo a passo de diagnóstico em camadas (Windows e Linux)
    └── lab-samba-active-directory.md      # Anotações de lab sobre Samba + Active Directory
```

## Como usar os scripts

### Windows (PowerShell)

**Diagnóstico de estação (`scripts/windows/diagnostico-estacao.ps1`)**  
Puxa hostname, usuário, domínio/LOGONSERVER, uptime, uso de RAM e disco, interfaces de rede e testa conectividade até o gateway, IP externo (`1.1.1.1`) e DNS. Com `-ExportarRelatorio`, gera um `.txt` pronto para anexar no chamado.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1 -ExportarRelatorio
```

**Auditoria de contas no Active Directory (`scripts/windows/auditoria-ad.ps1`)**  
Precisa do módulo RSAT `ActiveDirectory`. Mostra contas bloqueadas, senhas expiradas, usuários sem logon há mais de `N` dias e contas com senha que nunca expira.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\auditoria-ad.ps1 -DiasInatividade 90 -ExportarRelatorio
```

### Linux (Bash)

**Diagnóstico de host e Samba (`scripts/linux/diagnostico-rede-samba.sh`)**  
Mostra memória, disco, IPs, rotas, DNS, testa gateway/internet e, se o Samba estiver instalado, verifica `smbd`/`nmbd`, portas `139`/`445` e roda `testparm -s`.

```bash
chmod +x scripts/linux/diagnostico-rede-samba.sh
./scripts/linux/diagnostico-rede-samba.sh --exportar
```

Exemplo do que sai no terminal:

```text
====================================================================
  DIAGNÓSTICO LINUX: SISTEMA, REDE E SAMBA - 2026-12-17 16:33:12
====================================================================

--- 1. SISTEMA E RECURSOS ---
Hostname : srv-arquivos-01
Sistema  : Ubuntu 24.04.5 LTS
Kernel   : 6.18.65
Uptime   : up 1 hour, 51 minutes

--- 3. TESTES DE CONECTIVIDADE EM CAMADAS ---
Gateway (192.168.0.1)     : OK
Internet IP (1.1.1.1)     : OK
Resolução DNS (google.com): OK -> 142.250.79.46

--- 4. SAMBA (SMB/CIFS) E COMPARTILHAMENTOS ---
Serviço smbd : active
Sintaxe do /etc/samba/smb.conf: OK
```

**Backup rotativo (`scripts/linux/backup-rotativo.sh`)**  
Compacta uma pasta em `.tar.gz`, grava log e apaga backups mais antigos que o prazo definido em `--dias`. Dá para simular antes com `--dry-run`.

```bash
chmod +x scripts/linux/backup-rotativo.sh
./scripts/linux/backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7 --dry-run
./scripts/linux/backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7
```

## Lab Docker e anotações

- [Lab Docker de Samba](labs/samba-docker/README.md): sobe um servidor Samba local com duas pastas (`Publico` e `TI`) para testar leitura/escrita pelo Windows.
- [Checklist de redes em camadas](docs/checklist-troubleshooting-redes.md): ordem que sigo para isolar problema de rede (cabo/link até DNS e porta do serviço).
- [Anotações de Samba + Active Directory](docs/lab-samba-active-directory.md): resumo prático sobre permissões POSIX + `smb.conf`, `testparm` e erros comuns.

Os scripts Bash passam por checagem automática de sintaxe, ShellCheck e teste de execução no GitHub Actions a cada push.
