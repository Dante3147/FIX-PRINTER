# ============================================================================
# FIX-PRINTER // DIAGNOSTICO EPSON (biblioteca + linha de comando)
# Usado pelo FIX-PRINTER.bat (linha de comando) e pelo FIX-PRINTER-GUI.ps1
# (carregado com ". .\FIX-PRINTER-DIAG.ps1"). Tudo aqui e somente leitura:
# nada e gravado na impressora.
#
#   -Acao recursos    [-Ip x]   linhas CHAVE=VALOR com o que o modelo tem (para o .bat)
#   -Acao diagnostico [-Ip x]   le o status e o historico de erros e explica cada erro
#   -Acao consultar -Codigo X   explica um codigo: E-11, W-01, I-22, 0x31, 0x000031, L5...
#   -Acao luzes                 lista os padroes de luzes do painel
#   -Acao rede                  impressoras Epson na rede (IP) e o Wi-Fi do PC
#   -Acao relatorio   [-Ip x]   tinta, saude das pecas, paginas; salva TXT/HTML em relatorios#   -Acao qrcode      [-Ip x]   abre no navegador o QR da impressora (tema da corporacao) para o app
#   -Acao senhawifi             senha do Wi-Fi em que o PC esta conectado (perfil salvo no Windows)
#   -Acao estado      [-Ip x]   uma leitura: ERRO=codigo (vazio = sem erro), ESTADO=, MODELO=
#   -Acao monitor     [-Ip x] [-Intervalo s]   le o status em loop e avisa erros (Ctrl+C para sair)
#
# Dados: EWR\ewr.exe + EWR\database.json (motor EWR) e epson-errors.json (catalogo).
# ============================================================================
param(
    [string]$Acao = "",
    [string]$Ip = "",
    [string]$Codigo = "",
    [int]$Intervalo = 20
)

$DiagPasta    = $PSScriptRoot
$DiagEwr      = Join-Path $DiagPasta "EWR\ewr.exe"
$DiagDb       = Join-Path $DiagPasta "EWR\database.json"
$DiagCatalogo = Join-Path $DiagPasta "epson-errors.json"

# ---- Motor EWR ------------------------------------------------------------------

