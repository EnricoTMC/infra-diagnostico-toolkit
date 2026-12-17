<#
.SYNOPSIS
    Coleta rápida de diagnóstico de estação Windows para suporte técnico N1/N2.

.DESCRIPTION
    Executa verificações de sistema, recursos (RAM/disco), configuração de rede (IP, gateway, DNS),
    testes de conectividade em camadas e informações de domínio/Active Directory.
    Pode exportar o resultado em arquivo .txt para anexar em chamados (tickets).

.PARAMETER ExportarRelatorio
    Salva a saída do diagnóstico em um arquivo .txt no diretório atual.

.PARAMETER HostTesteExterno
    Endereço IP usado para teste de conectividade externa (padrão: 1.1.1.1).

.PARAMETER DominioTesteDns
    Domínio usado para validar resolução DNS (padrão: google.com).

.EXAMPLE
    .\diagnostico-estacao.ps1

.EXAMPLE
    .\diagnostico-estacao.ps1 -ExportarRelatorio
#>

[CmdletBinding()]
param(
    [switch]$ExportarRelatorio,
    [string]$HostTesteExterno = "1.1.1.1",
    [string]$DominioTesteDns = "google.com"
)

$ErrorActionPreference = "SilentlyContinue"
$linhas = New-Object System.Collections.Generic.List[string]

function Add-Linha {
    param([string]$Texto = "")
    $linhas.Add($Texto)
    Write-Output $Texto
}

function Add-Secao {
    param([string]$Titulo)
    Add-Linha ""
    Add-Linha ("=" * 68)
    Add-Linha "  $Titulo"
    Add-Linha ("=" * 68)
}

$dataHora = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

Add-Secao "DIAGNÓSTICO DE ESTAÇÃO WINDOWS - $dataHora"

# 1. Informações do Sistema e Domínio
Add-Secao "1. SISTEMA E DOMÍNIO / ACTIVE DIRECTORY"
$cs = Get-CimInstance -ClassName Win32_ComputerSystem
$os = Get-CimInstance -ClassName Win32_OperatingSystem
$uptime = if ($os.LastBootUpTime) { (Get-Date) - $os.LastBootUpTime } else { $null }

Add-Linha ("Hostname        : {0}" -f $env:COMPUTERNAME)
Add-Linha ("Usuário Atual   : {0}\{1}" -f $env:USERDOMAIN, $env:USERNAME)
Add-Linha ("Ingressado AD   : {0}" -f ($(if ($cs.PartOfDomain) { "Sim ($($cs.Domain))" } else { "Não (Workgroup: $($cs.Domain))" })))
Add-Linha ("Logon Server    : {0}" -f ($(if ($env:LOGONSERVER) { $env:LOGONSERVER } else { "N/A" })))
Add-Linha ("Sistema         : {0} (Build {1})" -f $os.Caption, $os.BuildNumber)
if ($uptime) {
    Add-Linha ("Tempo Ligado    : {0}d {1}h {2}m" -f $uptime.Days, $uptime.Hours, $uptime.Minutes)
}

# 2. Recursos (Memória e Disco)
Add-Secao "2. MEMÓRIA E ARMAZENAMENTO"
if ($os.TotalVisibleMemorySize) {
    $ramTotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $ramLivreGB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $ramUsoPct  = [math]::Round((($ramTotalGB - $ramLivreGB) / $ramTotalGB) * 100, 1)
    Add-Linha ("Memória RAM     : {0} GB livre de {1} GB ({2}% em uso)" -f $ramLivreGB, $ramTotalGB, $ramUsoPct)
}

$discos = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3"
foreach ($d in $discos) {
    $totalGB = [math]::Round($d.Size / 1GB, 2)
    $livreGB = [math]::Round($d.FreeSpace / 1GB, 2)
    $usoPct  = if ($totalGB -gt 0) { [math]::Round((($totalGB - $livreGB) / $totalGB) * 100, 1) } else { 0 }
    Add-Linha ("Disco {0,-3}       : {1} GB livre de {2} GB ({3}% em uso)" -f $d.DeviceID, $livreGB, $totalGB, $usoPct)
}

# 3. Configuração de Rede
Add-Secao "3. INTERFACES DE REDE ATIVAS (IP / GATEWAY / DNS)"
$configsRede = Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq "Up" }
$gatewayPrincipal = $null

if ($configsRede) {
    foreach ($cfg in $configsRede) {
        $ipv4 = ($cfg.IPv4Address | ForEach-Object { "$($_.IPAddress)/$($_.PrefixLength)" }) -join ", "
        $gw   = ($cfg.IPv4DefaultGateway | ForEach-Object { $_.NextHop }) -join ", "
        $dns  = ($cfg.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | ForEach-Object { $_.ServerAddresses }) -join ", "

        if (-not $gatewayPrincipal -and $cfg.IPv4DefaultGateway) {
            $gatewayPrincipal = $cfg.IPv4DefaultGateway[0].NextHop
        }

        Add-Linha ("Interface : {0}" -f $cfg.InterfaceAlias)
        Add-Linha ("  IPv4    : {0}" -f ($(if ($ipv4) { $ipv4 } else { "Sem IPv4" })))
        Add-Linha ("  Gateway : {0}" -f ($(if ($gw) { $gw } else { "Nenhum" })))
        Add-Linha ("  DNS     : {0}" -f ($(if ($dns) { $dns } else { "Nenhum" })))
    }
} else {
    Add-Linha "Nenhuma interface de rede ativa encontrada."
}

# 4. Testes de Conectividade em Camadas
Add-Secao "4. TESTES DE CONECTIVIDADE EM CAMADAS"

# Camada 1: Gateway
if ($gatewayPrincipal) {
    $pingGw = Test-Connection -ComputerName $gatewayPrincipal -Count 2 -Quiet
    Add-Linha ("Gateway ({0,-15}) : {1}" -f $gatewayPrincipal, ($(if ($pingGw) { "OK" } else { "FALHA" })))
} else {
    Add-Linha "Gateway                   : NÃO IDENTIFICADO (verificar DHCP/cabo/Wi-Fi)"
}

# Camada 2: Conectividade externa por IP (sem depender de DNS)
$pingExt = Test-Connection -ComputerName $HostTesteExterno -Count 2 -Quiet
Add-Linha ("Internet IP ({0,-11}) : {1}" -f $HostTesteExterno, ($(if ($pingExt) { "OK" } else { "FALHA" })))

# Camada 3: Resolução DNS
$dnsRes = Resolve-DnsName -Name $DominioTesteDns -Type A
if ($dnsRes) {
    $ipResolvido = ($dnsRes | Where-Object { $_.IPAddress } | Select-Object -First 1).IPAddress
    Add-Linha ("Resolução DNS ({0}) : OK -> {1}" -f $DominioTesteDns, $ipResolvido)
} else {
    Add-Linha ("Resolução DNS ({0}) : FALHA" -f $DominioTesteDns)
}

Add-Linha ""
Add-Linha "Diagnóstico concluído."

if ($ExportarRelatorio) {
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $arquivo = "diagnostico-$($env:COMPUTERNAME)-$timestamp.txt"
    $linhas | Out-File -FilePath $arquivo -Encoding UTF8
    Write-Output ""
    Write-Output "Relatório salvo em: $arquivo"
}
