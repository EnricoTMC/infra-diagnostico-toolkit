<#
.SYNOPSIS
    Auditoria básica de contas e segurança no Active Directory (contas bloqueadas, expiradas e inativas).

.DESCRIPTION
    Script voltado para rotinas de suporte N2, infraestrutura e governança de acessos (Blue Team / IAM).
    Requer o módulo RSAT ActiveDirectory instalado em estação ingressada no domínio.

.PARAMETER DiasInatividade
    Número de dias sem logon para considerar uma conta inativa (padrão: 90).

.PARAMETER ExportarRelatorio
    Salva o resumo em arquivo .txt no diretório atual.

.EXAMPLE
    .\auditoria-ad.ps1

.EXAMPLE
    .\auditoria-ad.ps1 -DiasInatividade 60 -ExportarRelatorio
#>

[CmdletBinding()]
param(
    [int]$DiasInatividade = 90,
    [switch]$ExportarRelatorio
)

$ErrorActionPreference = "Stop"

if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
    Write-Warning "Módulo 'ActiveDirectory' (RSAT) não encontrado neste host."
    Write-Output "Instale via RSAT (Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0) ou execute em um servidor/estação de gestão com RSAT."
    exit 1
}

Import-Module ActiveDirectory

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
$dominio = (Get-ADDomain).DNSRoot

Add-Secao "AUDITORIA ACTIVE DIRECTORY ($dominio) - $dataHora"

# 1. Contas bloqueadas
Add-Secao "1. CONTAS BLOQUEADAS"
$bloqueadas = Search-ADAccount -LockedOut -UsersOnly
if ($bloqueadas) {
    foreach ($u in $bloqueadas) {
        Add-Linha ("- {0,-22} | {1}" -f $u.SamAccountName, $u.Name)
    }
} else {
    Add-Linha "Nenhuma conta bloqueada encontrada."
}

# 2. Senhas expiradas
Add-Secao "2. CONTAS COM SENHA EXPIRADA (ATIVAS)"
$expiradas = Search-ADAccount -PasswordExpired -UsersOnly | Where-Object { $_.Enabled -eq $true }
if ($expiradas) {
    foreach ($u in $expiradas) {
        Add-Linha ("- {0,-22} | {1}" -f $u.SamAccountName, $u.Name)
    }
} else {
    Add-Linha "Nenhuma conta ativa com senha expirada."
}

# 3. Usuários inativos há mais de N dias
Add-Secao "3. CONTAS ATIVAS INATIVAS HÁ MAIS DE $DiasInatividade DIAS"
$inativas = Search-ADAccount -AccountInactive -TimeSpan (New-TimeSpan -Days $DiasInatividade) -UsersOnly |
    Where-Object { $_.Enabled -eq $true }

if ($inativas) {
    foreach ($u in $inativas) {
        $ultimoLogon = if ($u.LastLogonDate) { $u.LastLogonDate.ToString("yyyy-MM-dd") } else { "Nunca logou" }
        Add-Linha ("- {0,-22} | Último logon: {1,-12} | {2}" -f $u.SamAccountName, $ultimoLogon, $u.Name)
    }
} else {
    Add-Linha "Nenhuma conta ativa inativa há mais de $DiasInatividade dias."
}

# 4. Contas com 'Senha Nunca Expira' (ponto de atenção de segurança)
Add-Secao "4. CONTAS ATIVAS COM 'SENHA NUNCA EXPIRA'"
$nuncaExpira = Search-ADAccount -PasswordNeverExpires -UsersOnly | Where-Object { $_.Enabled -eq $true }
if ($nuncaExpira) {
    Add-Linha ("Total encontrado: {0}" -f ($nuncaExpira | Measure-Object).Count)
    foreach ($u in $nuncaExpira) {
        Add-Linha ("- {0,-22} | {1}" -f $u.SamAccountName, $u.Name)
    }
} else {
    Add-Linha "Nenhuma conta ativa configurada com senha que nunca expira."
}

Add-Linha ""
Add-Linha "Auditoria concluída."

if ($ExportarRelatorio) {
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $arquivo = "auditoria-ad-$timestamp.txt"
    $linhas | Out-File -FilePath $arquivo -Encoding UTF8
    Write-Output ""
    Write-Output "Relatório salvo em: $arquivo"
}