# Roda o ewr.exe em modo --json e devolve a linha "result" (ok, error, data...).
function Invoke-EwrJson([string[]]$Argumentos) {
    if (-not (Test-Path $DiagEwr)) { throw "Motor EWR nao encontrado em: $DiagEwr" }
    $codificacao = $null
    try { $codificacao = [Console]::OutputEncoding; [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
    Push-Location (Split-Path -Parent $DiagEwr)
    try {
        # stdin vazio: o EWR nunca fica esperando o teclado.
        $linhas = $null | & $DiagEwr @Argumentos --json 2>$null
    }
    finally {
        Pop-Location
        if ($codificacao) { try { [Console]::OutputEncoding = $codificacao } catch {} }
    }
    $resultado = $null
    foreach ($linha in $linhas) {
        $texto = "$linha".Trim()
        if (-not $texto.StartsWith("{")) { continue }
        try { $obj = $texto | ConvertFrom-Json } catch { continue }
        if ($obj.type -eq "result") { $resultado = $obj }
    }
    if (-not $resultado) { throw "O EWR nao devolveu resultado. Veja o arquivo ewr_trace.log na pasta EWR." }
    return $resultado
}

# A leitura so vale se a impressora respondeu. Desligada ou fora da rede, o EWR devolve
# ok=false com data preenchido e printer=null (docs/json-output.md), nao um data vazio.
# Devolve $null quando leu, ou o texto da falha.
function Get-FalhaLeitura($status, [string]$via) {
    if ($status -and $status.data -and $null -ne $status.data.printer) { return $null }
    $motivo = if ($status -and $status.error) { [string]$status.error } else { "a impressora nao respondeu" }
    $motivo = $motivo.Trim()
    if ($motivo -notmatch '[.?!]$') { $motivo += "." }
    return "Nao consegui ler a impressora ($via): $motivo Ela esta ligada e conectada?"
}

function Get-ArgsRede([string]$ip) {
    if ($ip) { return @("--ip", $ip.Trim()) }
    return @()
}

# ---- Banco do EWR: o que cada modelo suporta ----------------------------------------

function Get-DiagDatabase {
    if (-not $script:DiagDbCache) {
        if (-not (Test-Path $DiagDb)) { throw "database.json nao encontrado em: $DiagDb" }
        Add-Type -AssemblyName System.Web.Extensions
        $leitor = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $leitor.MaxJsonLength = [int]::MaxValue
        $script:DiagDbCache = $leitor.DeserializeObject([IO.File]::ReadAllText($DiagDb, [Text.Encoding]::UTF8))
    }
    return $script:DiagDbCache
}

# Um modelo guarda os dados nele mesmo ou aponta para uma "spec" compartilhada.
function Get-RecursosModelo([string]$modelo) {
    $r = [ordered]@{ Modelo = $modelo; Conhecido = $false; Jatos = $false; Normal = $false; Intensa = $false; Carga = $false }
    if (-not $modelo) { return [pscustomobject]$r }
    $db = Get-DiagDatabase
    $entrada = $null
    foreach ($grupo in @("models", "keyless_models")) {
        if ($db.ContainsKey($grupo) -and $db[$grupo].ContainsKey($modelo)) { $entrada = $db[$grupo][$modelo]; break }
    }
    if (-not $entrada) { return [pscustomobject]$r }
    if ($entrada.ContainsKey("spec")) {
        $nomeSpec = $entrada["spec"]
        if (-not $db["specs"].ContainsKey($nomeSpec)) { return [pscustomobject]$r }
        $entrada = $db["specs"][$nomeSpec]
    }
    $r.Conhecido = $true
    $r.Jatos = $true
    if ($entrada.ContainsKey("cleaning")) {
        $limpeza = $entrada["cleaning"]
        if ($limpeza.ContainsKey("clean")) {
            $niveis = @($limpeza["clean"].Keys)
            $r.Normal  = $niveis -contains "normal"
            $r.Intensa = $niveis -contains "strong"
        }
        if ($limpeza.ContainsKey("charge") -and $limpeza["charge"].Count -gt 0) { $r.Carga = $true }
    }
    return [pscustomobject]$r
}

# Detecta o modelo conectado (USB ou rede) e diz o que ele suporta.
function Get-RecursosImpressora([string]$ip) {
    $status = Invoke-EwrJson ((Get-ArgsRede $ip) + @("--status"))
    $modelo = $null
    if ($status.data) { $modelo = $status.data.model }
    $rec = Get-RecursosModelo $modelo
    $rec | Add-Member -NotePropertyName Erro -NotePropertyValue $(if ($status.ok) { "" } else { [string]$status.error })
    return $rec
}

# ---- Catalogo de erros --------------------------------------------------------------

function Get-CatalogoErros {
    if (-not $script:DiagCatalogoCache) {
        if (-not (Test-Path $DiagCatalogo)) { throw "Catalogo de erros nao encontrado em: $DiagCatalogo" }
        $script:DiagCatalogoCache = @((Get-Content -Raw -Encoding UTF8 $DiagCatalogo | ConvertFrom-Json).erros)
    }
    return $script:DiagCatalogoCache
}

function ConvertTo-Numero([string]$hex) {
    $limpo = $hex.Trim().ToUpper()
    if ($limpo.StartsWith("0X")) { $limpo = $limpo.Substring(2) }
    if ($limpo -notmatch '^[0-9A-F]{1,8}$') { return $null }
    return [Convert]::ToInt64($limpo, 16)
}

# Procura por numero (status e fatal), por codigo de visor (E-11 = E-011 = E11),
# por luz (L1..L7) ou por nome (PAPER JAM).
function Find-ErroEpson([string]$texto, [string[]]$tipos = @()) {
    $alvo = $texto.Trim().ToUpper()
    if (-not $alvo) { return @() }
    $lista = Get-CatalogoErros
    if ($tipos.Count -gt 0) { $lista = @($lista | Where-Object { $tipos -contains $_.tipo }) }

    if ($alvo -match '^([EWI])-?0*(\d+)$') {
        $letra = $Matches[1]; $num = [int]$Matches[2]
        return @($lista | Where-Object { $_.tipo -eq "painel" -and $_.codigo -match '^([EWI])-0*(\d+)$' -and $Matches[1] -eq $letra -and [int]$Matches[2] -eq $num })
    }
    if ($alvo -match '^L\d$') { return @($lista | Where-Object { $_.tipo -eq "luzes" -and $_.codigo -eq $alvo }) }
    if ($alvo -like "*RECOVERY*") { return @($lista | Where-Object { $_.codigo -eq "RECOVERY" }) }

    $numero = ConvertTo-Numero $alvo
    if ($null -ne $numero) {
        return @($lista | Where-Object { ($_.tipo -eq "status" -or $_.tipo -eq "fatal") -and (ConvertTo-Numero $_.codigo) -eq $numero })
    }
    return @($lista | Where-Object { $_.nome.ToUpper() -eq $alvo })
}

function Get-RotuloTipo([string]$tipo) {
    switch ($tipo) {
        "status" { "ERRO ATUAL (status)" }
        "fatal"  { "ERRO FATAL (historico)" }
        "painel" { "CODIGO DO VISOR" }
        "luzes"  { "LUZES DO PAINEL" }
        default  { $tipo.ToUpper() }
    }
}

function Format-ErroEpson($e, [string]$prefixo = "") {
    "$prefixo[" + (Get-RotuloTipo $e.tipo) + "] " + $e.codigo + " - " + $e.nome
    "    Onde:    " + $e.onde
    "    Erro:    " + $e.erro
    "    Causa:   " + $e.causa
    "    Solucao: " + $e.solucao
}

function Get-ConsultaErro([string]$codigo) {
    $achados = @(Find-ErroEpson $codigo)
    if ($achados.Count -eq 0) {
        "Codigo '$codigo' nao esta no catalogo."
        "Formatos aceitos: E-11, W-01, I-22, 0x31, 0x000031, L1 a L7 (luzes), RECOVERY."
        return
    }
    foreach ($e in $achados) { Format-ErroEpson $e; "" }
}

function Get-LuzesPainel {
    "PADROES DE LUZES DO PAINEL (modelos sem visor, como L3250 e L3210)"
    ""
    foreach ($e in (Get-CatalogoErros | Where-Object { $_.tipo -eq "luzes" })) {
        "  " + $e.codigo + "  " + $e.nome
        "      Causa:   " + $e.causa
        "      Solucao: " + $e.solucao
    }
}

# ---- Diagnostico completo ------------------------------------------------------------

function Get-NomeSlot([string]$tipo) {
    switch ($tipo) {
        "printer" { "impressora" }
        "general" { "geral" }
        "scanner" { "scanner" }
        "battery" { "bateria" }
        default   { $tipo }
    }
}

function Get-DiagnosticoEpson([string]$ip) {
    $rede = Get-ArgsRede $ip
    $via  = if ($ip) { "rede " + $ip.Trim() } else { "USB" }

    $status = Invoke-EwrJson ($rede + @("--status"))
    $falha = Get-FalhaLeitura $status $via
    if ($falha) { "[FALHA] " + $falha; return }
    $d = $status.data
    $p = $d.printer
    "MODELO: " + $(if ($d.model) { $d.model } else { "nao reconhecido pelo banco do EWR" }) + "   (via $via)"
    if ($p) { "ESTADO: " + $p.state }
    ""

    "-- ERRO ATUAL ------------------------------------------------"
    if ($p -and $null -ne $p.error_code) {
        $achados = @(Find-ErroEpson ("0x{0:X2}" -f [int]$p.error_code) @("status"))
        if ($achados.Count -gt 0) { foreach ($e in $achados) { Format-ErroEpson $e } }
        else { "[ERRO ATUAL] Codigo 0x{0:X2} ({1}) - nao esta no catalogo." -f [int]$p.error_code, $p.error }
    }
    else { "Nenhum erro ativo." }
    ""

    if ($p -and $p.inks) {
        "-- TINTAS ----------------------------------------------------"
        foreach ($t in $p.inks) {
            $nivel = if ($null -ne $t.level) { "$($t.level)%" } else { "?" }
            "  {0,-14} {1,5}  {2}" -f $t.color, $nivel, $t.status
        }
        ""
    }

    if ($d.pads) {
        "-- ALMOFADAS DE TINTA RESIDUAL -------------------------------"
        $alertaLimite = $false; $alertaPerto = $false
        foreach ($a in $d.pads) {
            $pct = if ($null -ne $a.percent) { "$($a.percent)%" } else { "?" }
            "  {0,-22} {1,6}  ({2} de {3})" -f $a.name, $pct, $a.used, $a.max
            if ($null -ne $a.percent) {
                if ($a.percent -ge 100) { $alertaLimite = $true } elseif ($a.percent -ge 90) { $alertaPerto = $true }
            }
        }
        if ($alertaLimite) { ""; foreach ($e in (Find-ErroEpson "E-11")) { Format-ErroEpson $e } }
        elseif ($alertaPerto) { ""; foreach ($e in (Find-ErroEpson "W-11")) { Format-ErroEpson $e } }
        ""
    }

    "-- HISTORICO DE ERROS FATAIS (gravado na impressora) ---------"
    $info = $null
    try { $info = Invoke-EwrJson ($rede + @("--info")) } catch {}
    if (-not $info -or -not $info.data) {
        "Nao foi possivel ler o historico" + $(if ($info -and $info.error) { ": " + $info.error } else { "." })
        return
    }
    $fatais = @($info.data.fatal_errors)
    if ($fatais.Count -eq 0) {
        "Este modelo nao tem o historico de erros fatais no banco do EWR."
        return
    }
    $registrados = 0
    foreach ($f in $fatais) {
        $onde = "slot " + $f.slot + " (" + (Get-NomeSlot $f.kind) + ")"
        if ($null -eq $f.code -or [int]$f.code -lt 0) { "  ${onde}: nao foi possivel ler."; continue }
        if ([int]$f.code -eq 0) { continue }
        $registrados++
        $hex = "0x{0:X2}" -f [int]$f.code
        $achados = @(Find-ErroEpson $hex @("fatal"))
        if ($achados.Count -gt 0) { foreach ($e in $achados) { Format-ErroEpson $e "  $onde " } }
        else { "  ${onde}: codigo $hex - nao esta no catalogo." }
    }
    if ($registrados -eq 0) { "Nenhum erro fatal registrado." }
}

# ---- Rede ------------------------------------------------------------------------------

# Impressoras Epson que respondem na rede (EWR) e filas do Windows com porta TCP/IP.
function Get-RedeImpressoras {
    "-- EPSON NA REDE (busca do EWR, cerca de 2 s) ----------------"
    $lista = Invoke-EwrJson @("--list")
    $achou = 0
    if ($lista -and $lista.data -and $lista.data.network_printers) {
        foreach ($n in $lista.data.network_printers) {
            $achou++
            $nome = if ($n.reported_model) { $n.reported_model } else { "Epson" }
            "[REDE] $nome conectada na rede no IP " + $n.address + $(if ($n.model_match) { "" } else { "  (modelo fora do banco do EWR)" })
        }
    }
    if ($achou -eq 0) { "Nenhuma Epson respondeu na rede. Confira se a impressora e o PC estao na mesma rede." }
    ""
    "-- FILAS DO WINDOWS COM PORTA DE REDE ------------------------"
    $filas = 0
    try {
        $portas = @{}
        foreach ($pt in @(Get-PrinterPort -ErrorAction Stop)) {
            if ($pt.PrinterHostAddress) { $portas[$pt.Name] = $pt.PrinterHostAddress }
        }
        foreach ($pr in @(Get-Printer -ErrorAction Stop)) {
            $ipFila = $portas[$pr.PortName]
            if (-not $ipFila -and $pr.PortName -match '(\d{1,3}(\.\d{1,3}){3})') { $ipFila = $Matches[1] }
            if ($ipFila) { $filas++; "  {0}  ->  IP {1}  ({2})" -f $pr.Name, $ipFila, $pr.PrinterStatus }
        }
    } catch { "  Nao consegui ler as filas: " + $_.Exception.Message }
    if ($filas -eq 0) { "  Nenhuma fila usa porta TCP/IP (as impressoras estao por USB ou WSD)." }
    ""
    "-- WI-FI DO PC -----------------------------------------------"
    $wifi = Get-WifiAtual
    if ($wifi) { "  Rede: " + $wifi.Ssid + "   Sinal: " + $wifi.Sinal + "   IP do PC: " + $wifi.IpPc }
    else { "  O PC nao esta em uma rede Wi-Fi (cabo de rede ou sem Wi-Fi)." }
}

function Get-WifiAtual {
    $saida = @(netsh wlan show interfaces 2>$null)
    $ssid = ($saida | Where-Object { $_ -match '^\s*SSID\s*:' } | Select-Object -First 1)
    if (-not $ssid) { return $null }
    $sinal = ($saida | Where-Object { $_ -match '^\s*(Sinal|Signal)\s*:' } | Select-Object -First 1)
    $ipPc = ""
    try {
        $ipPc = (Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias "Wi-Fi*" -ErrorAction Stop |
            Select-Object -First 1).IPAddress
    } catch {}
    [pscustomobject]@{
        Ssid  = ($ssid -split ':', 2)[1].Trim()
        Sinal = if ($sinal) { ($sinal -split ':', 2)[1].Trim() } else { "?" }
        IpPc  = $ipPc
    }
}

# Senha do Wi-Fi atual, lida do perfil salvo no proprio Windows (a impressora nao informa a senha).
function Get-SenhaWifi {
    $wifi = Get-WifiAtual
    if (-not $wifi) { "O PC nao esta conectado a uma rede Wi-Fi."; return }
    $perfil = @(netsh wlan show profile name="$($wifi.Ssid)" key=clear 2>$null)
    $chave = $perfil | Where-Object { $_ -match '(Conte.do da Chave|Key Content)\s*:' } | Select-Object -First 1
    "Rede Wi-Fi: " + $wifi.Ssid
    if ($chave) { "Senha:      " + ($chave -split ':', 2)[1].Trim() }
    else { "Senha:      (nao disponivel: rede aberta, rede corporativa ou falta de permissao de administrador)" }
    "Use esta senha para colocar a impressora na mesma rede (painel da impressora ou Epson Smart Panel)."
}

# ---- Monitoramento ----------------------------------------------------------------------

# Uma leitura do status. Codigo = $null quando nao ha erro; Falha = texto quando nao leu.
function Get-EstadoEpson([string]$ip) {
    $r = Invoke-EwrJson ((Get-ArgsRede $ip) + @("--status"))
    $falha = Get-FalhaLeitura $r $(if ($ip) { "rede " + $ip.Trim() } else { "USB" })
    if ($falha) {
        return [pscustomobject]@{ Falha = $falha; Codigo = $null; Estado = ""; Modelo = "" }
    }
    $p = $r.data.printer
    [pscustomobject]@{
        Falha  = $null
        Codigo = $(if ($p -and $null -ne $p.error_code) { [int]$p.error_code } else { $null })
        Estado = $(if ($p) { [string]$p.state } else { "" })
        Modelo = [string]$r.data.model
    }
}

function Get-ExplicacaoCodigo([int]$codigo) {
    $hex = "0x{0:X2}" -f $codigo
    $achados = @(Find-ErroEpson $hex @("status"))
    if ($achados.Count -gt 0) { foreach ($e in $achados) { Format-ErroEpson $e } }
    else { "[ERRO ATUAL] Codigo $hex - nao esta no catalogo." }
}

# Trabalhos na fila do Windows: o monitor espera para nao disputar a impressora.
function Test-FilaOcupada {
    try { return @(Get-Printer -ErrorAction Stop | ForEach-Object { Get-PrintJob -PrinterObject $_ -ErrorAction SilentlyContinue }).Count -gt 0 }
    catch { return $false }
}

function Invoke-MonitorEpson([string]$ip, [int]$segundos = 20) {
    if ($segundos -lt 5) { $segundos = 5 }
    $via = if ($ip) { "rede " + $ip.Trim() } else { "USB" }
    "MONITORAMENTO pela $via, leitura a cada $segundos s. Ctrl+C para parar."
    ""
    $anterior = $null; $primeira = $true; $semResposta = $false
    while ($true) {
        $hora = Get-Date -Format "HH:mm:ss"
        if (Test-FilaOcupada) {
            "$hora  impressao em andamento: leitura adiada."
        }
        else {
            $e = Get-EstadoEpson $ip
            if ($e.Falha) {
                if (-not $semResposta) {
                    "$hora  [ALERTA] A impressora parou de responder (desligada, cabo solto ou fora da rede)."
                    "          " + $e.Falha
                    try { [console]::Beep(880, 300); [console]::Beep(660, 300) } catch {}
                    $semResposta = $true
                }
                else { "$hora  ainda sem resposta." }
            }
            elseif ($semResposta) {
                $semResposta = $false
                "$hora  [OK] A impressora voltou a responder."
                if ($null -ne $e.Codigo) { "$hora  [ALERTA] Ela voltou em estado de erro:"; Get-ExplicacaoCodigo $e.Codigo }
                $anterior = $e.Codigo; $primeira = $false
            }
            elseif ($primeira -or $e.Codigo -ne $anterior) {
                if ($null -ne $e.Codigo) {
                    if ($primeira) { "$hora  [ALERTA] A impressora ja iniciou em estado de erro:" }
                    else { "$hora  [ALERTA] Novo erro detectado:" }
                    Get-ExplicacaoCodigo $e.Codigo
                    try { [console]::Beep(880, 300); [console]::Beep(660, 300) } catch {}
                }
                elseif ($null -ne $anterior) { "$hora  [OK] Erro 0x{0:X2} resolvido. Impressora sem erros." -f $anterior }
                else { "$hora  [OK] Primeira leitura: nenhum erro ativo (" + $e.Modelo + ", " + $e.Estado + ")." }
                $anterior = $e.Codigo; $primeira = $false
            }
            else { "$hora  sem mudanca (" + $(if ($null -ne $e.Codigo) { "ERRO 0x{0:X2}" -f $e.Codigo } else { "OK " + $e.Estado }) + ")" }
        }
        Start-Sleep -Seconds $segundos
    }
}

# ---- Relatorio da impressora (tinta, saude das pecas, paginas) ----------------------
# Somente leitura: --status + --info. Calcula nota de saude, vida estimada das
# almofadas e limpezas por 1.000 paginas, compara com o relatorio anterior da
# mesma impressora e salva em relatorios\ (TXT, HTML e historico.json).

$DiagRelatorios = Join-Path $DiagPasta "relatorios"

$NomesContador = @{
    "total_print_page_counter"            = "Paginas impressas (total)"
    "total_print_page_counter_duplex"     = "Paginas frente e verso"
    "total_print_pass_counter"            = "Passadas da cabeca de impressao"
    "manual_cleaning_counter"             = "Limpezas manuais"
    "timer_cleaning_counter"              = "Limpezas automaticas (por tempo)"
    "ink_replacement_cleaning_counter"    = "Limpezas por troca de tinta"
    "total_scan_counter"                  = "Digitalizacoes (scanner)"
    "total_scan_counter_adf"              = "Digitalizacoes pelo alimentador (ADF)"
    "maintenance_box_replacement_counter" = "Trocas da caixa de manutencao"
    "total_print_cd_r_counter"            = "Impressoes em CD/DVD"
}

function Get-NomeContador([string]$chave) {
    if ($NomesContador.ContainsKey($chave)) { return $NomesContador[$chave] }
    if ($chave -match '^ink_replacement_counter_(.+)$') { return "Trocas de tinta: " + ($Matches[1] -replace '_', ' ') }
    return ($chave -replace '_counter', '' -replace '_', ' ')
}

function Get-Barra([object]$pct, [int]$largura = 20) {
    if ($null -eq $pct) { return "[" + ("?" * $largura) + "]" }
    $v = [Math]::Max(0, [Math]::Min(100, [int]$pct))
    $cheio = [int][Math]::Round($v * $largura / 100)
    return "[" + ("#" * $cheio) + ("-" * ($largura - $cheio)) + "]"
}

function Get-DadosRelatorio([string]$ip) {
    $rede = Get-ArgsRede $ip
    $status = Invoke-EwrJson ($rede + @("--status"))
    $falha = Get-FalhaLeitura $status $(if ($ip) { "rede " + $ip.Trim() } else { "USB" })
    if ($falha) { throw $falha }
    $info = $null
    try { $info = Invoke-EwrJson ($rede + @("--info")) } catch {}
    $i = if ($info -and $info.data) { $info.data } else { $null }
    $r = ConvertTo-Relatorio $status.data $i $ip
    $rede = @()
    try {
        $lista = Invoke-EwrJson @("--list")
        foreach ($n in @($lista.data.network_printers)) {
            if ($n) { $rede += ("Epson na rede: " + $(if ($n.reported_model) { $n.reported_model } else { "Epson" }) + " no IP " + $n.address) }
        }
    } catch {}
    if ($rede.Count -eq 0) { $rede += "Nenhuma Epson respondeu na busca da rede." }
    $wifi = Get-WifiAtual
    if ($wifi) { $rede += ("Wi-Fi do PC: " + $wifi.Ssid + " (IP do PC " + $wifi.IpPc + ")") }
    $r | Add-Member -NotePropertyName Rede -NotePropertyValue $rede
    $r
}

# Junta status e info num objeto so (separado da leitura para poder testar sem impressora).
function ConvertTo-Relatorio($st, $inf, [string]$ip) {
    $p = $st.printer
    $tintas = @()
    if ($p -and $p.inks) { foreach ($t in $p.inks) { $tintas += [pscustomobject]@{ Cor = [string]$t.color; Nivel = $t.level; Estado = [string]$t.status } } }
    $almofadas = @()
    foreach ($a in @($st.pads)) { if ($a) { $almofadas += [pscustomobject]@{ Nome = [string]$a.name; Pct = $a.percent; Usado = $a.used; Max = $a.max } } }
    $contadores = [ordered]@{}
    if ($inf) { foreach ($c in @($inf.counters)) { if ($c -and $c.key) { $contadores[[string]$c.key] = $c.value } } }
    $fatais = @()
    if ($inf) { foreach ($f in @($inf.fatal_errors)) { if ($f -and $null -ne $f.code -and [int]$f.code -gt 0) { $fatais += [int]$f.code } } }
    [pscustomobject]@{
        Data       = Get-Date -Format "yyyy-MM-dd HH:mm"
        Modelo     = $(if ($st.model) { [string]$st.model } else { "nao reconhecido" })
        Serie      = $(if ($inf -and $inf.serial) { [string]$inf.serial } else { "" })
        Firmware   = $(if ($inf -and $inf.firmware) { [string]$inf.firmware } else { "" })
        Via        = $(if ($ip) { "Rede (IP " + $ip.Trim() + ")" } else { "Cabo USB" })
        Estado     = $(if ($p) { [string]$p.state } else { "" })
        ErroAtual  = $(if ($p -and $null -ne $p.error_code) { [int]$p.error_code } else { $null })
        Tintas     = $tintas
        Almofadas  = $almofadas
        Contadores = $contadores
        Fatais     = $fatais
        TemInfo    = [bool]$inf
    }
}

# Nota de 0 a 100 e os motivos de cada desconto.
function Get-SaudeRelatorio($r) {
    $nota = 100; $motivos = @()
    $maxPad = ($r.Almofadas | Where-Object { $null -ne $_.Pct } | Measure-Object -Property Pct -Maximum).Maximum
    if ($null -ne $maxPad) {
        if ($maxPad -ge 100)    { $nota -= 60; $motivos += "Almofada no limite ($maxPad%): a impressora trava com E-11 ate o reset/troca." }
        elseif ($maxPad -ge 90) { $nota -= 40; $motivos += "Almofada quase cheia ($maxPad%)." }
        elseif ($maxPad -ge 75) { $nota -= 20; $motivos += "Almofada acima de 75% ($maxPad%)." }
        elseif ($maxPad -ge 50) { $nota -= 10; $motivos += "Almofada acima da metade ($maxPad%)." }
    }
    $vazias = @($r.Tintas | Where-Object { $null -ne $_.Nivel -and [int]$_.Nivel -le 5 })
    $baixas = @($r.Tintas | Where-Object { $null -ne $_.Nivel -and [int]$_.Nivel -gt 5 -and [int]$_.Nivel -le 15 })
    if ($vazias.Count -gt 0) { $nota -= 15; $motivos += "Tinta acabando: " + (($vazias | ForEach-Object { $_.Cor }) -join ", ") + "." }
    elseif ($baixas.Count -gt 0) { $nota -= 5; $motivos += "Tinta baixa: " + (($baixas | ForEach-Object { $_.Cor }) -join ", ") + "." }
    if ($null -ne $r.ErroAtual) { $nota -= 30; $motivos += ("Erro ativo agora (0x{0:X2})." -f $r.ErroAtual) }
    if ($r.Fatais.Count -gt 0) { $nota -= [Math]::Min(20, 5 * $r.Fatais.Count); $motivos += "$($r.Fatais.Count) erro(s) fatal(is) no historico." }
    $nota = [Math]::Max(0, $nota)
    $classe = if ($nota -ge 80) { "BOA" } elseif ($nota -ge 50) { "ATENCAO" } else { "MANUTENCAO URGENTE" }
    [pscustomobject]@{ Nota = $nota; Classe = $classe; Motivos = $motivos; MaxPad = $maxPad }
}

function Get-ValorContador($r, [string]$chave) {
    if ($r.Contadores.Contains($chave)) { return [double]$r.Contadores[$chave] }
    return $null
}

function Get-HistoricoRelatorios {
    $arq = Join-Path $DiagRelatorios "historico.json"
    if (-not (Test-Path $arq)) { return @() }
    try { return @(Get-Content $arq -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return @() }
}

function Get-ChaveImpressora($r) { if ($r.Serie) { $r.Serie } else { $r.Modelo } }

function Get-UltimoRelatorio($r) {
    $chave = Get-ChaveImpressora $r
    @(Get-HistoricoRelatorios | Where-Object { $_.chave -eq $chave }) | Select-Object -Last 1
}

# Linhas do relatorio (texto ASCII). $ant = ultimo resumo salvo da mesma impressora.
function Format-Relatorio($r, $ant) {
    $s = Get-SaudeRelatorio $r
    $paginas = Get-ValorContador $r "total_print_page_counter"
    "=================================================================="
    " FIX-PRINTER // RELATORIO COMPLETO (somente leitura, nenhum teste executado)"
    "=================================================================="
    " Data:      " + $r.Data
    " Modelo:    " + $r.Modelo
    if ($r.Serie)    { " Serie:     " + $r.Serie }
    if ($r.Firmware) { " Firmware:  " + $r.Firmware }
    " Conexao:   " + $r.Via
    if ($r.Estado)   { " Estado:    " + $r.Estado }
    ""
    "-- SAUDE GERAL ---------------------------------------------------"
    " Nota: {0}/100  {1}  {2}" -f $s.Nota, (Get-Barra $s.Nota), $s.Classe
    if ($s.Motivos.Count -eq 0) { "  Nenhum problema encontrado." } else { foreach ($m in $s.Motivos) { "  - $m" } }
    ""
    "-- NIVEL DE TINTA ------------------------------------------------"
    if ($r.Tintas.Count -eq 0) { "  O modelo nao informou os niveis." }
    foreach ($t in $r.Tintas) {
        $n = if ($null -ne $t.Nivel) { "$($t.Nivel)%" } else { "?" }
        "  {0,-14} {1} {2,5}  {3}" -f $t.Cor, (Get-Barra $t.Nivel), $n, $t.Estado
    }
    ""
    "-- SAUDE DAS PECAS -----------------------------------------------"
    "  Almofadas de tinta residual:"
    if ($r.Almofadas.Count -eq 0) { "    O banco do EWR nao tem as almofadas deste modelo." }
    foreach ($a in $r.Almofadas) {
        $pct = if ($null -ne $a.Pct) { "$($a.Pct)%" } else { "?" }
        "    {0,-20} {1} {2,5}  ({3} de {4})" -f $a.Nome, (Get-Barra $a.Pct), $pct, $a.Usado, $a.Max
    }
    if ($null -ne $s.MaxPad -and $s.MaxPad -gt 0 -and $paginas -gt 0) {
        if ($s.MaxPad -ge 100) { "    Vida restante: esgotada. Troque ou esvazie a almofada e faca o reset." }
        else {
            $resta = [Math]::Round($paginas * (100 - $s.MaxPad) / $s.MaxPad)
            "    Vida restante estimada: cerca de $resta paginas (pelo ritmo de uso ate hoje; e uma estimativa)."
        }
    }
    "  Erro atual: " + $(if ($null -ne $r.ErroAtual) { "0x{0:X2}" -f $r.ErroAtual } else { "nenhum" })
    if ($null -ne $r.ErroAtual) { Get-ExplicacaoCodigo $r.ErroAtual | ForEach-Object { "    $_" } }
    "  Erros fatais no historico: " + $(if (-not $r.TemInfo) { "nao foi possivel ler" } elseif ($r.Fatais.Count -eq 0) { "nenhum" } else { ($r.Fatais | ForEach-Object { "0x{0:X2}" -f $_ }) -join ", " })
    foreach ($cod in @($r.Fatais | Select-Object -Unique)) {
        $achados = @(Find-ErroEpson ("0x{0:X2}" -f $cod) @("fatal"))
        if ($achados.Count -gt 0) { foreach ($e in $achados) { Format-ErroEpson $e | ForEach-Object { "    $_" } } }
        else { "    0x{0:X2}: nao esta no catalogo." -f $cod }
    }
    ""
    "-- PAGINAS E CONTADORES ------------------------------------------"
    if ($r.Contadores.Count -eq 0) { "  Este modelo nao tem contadores no banco do EWR (ou a leitura falhou)." }
    foreach ($k in $r.Contadores.Keys) { "  {0,-42} {1,10}" -f (Get-NomeContador $k), $r.Contadores[$k] }
    $limpezas = 0; $temLimpeza = $false
    foreach ($k in @("manual_cleaning_counter", "timer_cleaning_counter")) { $v = Get-ValorContador $r $k; if ($null -ne $v) { $limpezas += $v; $temLimpeza = $true } }
    if ($temLimpeza -and $paginas -gt 0) {
        $taxa = [Math]::Round($limpezas * 1000 / $paginas, 1)
        "  Limpezas por 1.000 paginas: $taxa" + $(if ($taxa -gt 20) { "  (alto: verifique bicos entupidos ou a qualidade da tinta)" } else { "" })
    }
    ""
    "-- RECURSOS DE MANUTENCAO DO MODELO (banco do EWR, nada executado) "
    $rec = $null
    try { if ($r.Modelo -ne "nao reconhecido") { $rec = Get-RecursosModelo $r.Modelo } } catch {}
    if (-not $rec -or -not $rec.Conhecido) { "  Modelo fora do banco do EWR: sem informacao de limpezas." }
    else {
        "  Verificacao de jatos (padrao de bicos): " + $(if ($rec.Jatos) { "sim" } else { "nao" })
        "  Limpeza normal da cabeca:              " + $(if ($rec.Normal) { "sim" } else { "nao" })
        "  Limpeza intensa:                        " + $(if ($rec.Intensa) { "sim" } else { "nao" })
        "  Carga de tinta:                         " + $(if ($rec.Carga) { "sim" } else { "nao" })
        "  Reset das almofadas:                    " + $(if ($r.Almofadas.Count -gt 0) { "sim (" + $r.Almofadas.Count + " contador(es))" } else { "nao mapeado" })
    }
    ""
    "-- REDE ----------------------------------------------------------"
    if ($r.Via -like "Rede*") { "  A impressora esta conectada na rede: " + $r.Via }
    else { "  Lida pelo cabo USB." }
    if ($r.Rede) { foreach ($l in $r.Rede) { "  $l" } }
    ""
    "-- COMPARACAO COM O ULTIMO RELATORIO -----------------------------"
    if (-not $ant) { "  Primeiro relatorio desta impressora." }
    else {
        "  Anterior: " + $ant.data
        if ($null -ne $paginas -and $null -ne $ant.paginas) { "  Paginas: {0:+#;-#;0} desde o anterior" -f ($paginas - [double]$ant.paginas) }
        if ($null -ne $s.MaxPad -and $null -ne $ant.almofada) { "  Almofada: {0}% -> {1}%" -f $ant.almofada, $s.MaxPad }
        "  Nota de saude: {0} -> {1}" -f $ant.nota, $s.Nota
    }
}

# Salva TXT + HTML e acrescenta o resumo ao historico. Devolve o caminho do HTML.
function Save-Relatorio($r, [string[]]$linhas) {
    if (-not (Test-Path $DiagRelatorios)) { New-Item -ItemType Directory -Path $DiagRelatorios | Out-Null }
    $s = Get-SaudeRelatorio $r
    $base = "relatorio_" + (($r.Modelo -replace '[^A-Za-z0-9_-]', '_')) + "_" + (Get-Date -Format "yyyyMMdd_HHmmss")
    $txt = Join-Path $DiagRelatorios ($base + ".txt")
    $html = Join-Path $DiagRelatorios ($base + ".html")
    $linhas | Set-Content -Path $txt -Encoding UTF8
    $cor = if ($s.Nota -ge 80) { "#39ff14" } elseif ($s.Nota -ge 50) { "#fcee0a" } else { "#ff2d4b" }
    $corpo = [System.Net.WebUtility]::HtmlEncode(($linhas -join "`n"))
    @"
<!DOCTYPE html><html lang="pt-br"><head><meta charset="utf-8"><title>Relatorio $($r.Modelo)</title>
<style>body{background:#060608;color:#cfd6df;font-family:Consolas,monospace;padding:24px}
.box{border:1px solid #73101d;box-shadow:0 0 14px #b81428;padding:18px;max-width:900px}
h1{color:#d6243c;letter-spacing:3px;margin:0 0 6px}.nota{font-size:28px;color:$cor}
pre{white-space:pre-wrap;font-size:13px}</style></head><body><div class="box">
<h1>FIX-PRINTER // RELATORIO</h1><div class="nota">SAUDE $($s.Nota)/100 - $($s.Classe)</div>
<pre>$corpo</pre></div></body></html>
"@ | Set-Content -Path $html -Encoding UTF8
    $hist = @(Get-HistoricoRelatorios)
    $hist += [pscustomobject]@{
        chave = Get-ChaveImpressora $r; data = $r.Data; modelo = $r.Modelo
        paginas = Get-ValorContador $r "total_print_page_counter"; almofada = $s.MaxPad; nota = $s.Nota
    }
    ConvertTo-Json -InputObject $hist -Depth 3 | Set-Content -Path (Join-Path $DiagRelatorios "historico.json") -Encoding UTF8
    return $html
}

# Le, mostra, salva. $abrir = abre o HTML no navegador.
function Invoke-RelatorioEpson([string]$ip, [bool]$abrir = $false) {
    $r = Get-DadosRelatorio $ip
    $linhas = @(Format-Relatorio $r (Get-UltimoRelatorio $r))
    $linhas
    $html = Save-Relatorio $r $linhas
    ""
    "Relatorio salvo em: $html (e .txt na mesma pasta)"
    if ($abrir) { Start-Process $html }
}

# ---- QR code da impressora (abre no navegador com o tema da corporacao) ------------------
# Base: tela de pareamento sem fio do CYBER-DECK. O QR leva "http://IP/": o app FIX-PRINTER
# (opcao 2.Q) le o IP e conecta pela rede; a camera comum abre a pagina da impressora.

$DiagQrModelo = Join-Path $DiagPasta "qr-impressora.html"
$DiagQrLib    = Join-Path $DiagPasta "qrcode.min.js"

function Get-CorpAtiva {
    # Modo sem tematica (arquivo modo-neutro.txt ao lado do programa): pagina neutra.
    if (Test-Path (Join-Path $DiagPasta "modo-neutro.txt")) { return "neutro" }
    $arq = Join-Path $env:TEMP "cyberdeck_active_theme.txt"
    try {
        $v = (Get-Content $arq -ErrorAction Stop | Select-Object -First 1).Trim().ToLower()
        if ($v -in @("arasaka", "trauma", "militech", "kangtao", "netwatch", "afterlife")) { return $v }
    } catch {}
    return "arasaka"
}

function Test-Ipv4([string]$ip) {
    return $ip -match '^((25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(25[0-5]|2[0-4]\d|1?\d?\d)$'
}

# Epson que respondem na rede: lista de objetos { Ip; Modelo }. Vazia sem o EWR.
function Get-ListaRedeEpson {
    $saida = @()
    try {
        $lista = Invoke-EwrJson @("--list")
        foreach ($n in @($lista.data.network_printers)) {
            if ($n -and $n.address) { $saida += [pscustomobject]@{ Ip = [string]$n.address; Modelo = $(if ($n.reported_model) { [string]$n.reported_model } else { "Epson" }) } }
        }
    } catch {}
    return $saida
}

# Gera a pagina e abre no navegador padrao. Devolve o caminho do HTML.
function New-QrImpressora([string]$ip, [string]$modelo = "") {
    $ip = $ip.Trim()
    if (-not (Test-Ipv4 $ip)) { throw "IP invalido: '$ip'. Exemplo: 192.168.0.15" }
    if (-not (Test-Path $DiagQrModelo) -or -not (Test-Path $DiagQrLib)) {
        throw "Faltam qr-impressora.html e qrcode.min.js na pasta do FIX-PRINTER."
    }
    if (-not $modelo) { $modelo = "Epson" }
    $corp = Get-CorpAtiva
    $meta = @{
        "arasaka"  = @("ARASAKA CORP // CONTROLE DE PERIFERICOS",   'Goro Takemura: "Um so ponto de acesso. Escaneie e assuma o comando."')
        "trauma"   = @("TRAUMA TEAM INTL // TELEMETRIA REMOTA",     'Paramedico TT: "Paciente estavel na rede. Monitore de onde estiver."')
        "militech" = @("MILITECH ARMAMENTS // LINK TATICO",          'Operador Militech: "Alvo marcado. Controle remoto autorizado."')
        "kangtao"  = @("KANG TAO SMART-TECH // SMART-LINK",          'Engenheira Kang Tao: "Matriz pronta. A camera faz o resto."')
        "netwatch" = @("NETWATCH BLACKWALL // CANAL MONITORADO",     'Agente Netwatch: "Canal limpo, sem IA rogue. Pode escanear."')
        "afterlife"= @("AFTERLIFE EDGERUNNERS // CANAL DO SUBMUNDO", 'Rogue: "Escaneia, choom. Do celular voce cuida dessa maquina."')
        "neutro"   = @("FIX-PRINTER // CONTROLE DA IMPRESSORA",      'Escaneie o QR code para abrir o controle da impressora no celular.')
    }
    $wifi = Get-WifiAtual
    $html = [System.IO.File]::ReadAllText($DiagQrModelo, [System.Text.Encoding]::UTF8)
    $enc = { param($t) [System.Net.WebUtility]::HtmlEncode([string]$t) }
    $html = $html.Replace("{{CORP}}", $corp).
        Replace("{{BRAND}}", (& $enc $meta[$corp][0])).
        Replace("{{QUOTE}}", (& $enc $meta[$corp][1])).
        Replace("{{MODEL}}", (& $enc $modelo)).
        Replace("{{IP}}", $ip).
        Replace("{{WIFI}}", $(if ($wifi) { " (rede <span class=""highlight"">" + (& $enc $wifi.Ssid) + "</span>)" } else { "" })).
        Replace("{{DATE}}", (Get-Date -Format "dd/MM/yyyy HH:mm")).
        Replace("{{PAYLOAD}}", "http://$ip/").
        Replace("{{QRLIB}}", [System.IO.File]::ReadAllText($DiagQrLib, [System.Text.Encoding]::UTF8))
    $saida = Join-Path $env:TEMP "fixprinter_qr.html"
    [System.IO.File]::WriteAllText($saida, $html, (New-Object System.Text.UTF8Encoding($true)))
    Start-Process $saida
    return $saida
}

# Versao de linha de comando (.bat): busca na rede, deixa escolher ou digitar o IP.
function Invoke-QrImpressora([string]$ip) {
    $modelo = ""
    if (-not $ip) {
        "Buscando impressoras Epson na rede (cerca de 2 s)..."
        $lista = @(Get-ListaRedeEpson)
        if ($lista.Count -gt 0) {
            for ($i = 0; $i -lt $lista.Count; $i++) { "  [{0}] {1}  ->  IP {2}" -f ($i + 1), $lista[$i].Modelo, $lista[$i].Ip }
            "  [D] Digitar o IP"
            $esc = Read-Host "Escolha"
            if ($esc -match '^\d+$' -and [int]$esc -ge 1 -and [int]$esc -le $lista.Count) {
                $ip = $lista[[int]$esc - 1].Ip; $modelo = $lista[[int]$esc - 1].Modelo
            }
        }
        else { "Nenhuma Epson respondeu na busca (ou o motor EWR nao esta instalado)." }
        if (-not $ip) { $ip = Read-Host "IP da impressora (ex.: 192.168.0.15)" }
    }
    if (-not $ip) { "Cancelado."; return }
    $arq = New-QrImpressora $ip $modelo
    "[OK] QR gerado para $ip com o tema " + (Get-CorpAtiva).ToUpper() + "."
    "Abrindo no navegador: $arq"
    "No celular: FIX-PRINTER > 2.Q e aponte para a tela. Ou use IMPRIMIR ETIQUETA."
}

# Aguarda a impressora responder (ligada ou reconectada). Na primeira resposta mostra o
# diagnostico completo: erro atual com onde/causa/solucao e o historico de erros fatais.
# Depois segue monitorando. Ctrl+C para sair.
function Invoke-AguardarLigar([string]$ip, [int]$segundos = 2) {
    if ($segundos -lt 1) { $segundos = 1 }
    $via = if ($ip) { "rede " + $ip.Trim() } else { "USB" }
    "AGUARDANDO A IMPRESSORA pela $via (verificando a cada $segundos s). Ligue a impressora agora."
    "Assim que ela responder, o diagnostico completo aparece aqui. Ctrl+C para cancelar."
    ""
    $tentativas = 0
    while ($true) {
        $e = Get-EstadoEpson $ip
        if (-not $e.Falha) { break }
        $tentativas++
        if ($tentativas % 15 -eq 1) { (Get-Date -Format "HH:mm:ss") + "  ainda sem resposta..." }
        Start-Sleep -Seconds $segundos
    }
    ""
    (Get-Date -Format "HH:mm:ss") + "  [LIGOU] A impressora respondeu. Diagnostico:"
    ""
    Get-DiagnosticoEpson $ip
    ""
    Invoke-MonitorEpson $ip 20
}

# ---- Linha de comando (usada pelo .bat) ----------------------------------------------

if ($Acao) {
    try {
        switch ($Acao.ToLower()) {
            "recursos" {
                $rec = Get-RecursosImpressora $Ip
                "MODELO=" + $(if ($rec.Conhecido) { $rec.Modelo } else { "" })
                "JATOS="   + [int]$rec.Jatos
                "NORMAL="  + [int]$rec.Normal
                "INTENSA=" + [int]$rec.Intensa
                "CARGA="   + [int]$rec.Carga
                if ($rec.Erro) { "ERRO=" + $rec.Erro }
            }
            "diagnostico" { Get-DiagnosticoEpson $Ip }
            "consultar"   { Get-ConsultaErro $Codigo }
            "luzes"       { Get-LuzesPainel }
            "rede"        { Get-RedeImpressoras }
            "senhawifi"   { Get-SenhaWifi }
            "qrcode"      { Invoke-QrImpressora $Ip }
            "relatorio"   { Invoke-RelatorioEpson $Ip $true }
            "monitor"     { Invoke-MonitorEpson $Ip $Intervalo }
            "ligar"       { Invoke-AguardarLigar $Ip }
            "estado" {
                $e = Get-EstadoEpson $Ip
                "FALHA="  + [string]$e.Falha
                "ERRO="   + $(if ($null -ne $e.Codigo) { [string]$e.Codigo } else { "" })
                "ESTADO=" + $e.Estado
                "MODELO=" + $e.Modelo
            }
            default       { "Acao desconhecida: $Acao (use recursos, diagnostico, consultar, luzes, rede, relatorio, qrcode, senhawifi, estado, monitor ou ligar)"; exit 2 }
        }
    }
    catch {
        if ($Acao.ToLower() -eq "recursos") { "MODELO="; "ERRO=" + $_.Exception.Message }
        else { "[ERRO] " + $_.Exception.Message }
        exit 1
    }
}
