# Anotações de lab: Samba (Linux) + Active Directory (Windows)

Resumo prático que montei durante meus estudos e rotina de suporte sobre compartilhamento de pastas entre servidor Linux (Samba / SMB) e estações Windows no Active Directory.

Todos os nomes de domínio, grupos e caminhos abaixo são de laboratório.

## Por que usar Samba com AD

É bem comum ver estações Windows autenticadas no Active Directory acessando pastas que ficam num servidor Linux. Com o Samba (protocolo SMB/CIFS), a estação Windows mapeia a pasta normalmente (tipo `\\srv-arquivos\financeiro`) usando os mesmos usuários e grupos que já existem no AD.

## Permissões em duas camadas

Um erro bem comum é mexer só no `smb.conf` e esquecer as permissões da pasta no Linux (ou o contrário). Na prática, vale sempre o lado mais restritivo entre:

1. Regras do compartilhamento no `smb.conf` (`valid users`, `read only`, `write list`)
2. Permissões POSIX / ACL no Linux (`chmod`, `chown`, `setfacl`)

A boa prática é liberar acesso por grupo do AD (ex.: `GRP_Financeiro_RW` e `GRP_Financeiro_RO`) em vez de colocar usuário por usuário, seguindo menor privilégio.

## Exemplo de `smb.conf` (lab)

```ini
[global]
   workgroup = LAB
   realm = LAB.LOCAL
   security = ADS
   server string = Servidor de Arquivos Linux (Lab)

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

## O que conferir antes de liberar

1. Validar sintaxe do Samba:
   ```bash
   testparm -s
   ```
2. Conferir dono e ACL da pasta no Linux:
   ```bash
   ls -ld /srv/samba/financeiro
   getfacl /srv/samba/financeiro
   ```
3. Checar serviços e portas SMB (139/445):
   ```bash
   systemctl status smbd nmbd winbind
   ss -tlnp | grep -E ':(139|445)\b'
   ```
4. Testar numa estação Windows:
   ```powershell
   Test-NetConnection srv-arquivos.lab.local -Port 445
   ```
   Testar acesso com um usuário RW (criar/apagar arquivo), um usuário RO (só leitura) e um usuário fora dos grupos (precisa dar acesso negado).

## Problemas comuns

- **Pede senha em loop ou dá acesso negado:** checar se a conta está bloqueada no AD, se o usuário está no grupo certo e se as permissões POSIX/ACL da pasta batem com o `smb.conf`.
- **Abre por IP, mas não por nome (`\\srv-arquivos`):** problema de DNS (`nslookup srv-arquivos`).
- **Erro de autenticação no domínio (Kerberos):** conferir relógio/NTP entre o servidor Linux e o Controlador de Domínio (mais de 5 minutos de diferença já quebra o Kerberos).
