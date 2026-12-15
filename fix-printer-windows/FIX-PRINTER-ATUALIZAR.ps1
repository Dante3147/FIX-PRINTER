<#
  FIX-PRINTER // ATUALIZADOR (Windows)

  -Acao verificar : compara a versao local (version.json desta pasta) com a do GitHub
                    e lista o que mudou. Saida: 0 = em dia, 10 = ha versao nova,
                    1 = sem conexao ou erro.
  -Acao aplicar   : baixa o repositorio do GitHub e copia os arquivos desta pasta.
                    -Esperar : espera 3 s (o .bat que chamou precisa fechar antes).
                    -Reabrir : caminho do .bat para abrir de novo ao terminar.

  Nao mexe em EWR\ (motor) nem em relatorios\.
#>
param(
    [ValidateSet("verificar", "aplicar")] [string]$Acao = "verificar",
    [string]$Reabrir = "",
    [switch]$Esperar
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Pasta     = $PSScriptRoot
$LocalJson = Join-Path $Pasta "version.json"

# Endereco de teste opcional (usado pelo simulador): nao precisa mudar no uso normal.
$UrlVersao = $env:FIXPRINTER_URL_VERSAO
$UrlZip    = $env:FIXPRINTER_URL_ZIP

function ConvertTo-Versao([string]$v) {
    $limpa = ($v -replace '[^0-9.]', '').Trim('.')
    if (-not $limpa) { return [version]"0.0" }
    return [version]$limpa
}

function Read-VersaoLocal {
    if (-not (Test-Path $LocalJson)) { return $null }
    return (Get-Content -Raw -Encoding UTF8 $LocalJson | ConvertFrom-Json)
}

function Get-VersaoNuvem($local) {
    $url = if ($UrlVersao) { $UrlVersao } else { "https://raw.githubusercontent.com/$($local.repo)/$($local.branch)/version.json" }
    # O GitHub entrega o JSON como texto puro: converte aqui, nao no Invoke-RestMethod.
    $resp = Invoke-WebRequest -Uri $url -TimeoutSec 6 -UseBasicParsing -ErrorAction Stop
    # Le os bytes e decodifica como UTF-8 (o PowerShell 5.1 usa Windows-1252 sem charset).
    $bytes = $resp.RawContentStream.ToArray()
    $txt = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF).Trim()
    $obj = $txt | ConvertFrom-Json
    if (-not $obj.version) { throw "version.json remoto sem o campo version." }
    return $obj
}

function Get-MudancasNovas($local, $remoto) {
    $atual = ConvertTo-Versao $local.version
    $lista = @()
    foreach ($e in $remoto.changelog) {
        if ((ConvertTo-Versao $e.version) -gt $atual) { $lista += $e }
    }
    return $lista
}

function Write-Mudancas($lista) {
    foreach ($e in $lista) {
        Write-Host ("  [ v" + $e.version + " ]  " + $e.date) -ForegroundColor Cyan
        foreach ($c in $e.changes) { Write-Host ("    + " + $c) -ForegroundColor White }
        Write-Host ""
    }
}

$local = Read-VersaoLocal
if (-not $local) {
    Write-Host "  [AVISO] version.json nao encontrado nesta pasta. Atualizacao ignorada." -ForegroundColor Yellow
    exit 1
}

if ($Acao -eq "verificar") {
    try {
        $remoto = Get-VersaoNuvem $local
    } catch {
        Write-Host "  [AVISO] Nao foi possivel checar a versao (sem conexao ou arquivo invalido)." -ForegroundColor DarkGray
        exit 1
    }
    if ((ConvertTo-Versao $remoto.version) -le (ConvertTo-Versao $local.version)) {
        Write-Host ("  Versao v" + $local.version + " - em dia (GitHub: v" + $remoto.version + ").") -ForegroundColor Green
        exit 0
    }
    Write-Host ("  [ATUALIZACAO] Versao nova disponivel: v" + $remoto.version + "  (sua versao: v" + $local.version + ")") -ForegroundColor Yellow
    Write-Host ""
    Write-Mudancas (Get-MudancasNovas $local $remoto)
    exit 10
}

# ---- aplicar ----------------------------------------------------------------------
$NoWindow = $false
try {
    if ($Esperar) { Start-Sleep -Seconds 3 }

    $remoto = Get-VersaoNuvem $local
    if ((ConvertTo-Versao $remoto.version) -le (ConvertTo-Versao $local.version)) {
        Write-Host ("  Ja esta na versao v" + $local.version + ". Nada a fazer.") -ForegroundColor Green
        exit 0
    }

    Write-Host ("  Atualizando v" + $local.version + " -> v" + $remoto.version + " ...") -ForegroundColor Yellow
    Write-Host ""
    Write-Mudancas (Get-MudancasNovas $local $remoto)

    $tmp = Join-Path $env:TEMP ("fixprinter-upd-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp "pacote.zip"
        $urlZip = if ($UrlZip) { $UrlZip } else { "https://github.com/$($local.repo)/archive/refs/heads/$($local.branch).zip" }
        Write-Host "  Baixando o pacote do GitHub..." -ForegroundColor DarkGray
        Invoke-WebRequest -Uri $urlZip -OutFile $zip -TimeoutSec 180 -UseBasicParsing

        $extr = Join-Path $tmp "extraido"
        Expand-Archive -Path $zip -DestinationPath $extr -Force
        $raiz = Get-ChildItem $extr -Directory | Select-Object -First 1
        if (-not $raiz) { throw "Pacote vazio ou fora do formato esperado." }
        $origem = Join-Path $raiz.FullName "fix-printer-windows"
        if (-not (Test-Path $origem)) { throw "Pasta fix-printer-windows nao encontrada no pacote baixado." }

        $ignorar = @("EWR", "relatorios")
        foreach ($item in Get-ChildItem $origem) {
            if ($ignorar -contains $item.Name) { continue }
            Copy-Item -Path $item.FullName -Destination $Pasta -Recurse -Force
        }

        $confere = Read-VersaoLocal
        if ((ConvertTo-Versao $confere.version) -lt (ConvertTo-Versao $remoto.version)) {
            throw "Os arquivos copiados nao trouxeram a versao v$($remoto.version)."
        }
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host ""
    Write-Host ("  [OK] Atualizado para v" + $remoto.version + ".") -ForegroundColor Green
    if ($Reabrir -and (Test-Path $Reabrir)) {
        Write-Host "  Reabrindo o FIX-PRINTER..." -ForegroundColor Cyan
        Start-Sleep -Seconds 2
        Start-Process -FilePath $Reabrir -WorkingDirectory $Pasta
    }
    exit 0
} catch {
    Write-Host ""
    Write-Host ("  [ERRO] Nao foi possivel atualizar: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host "  O programa atual continua no lugar. Tente de novo mais tarde." -ForegroundColor DarkGray
    exit 1
}
