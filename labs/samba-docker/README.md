# Lab Docker: servidor Samba local

Subo esse container quando quero testar acesso SMB (portas `139` e `445`) e permissões de leitura/escrita pelo Windows sem precisar criar uma VM inteira.

As senhas no `docker-compose.yml` são só para laboratório local.

## Pastas e usuários do lab

| Pasta | Caminho no container | Permissão |
| :--- | :--- | :--- |
| `Publico` | `/mount/publico` | Leitura aberta |
| `TI` | `/mount/ti` | `analista` (leitura/escrita) e `leitor` (só leitura) |

## Como subir

```bash
cd labs/samba-docker
mkdir -p dados/publico dados/ti
docker compose up -d
```

Para checar se subiu e validar o `smb.conf`:

```bash
docker ps --filter name=samba-lab
docker exec samba-lab testparm -s
```

## Como testar no Windows

1. Conferir se a porta 445 responde:
   ```powershell
   Test-NetConnection localhost -Port 445
   ```
2. Abrir no Explorador de Arquivos:
   - `\\localhost\Publico`
   - `\\localhost\TI` (testar primeiro com `leitor` e depois com `analista`)

Para parar o lab: `docker compose down`.
