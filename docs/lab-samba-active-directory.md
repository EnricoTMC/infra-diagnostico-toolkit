# Guia de Laboratório: Samba (Linux) + Active Directory (Windows)

Referência prática para compreensão, configuração básica e validação de compartilhamentos de arquivos entre servidores **Linux (Samba / SMB/CIFS)** e estações **Windows** integradas a um domínio **Active Directory**.

> **Nota:** Todos os nomes de domínio, grupos e caminhos abaixo são **fictícios de laboratório** para fins de estudo e documentação técnica.

---

## 1. Por que usar Samba com Active Directory?

Em ambientes corporativos híbridos, é comum manter estações de trabalho com **Windows** autenticadas no **Active Directory (AD)** enquanto servidores de arquivos rodam **Linux** por estabilidade e custo reduzido.

O **Samba** implementa o protocolo **SMB/CIFS**, permitindo que:
- Pastas Linux sejam mapeadas nativamente no Windows (ex.: `\\srv-arquivos\financeiro`);
- A autenticação e o controle de acesso utilizem **usuários e grupos já centralizados no Active Directory**, evitando contas duplicadas em cada servidor.

---

## 2. Princípio Fundamental: Permissões em Duas Camadas

Um erro comum em suporte e infraestrutura é ajustar apenas o `smb.conf` e esquecer as permissões do sistema de arquivos Linux (ou vice-versa).

O acesso efetivo do usuário é sempre a **interseção mais restritiva** entre:
1. **Permissões do compartilhamento Samba** (`valid users`, `read only`, `write list`);
2. **Permissões POSIX / ACL do diretório no Linux** (`chmod`, `chown`, `setfacl`).

Sempre aplique o **princípio do menor privilégio**: conceda permissão a **grupos do AD** (ex.: `GRP_Financeiro_RW`, `GRP_Financeiro_RO`) em vez de usuários individuais.

---

## 3. Exemplo Genérico de `smb.conf` (Laboratório)

Trecho ilustrativo de `/etc/samba/smb.conf` para um servidor membro de domínio (`LAB.LOCAL`):

```ini
[global]
   workgroup = LAB
   realm = LAB.LOCAL
   security = ADS
   server string = Servidor de Arquivos Linux (Lab)

   # Mapeamento de IDs (exemplo genérico de laboratório)
   idmap config * : backend = tdb
   idmap config * : range = 3000-7999
   idmap config LAB : backend = rid
   idmap config LAB : range = 10000-99999

   winbind use default domain = yes
   vfs objects = acl_xattr
   map acl inherit = yes

[Financeiro]
   comment = Pasta compartilhada do setor Financeiro
   path = /srv/samba/financeiro
   browseable = yes
   read only = no
   valid users = @"LAB\GRP_Financeiro_RW", @"LAB\GRP_Financeiro_RO"
   write list = @"LAB\GRP_Financeiro_RW"
   create mask = 0660
   directory mask = 0770
```

---

## 4. Checklist de Validação antes de Liberar para Usuários

### Passo 1 — Validar sintaxe do Samba com `testparm`
Sempre execute após qualquer alteração no `/etc/samba/smb.conf`:

```bash
testparm -s
```

Se houver erros de sintaxe ou parâmetros obsoletos, corrija antes de recarregar o serviço.

### Passo 2 — Verificar permissões do diretório no Linux
```bash
ls -ld /srv/samba/financeiro
getfacl /srv/samba/financeiro
```

### Passo 3 — Validar serviços e portas SMB
```bash
systemctl status smbd nmbd winbind
ss -tlnp | grep -E ':(139|445)\b'
```

### Passo 4 — Testar acesso a partir de uma estação Windows
1. Testar conectividade na porta SMB (`445`):
   ```powershell
   Test-NetConnection srv-arquivos.lab.local -Port 445
   ```
2. Validar acesso com usuário do grupo **leitura/escrita** (criar, editar e apagar arquivo de teste).
3. Validar acesso com usuário do grupo **somente leitura** (confirmar que leitura funciona e gravação é bloqueada).
4. Validar que usuário **fora dos grupos autorizados** recebe acesso negado.

---

## 5. Erros Comuns e Onde Olhar Primeiro

- **Usuário pede senha em loop ou "Acesso negado":** conferir se a conta está bloqueada/expirada no AD, se o usuário pertence ao grupo correto e se as permissões POSIX/ACL do diretório batem com o `smb.conf`.
- **Pasta não abre por nome (`\\srv-arquivos`), mas abre por IP:** problema de **DNS** (testar `nslookup srv-arquivos`).
- **Erro de horário/Kerberos na autenticação do domínio:** verificar sincronização de relógio (NTP) entre o servidor Linux e o Controlador de Domínio (diferença > 5 minutos quebra Kerberos).
