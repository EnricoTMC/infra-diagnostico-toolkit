# Infra Diagnóstico Toolkit

[![CI - Validação de Scripts](https://github.com/EnricoTMC/infra-diagnostico-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/EnricoTMC/infra-diagnostico-toolkit/actions/workflows/ci.yml)

Conjunto de **scripts de diagnóstico, backup e auditoria (PowerShell e Bash)**, **guias práticos de infraestrutura** e **laboratório Docker** voltados para rotinas reais de **Suporte Técnico (N1/N2)**, **Redes**, **Backup** e ambientes híbridos **Windows e Linux (Samba + Active Directory)**.

O objetivo deste repositório é padronizar a coleta inicial de evidências técnicas em chamados, automatizar verificações repetitivas de infraestrutura e manter laboratórios reproduzíveis para estudo e validação prática.

---

## Estrutura do Repositório

```text
infra-diagnostico-toolkit/
├── .github/workflows/
│   └── ci.yml                              # CI automático: bash -n, ShellCheck e testes funcionais
├── scripts/
│   ├── windows/
│   │   ├── diagnostico-estacao.ps1         # Diagnóstico completo de estação Windows (rede, AD, RAM, disco)
│   │   └── auditoria-ad.ps1                # Auditoria de contas no Active Directory (bloqueadas/inativas/expiradas)
│   └── linux/
│       ├── diagnostico-rede-samba.sh       # Diagnóstico de sistema, rede e serviço Samba (SMB/CIFS)
│       └── backup-rotativo.sh              # Backup automatizado (.tar.gz) com log e retenção por dias
├── labs/
│   └── samba-docker/
│       ├── docker-compose.yml              # Container Samba pronto para testes de compartilhamento/permissões
│       └── README.md                       # Passo a passo para subir e testar o lab no Windows/Linux
├── docs/
│   ├── checklist-troubleshooting-redes.md  # Fluxo de diagnóstico em camadas (Windows e Linux)
│   └── lab-samba-active-directory.md       # Guia técnico de integração Samba (Linux) + Active Directory
├── .gitignore
└── LICENSE
```

---

## Scripts Disponíveis

### Windows (PowerShell)

#### 1. `scripts/windows/diagnostico-estacao.ps1`
Coleta dados essenciais de estação corporativa para agilizar o atendimento N1 ou embasar escalonamento documentado (N2/N3): hostname, usuário, ingresso em domínio AD (`LOGONSERVER`), uptime, RAM, discos, IPv4/gateway/DNS e testes de conectividade em camadas.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1 -ExportarRelatorio
```

#### 2. `scripts/windows/auditoria-ad.ps1`
Auditoria de governança e segurança de contas no **Active Directory** (requer módulo RSAT `ActiveDirectory`): lista contas bloqueadas, contas ativas com senha expirada, usuários inativos há mais de `N` dias e contas com `PasswordNeverExpires`.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\auditoria-ad.ps1 -DiasInatividade 90 -ExportarRelatorio
```

---

### Linux (Bash)

#### 3. `scripts/linux/diagnostico-rede-samba.sh`
Verifica recursos do host (memória, disco, kernel, uptime), interfaces/rotas/DNS, conectividade em camadas, status dos serviços Samba (`smbd`/`nmbd`/`winbind`), portas SMB (`139`/`445`) e valida a sintaxe do `/etc/samba/smb.conf` com `testparm -s`.

```bash
chmod +x scripts/linux/diagnostico-rede-samba.sh
./scripts/linux/diagnostico-rede-samba.sh --exportar
```

**Exemplo real de saída:**

```text
====================================================================
  DIAGNÓSTICO LINUX: SISTEMA, REDE E SAMBA - 2026-12-17 16:33:12
====================================================================

--- 1. SISTEMA E RECURSOS ---
Hostname : srv-arquivos-01
Sistema  : Ubuntu 24.04.5 LTS
Kernel   : 6.18.65
Uptime   : up 1 hour, 51 minutes

--- 2. REDE (INTERFACES, ROTA PADRÃO E DNS) ---
Interfaces:
lo               UNKNOWN        127.0.0.1/8
enp0s3           UP             192.168.0.2/30

--- 3. TESTES DE CONECTIVIDADE EM CAMADAS ---
Gateway (192.168.0.1)     : OK
Internet IP (1.1.1.1)     : OK
Resolução DNS (google.com): OK -> 142.250.79.46

--- 4. SAMBA (SMB/CIFS) E COMPARTILHAMENTOS ---
Serviço smbd : active
Sintaxe do /etc/samba/smb.conf: OK
```

#### 4. `scripts/linux/backup-rotativo.sh`
Compacta diretórios em `.tar.gz` com timestamp, registra log de execução e aplica política automática de retenção (removendo arquivos mais antigos que `--dias`). Suporta simulação segura com `--dry-run`.

```bash
chmod +x scripts/linux/backup-rotativo.sh

# Simulação sem gravar arquivos
./scripts/linux/backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7 --dry-run

# Execução real
./scripts/linux/backup-rotativo.sh --origem /srv/dados --destino /var/backups/dados --dias 7
```

---

## Laboratório Docker e Guias Técnicos

- **[Lab Docker – Servidor Samba (`labs/samba-docker/`)](labs/samba-docker/README.md):** sobe um servidor Samba de testes em segundos com `docker compose up -d` para praticar permissões (leitura vs. escrita) e acesso SMB a partir do Windows.
- **[Checklist de Troubleshooting de Redes em Camadas](docs/checklist-troubleshooting-redes.md):** fluxo passo a passo (Física → IP/DHCP → Gateway → DNS → Aplicação), comparativo de comandos Windows vs. Linux e critérios de escalonamento.
- **[Guia Técnico: Samba (Linux) + Active Directory](docs/lab-samba-active-directory.md):** permissões em duas camadas (Samba + POSIX/ACL), exemplo genérico de `smb.conf`, `testparm` e roteiro de testes.

---

## Qualidade e Automação (CI)

Todos os scripts Bash são validados automaticamente via **GitHub Actions** (`.github/workflows/ci.yml`) em cada push/PR com:
- Verificação de sintaxe (`bash -n`);
- Análise estática com **ShellCheck**;
- Testes funcionais reais em runner Ubuntu.

---

## Autor

**Enrico Táfnes Maia Cirino** — Sistemas de Informação | Suporte Técnico e Infraestrutura de TI  
[LinkedIn](https://www.linkedin.com/in/enrico-tafnes) · [GitHub](https://github.com/EnricoTMC)
