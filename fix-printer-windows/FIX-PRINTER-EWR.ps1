# ============================================================================
# FIX-PRINTER // INSTALADOR DO MOTOR EWR (Windows)
# Baixa o EWR somente do repositorio oficial (RxNaison/Epson-Waste-Reset),
# verifica a origem com "gh attestation verify" quando a GitHub CLI existe e
# extrai ewr.exe + database.json na pasta EWR ao lado deste script.
# Usado pelo FIX-PRINTER.bat (linha de comando) e pela GUI (dot-source).
#
#   -Acao status       mostra versao instalada e a mais recente
#   -Acao instalar     baixa e instala (sempre pergunta antes)
#   -Acao atualizar    instala so se houver versao nova
#   -Acao verificar    linha CHAVE=VALOR para o .bat: INSTALADA= ULTIMA=
# ============================================================================
param(
    [string]$Acao = ""
)

$EwrRepo   = "RxNaison/Epson-Waste-Reset"
$EwrPasta  = Join-Path $PSScriptRoot "EWR"
$EwrVersao = Join-Path $EwrPasta "versao.txt"

function Get-EwrInstalado {
    if (-not (Test-Path (Join-Path $EwrPasta "ewr.exe"))) { return $null }
    if (Test-Path $EwrVersao) { return (Get-Content $EwrVersao -ErrorAction SilentlyContinue | Select-Object -First 1).Trim() }
    return "desconhecida"
}

# Arquivo certo para este PC: -win.zip ou -win-arm64.zip.
function Get-EwrSufixo {
    $arq = $env:PROCESSOR_ARCHITEW6432
    if (-not $arq) { $arq = $env:PROCESSOR_ARCHITECTURE }
    if ($arq -eq "ARM64") { return "-win-arm64.zip" }
    return "-win.zip"
}

# Ultima versao publicada: { Tag; Nome; Url; Tamanho }.
function Get-EwrUltima {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$EwrRepo/releases/latest" -Headers @{ "User-Agent" = "FIX-PRINTER" } -UseBasicParsing
    $sufixo = Get-EwrSufixo
    $ativo = @($rel.assets | Where-Object { $_.name -eq ("EWR-" + $rel.tag_name + $sufixo) }) | Select-Object -First 1
    if (-not $ativo) { throw "A versao $($rel.tag_name) nao tem o arquivo EWR-$($rel.tag_name)$sufixo." }
    # So aceita download do proprio GitHub do repositorio oficial.
    if ($ativo.browser_download_url -notlike "https://github.com/$EwrRepo/releases/download/*") {
        throw "Endereco de download inesperado: $($ativo.browser_download_url)"
    }
    [pscustomobject]@{ Tag = [string]$rel.tag_name; Nome = [string]$ativo.name; Url = [string]$ativo.browser_download_url; Tamanho = [long]$ativo.size }
}

# Verificacao de origem. Devolve "ok", "falhou" ou "sem-gh".
function Test-EwrAtestado([string]$arquivo) {
    $gh = Get-Command gh -ErrorAction SilentlyContinue
    if (-not $gh) { return "sem-gh" }
    $saida = & $gh.Source attestation verify $arquivo -R $EwrRepo 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) { return "ok" }
    if ($saida -match "auth|login|token") { return "sem-gh" }
    return "falhou"
}

# Baixa, verifica e instala. $perguntar = scriptblock(texto) -> bool, para confirmar.
function Install-Ewr([scriptblock]$perguntar, [bool]$soSeNova = $false) {
    $atual = Get-EwrInstalado
    "Consultando a ultima versao do EWR em github.com/$EwrRepo ..."
    $ult = Get-EwrUltima
    "Instalada: " + $(if ($atual) { $atual } else { "nenhuma" }) + "   Ultima: " + $ult.Tag
    if ($soSeNova -and $atual -eq $ult.Tag) { "[OK] O EWR ja esta na versao mais recente."; return }

    $mb = "{0:N1} MB" -f ($ult.Tamanho / 1MB)
    if (-not (& $perguntar "Baixar $($ult.Nome) ($mb) de github.com/$EwrRepo e instalar na pasta EWR?")) { "Cancelado. Nada foi baixado."; return }

    $tmp = Join-Path $env:TEMP ("fixprinter-ewr-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp $ult.Nome
        "Baixando $($ult.Nome)..."
        $pp = $ProgressPreference; $ProgressPreference = "SilentlyContinue"
        try { Invoke-WebRequest -Uri $ult.Url -OutFile $zip -UseBasicParsing -Headers @{ "User-Agent" = "FIX-PRINTER" } }
        finally { $ProgressPreference = $pp }
        if ((Get-Item $zip).Length -ne $ult.Tamanho) { throw "Download incompleto (tamanho diferente do publicado)." }

        "Verificando a origem (gh attestation verify)..."
        switch (Test-EwrAtestado $zip) {
            "ok"     { "[OK] Origem verificada: o arquivo foi gerado pelo repositorio oficial." }
            "falhou" { throw "A verificacao de origem FALHOU. O arquivo foi descartado e nada foi instalado." }
            default  {
                "[AVISO] Nao deu para verificar a origem: falta a GitHub CLI (gh) ou o login (gh auth login)."
                if (-not (& $perguntar "Instalar mesmo assim? O download veio do GitHub oficial do EWR, mas nao foi verificado.")) {
                    "Cancelado. Nada foi instalado."; return
                }
            }
        }

        $ext = Join-Path $tmp "x"
        Expand-Archive -Path $zip -DestinationPath $ext -Force
        $exe = Get-ChildItem $ext -Recurse -Filter "ewr.exe" | Select-Object -First 1
        if (-not $exe) { throw "ewr.exe nao encontrado dentro de $($ult.Nome)." }
        if (-not (Test-Path $EwrPasta)) { New-Item -ItemType Directory -Path $EwrPasta | Out-Null }
        Get-ChildItem $exe.DirectoryName -File | Copy-Item -Destination $EwrPasta -Force
        Set-Content -Path $EwrVersao -Value $ult.Tag -Encoding ASCII
        "[OK] EWR $($ult.Tag) instalado em $EwrPasta"
        "Ao abrir o ewr.exe pela primeira vez, o Windows pode avisar que o app nao e reconhecido: o EWR nao tem assinatura de codigo."
    }
    finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ---- Linha de comando (usada pelo .bat) ----------------------------------------------

if ($Acao) {
    $confirmar = {
        param($texto)
        $r = Read-Host ($texto + " [S/N]")
        return ($r -match '^[sS]')
    }
    try {
        switch ($Acao.ToLower()) {
            "status" {
                $atual = Get-EwrInstalado
                "Instalada: " + $(if ($atual) { $atual } else { "nenhuma" })
                try { "Ultima:    " + (Get-EwrUltima).Tag } catch { "Ultima:    nao consegui consultar (" + $_.Exception.Message + ")" }
            }
            "verificar" {
                $atual = Get-EwrInstalado
                "INSTALADA=" + $(if ($atual) { $atual } else { "" })
                try { "ULTIMA=" + (Get-EwrUltima).Tag } catch { "ULTIMA=" }
            }
            "instalar"  { Install-Ewr $confirmar $false }
            "atualizar" { Install-Ewr $confirmar $true }
            default     { "Acao desconhecida: $Acao (use status, instalar, atualizar ou verificar)"; exit 2 }
        }
    }
    catch {
        "[ERRO] " + $_.Exception.Message
        exit 1
    }
}
