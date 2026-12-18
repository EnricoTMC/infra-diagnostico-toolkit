# Checklist de troubleshooting de redes (N1 / N2)

Ordem que sigo para investigar problemas de rede sem ficar chutando causa. Ajuda a isolar rápido se o problema está na máquina, na rede local, no DNS ou no servidor.

## 1. Perguntas antes de mexer na máquina

1. Afeta só um computador, um setor/switch ou a empresa inteira?
2. Qual a mensagem exata de erro (`DNS_PROBE_FINISHED`, `Acesso negado`, `Tempo limite esgotado`)?
3. Funcionava antes? Teve queda de energia, troca de cabo, atualização ou troca de senha?
4. Está no cabo (Ethernet), Wi-Fi ou VPN?

## 2. Testes em camadas (de baixo para cima)

| Camada | O que olhar | Windows (CMD/PowerShell) | Linux (Bash) | Causa comum se falhar |
| :--- | :--- | :--- | :--- | :--- |
| 1. Física / Link | Cabo encaixado, LED da placa/switch, Wi-Fi | `Get-NetAdapter` | `ip -br link` | Cabo ruim, porta de switch parada, adaptador desativado |
| 2. IP / DHCP | IP na faixa correta (não `169.254.x.x`) | `ipconfig /all` | `ip -br addr` | DHCP fora, VLAN errada ou conflito de IP |
| 3. Gateway | Resposta do roteador/firewall local | `ping <gateway>` | `ping -c 4 <gateway>` | Problema na rede local, switch ou máscara errada |
| 4. Saída por IP | Internet sem depender de DNS | `ping 1.1.1.1` / `tracert 1.1.1.1` | `ping -c 4 1.1.1.1` / `tracepath 1.1.1.1` | Link ISP fora, bloqueio no firewall ou sem rota padrão |
| 5. DNS | Tradução de nomes internos e externos | `nslookup google.com` | `getent hosts google.com` | DNS interno/AD parado ou mal configurado na estação |
| 6. Serviço / Porta | Porta do serviço respondendo (ex.: 445, 443) | `Test-NetConnection <host> -Port 445` | `ss -tlnp` / `nc -zv <host> 445` | Serviço parado no servidor, firewall local ou credencial |

## 3. Comandos que mais uso

Windows:
```cmd
ipconfig /all
ipconfig /release && ipconfig /renew
ipconfig /flushdns
ping -n 4 <gateway>
tracert 1.1.1.1
nslookup <dominio>
```

Linux:
```bash
ip -br addr
ip route show default
ping -c 4 <gateway>
getent hosts google.com
ss -tlnp
```

## 4. O que anotar antes de escalonar (N1 -> N2)

- Usuário, hostname da máquina e setor
- Se é isolado ou geral
- Saída do `diagnostico-estacao.ps1` ou prints de `ipconfig`, `ping` e `tracert`
- O que já foi testado (troca de cabo, renovação de IP, reinício) e horário de início
