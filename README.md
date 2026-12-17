# Infra Diagnóstico Toolkit

Conjunto de **scripts de diagnóstico (PowerShell e Bash)** e **guias práticos de infraestrutura** voltados para rotinas reais de **Suporte Técnico (N1/N2)**, **Redes** e administração de ambientes híbridos **Windows e Linux (Samba + Active Directory)**.

O objetivo deste repositório é padronizar a coleta inicial de evidências técnicas em chamados, acelerar o troubleshooting em camadas e centralizar referências práticas de laboratório para ambientes corporativos.

---

## Estrutura do Repositório

```text
infra-diagnostico-toolkit/
├── scripts/
│   ├── windows/
│   │   └── diagnostico-estacao.ps1     # Diagnóstico completo de estação Windows (rede, AD, disco, RAM)
│   └── linux/
│       └── diagnostico-rede-samba.sh   # Diagnóstico de rede, sistema e serviço Samba (SMB/CIFS)
├── docs/
│   ├── checklist-troubleshooting-redes.md  # Fluxo de diagnóstico em camadas (Windows e Linux)
│   └── lab-samba-active-directory.md       # Guia prático de integração Samba (Linux) + Active Directory
├── .gitignore
└── LICENSE
```

---

## Scripts Disponíveis

### 1. Diagnóstico de Estação Windows (`scripts/windows/diagnostico-estacao.ps1`)

Coleta em segundos os dados essenciais de uma estação corporativa Windows para agilizar o atendimento N1 ou embasar um escalonamento documentado para N2/Infraestrutura:

- **Sistema e Hardware:** hostname, usuário logado, domínio/workgroup, versão do Windows, uptime, uso de memória RAM e espaço livre em disco.
- **Rede e Conectividade (em camadas):** interfaces ativas, IPv4, máscara, gateway padrão, servidores DNS, teste de ping ao gateway, teste de conectividade externa (`1.1.1.1`) e teste de resolução DNS (`google.com`).
- **Active Directory (quando aplicável):** status de ingresso em domínio e servidor de logon (`LOGONSERVER`).
- **Relatório pronto para ticket:** opção `-ExportarRelatorio` para salvar a saída em `.txt` com timestamp.

**Como executar (PowerShell):**

```powershell
# Execução direta na tela
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1

# Execução salvando relatório em arquivo .txt
powershell -ExecutionPolicy Bypass -File .\scripts\windows\diagnostico-estacao.ps1 -ExportarRelatorio
```

---

### 2. Diagnóstico de Rede e Samba em Linux (`scripts/linux/diagnostico-rede-samba.sh`)

Voltado para servidores Linux em ambientes híbridos com estações Windows, verificando saúde do host, conectividade e configuração do compartilhamento de arquivos **Samba (SMB/CIFS)**:

- **Sistema e Recursos:** distribuição, kernel, uptime, uso de memória (`free -h`) e discos (`df -h`).
- **Rede e Conectividade:** interfaces IP (`ip -br a`), rota padrão (`ip route`), servidores DNS (`/etc/resolv.conf`) e testes de conectividade ao gateway e internet.
- **Serviço Samba (quando instalado):** status dos serviços (`smbd`/`nmbd`), portas SMB ativas (`445`/`139`) e validação automática de sintaxe do `smb.conf` com `testparm -s`.
- **Relatório opcional:** flag `--exportar` para salvar o diagnóstico em `.txt`.

**Como executar (Bash):**

```bash
chmod +x scripts/linux/diagnostico-rede-samba.sh

# Execução direta no terminal
./scripts/linux/diagnostico-rede-samba.sh

# Execução salvando relatório em arquivo .txt
./scripts/linux/diagnostico-rede-samba.sh --exportar
```

---

## Guias Técnicos de Referência

- **[Checklist de Troubleshooting de Redes em Camadas](docs/checklist-troubleshooting-redes.md):** passo a passo estruturado (Física → IP/DHCP → Gateway → DNS → Aplicação), comparativo de comandos Windows vs. Linux e critérios de escalonamento N1 → N2.
- **[Laboratório: Samba (Linux) + Active Directory](docs/lab-samba-active-directory.md):** conceitos práticos, exemplo genérico de `smb.conf`, alinhamento de permissões POSIX + Samba (princípio do menor privilégio), validação com `testparm` e roteiro de testes em estações Windows.

---

## Requisitos

- **Windows:** PowerShell 5.1 ou PowerShell 7+ (não exige privilégios administrativos para coleta básica).
- **Linux:** Bash 4+, utilitários padrão (`ip`, `ping`, `df`, `free`, `ss`) e `samba-common-bin` (opcional, para validação com `testparm`).

---

## Autor

**Enrico Táfnes Maia Cirino** — Sistemas de Informação | Suporte Técnico e Infraestrutura de TI  
[LinkedIn](https://www.linkedin.com/in/enrico-tafnes)
