# Checklist de Troubleshooting de Redes em Camadas (N1 / N2)

Guia prático para investigar falhas de conectividade de forma ordenada, evitando tentativas aleatórias e facilitando o escalonamento documentado quando necessário.

---

## 1. Levantamento Inicial (antes de mexer na máquina)

Ao receber um chamado de "sem internet" ou "sistema fora do ar", confirme primeiro:

1. **Escopo:** o problema afeta **apenas 1 usuário**, **um setor/switch** ou **toda a empresa**?
2. **Sintoma exato:** aparece alguma mensagem de erro (ex.: `DNS_PROBE_FINISHED`, `Acesso negado`, `Tempo limite esgotado`)?
3. **Linha do tempo:** funcionava normalmente antes? Houve troca de cabo, queda de energia, atualização ou mudança de senha?
4. **Tipo de conexão:** rede cabeada (Ethernet), Wi-Fi corporativo ou VPN?

---

## 2. Diagnóstico em Camadas (de baixo para cima)

Siga a ordem abaixo para isolar rapidamente onde está a falha:

| Camada | O que validar | Windows (CMD/PowerShell) | Linux (Bash) | Causa provável se falhar |
| :--- | :--- | :--- | :--- | :--- |
| **1. Física / Link** | Cabo conectado, LED da placa/switch aceso, Wi-Fi conectado | `Get-NetAdapter` | `ip -br link` | Cabo danificado, porta do switch inativa, driver/adaptador desabilitado |
| **2. Endereço IP / DHCP** | IP válido na faixa da rede (não APIPA `169.254.x.x`) | `ipconfig /all` | `ip -br addr` | Falha no servidor DHCP, VLAN incorreta ou conflito de IP |
| **3. Gateway Local** | Comunicação até o roteador/firewall local | `ping <gateway>` | `ping -c 4 <gateway>` | Bloqueio na rede local, cabo/switch intermediário ou IP/máscara incorreta |
| **4. Rota Externa (IP)** | Saída para a internet sem depender de DNS | `ping 1.1.1.1` / `tracert 1.1.1.1` | `ping -c 4 1.1.1.1` / `tracepath 1.1.1.1` | Queda do link ISP, firewall bloqueando saída ou rota padrão ausente |
| **5. Resolução DNS** | Tradução de nomes para IP (interno e externo) | `nslookup google.com` | `getent hosts google.com` ou `dig google.com` | DNS interno/AD indisponível ou configuração de DNS incorreta na estação |
| **6. Serviço / Aplicação** | Porta/serviço de destino respondendo (ex.: SMB 445, HTTPS 443) | `Test-NetConnection <host> -Port 445` | `ss -tlnp` / `nc -zv <host> 445` | Serviço parado no servidor, firewall de host ou permissão/credencial expirada |

---

## 3. Comandos Rápidos Mais Usados no Dia a Dia

### Windows
```cmd
ipconfig /all
ipconfig /release && ipconfig /renew
ipconfig /flushdns
ping -n 4 <gateway>
tracert 1.1.1.1
nslookup <dominio>
```

### Linux
```bash
ip -br addr
ip route show default
ping -c 4 <gateway>
getent hosts google.com
ss -tlnp
```

---

## 4. Critérios de Escalonamento (N1 → N2 / Infraestrutura)

Antes de escalonar um incidente de rede ou acesso para o Analista de Infraestrutura, registre no chamado:

- **Usuário, estação/hostname e setor afetado.**
- **Escopo validado** (isolado ou geral).
- **Evidência dos testes realizados** (saída do script `diagnostico-estacao.ps1` ou prints de `ipconfig`/`ping`/`tracert`).
- **Ações já tentadas** (ex.: troca de cabo/porta, renovação de IP, reinício de serviço local) e horário do início do incidente.

Essa padronização elimina retrabalho e reduz o tempo de resolução do incidente.
