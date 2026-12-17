# Laboratório Docker: Servidor Samba (SMB/CIFS)

Ambiente isolado em **Docker** para praticar mapeamento de pastas em rede, testes de permissões (leitura vs. leitura/escrita) e validação de conectividade SMB (`445`/`139`) entre estações **Windows** e um servidor **Linux/Samba** sem precisar subir uma VM completa.

> **Aviso:** As credenciais definidas no `docker-compose.yml` são **exclusivas para laboratório local**. Nunca utilize senhas simples ou usuários genéricos em produção.

---

## Usuários e Compartilhamentos do Lab

| Compartilhamento | Caminho no container | Acesso |
| :--- | :--- | :--- |
| `Publico` | `/mount/publico` | Leitura pública (convidados/todos) |
| `TI` | `/mount/ti` | `analista` (leitura e escrita) · `leitor` (somente leitura) |

---

## Como Subir o Laboratório

```bash
cd labs/samba-docker
mkdir -p dados/publico dados/ti
docker compose up -d
```

Verificar se o container está ativo e com portas SMB expostas:

```bash
docker ps --filter name=samba-lab
docker exec samba-lab testparm -s
```

---

## Como Testar a partir do Windows

1. Verificar conectividade na porta SMB (`445`):
   ```powershell
   Test-NetConnection localhost -Port 445
   ```
2. Abrir o Explorador de Arquivos e acessar:
   - `\\localhost\Publico`
   - `\\localhost\TI` (testar primeiro com `leitor` confirmando bloqueio de escrita, e depois com `analista` confirmando criação/edição de arquivos).

---

## Encerrar o Ambiente

```bash
docker compose down
```
