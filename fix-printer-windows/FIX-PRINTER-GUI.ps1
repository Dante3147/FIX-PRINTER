# ============================================================================
# FIX-PRINTER v2.0 (GUI). Tema cyberpunk ou SEM TEMATICA (arquivo modo-neutro.txt).
# Interface grafica (WinForms) com o mesmo menu numerado do FIX-PRINTER.bat.
# Visual no padrao do CYBER-DECK: HUD com cantos de mira, scanlines, paleta
# de faccoes corporativas e falas de Cyberpunk 2077 / Edgerunners.
# Execute com: Iniciar_FIX-PRINTER_GUI.bat (ou powershell -ExecutionPolicy Bypass -File FIX-PRINTER-GUI.ps1)
# ============================================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$PastaBase  = Split-Path -Parent $MyInvocation.MyCommand.Path
$EwrExe     = Join-Path $PastaBase "EWR\ewr.exe"

# Diagnostico Epson (recursos do modelo e catalogo de erros), o mesmo usado pelo .bat
$DiagScript = Join-Path $PastaBase "FIX-PRINTER-DIAG.ps1"
$temDiag    = Test-Path $DiagScript
if ($temDiag) { . $DiagScript }
$EwrInstScript = Join-Path $PastaBase "FIX-PRINTER-EWR.ps1"
$temEwrInst    = Test-Path $EwrInstScript
if ($temEwrInst) { . $EwrInstScript }
$TemaArq    = Join-Path $env:TEMP "cyberdeck_active_theme.txt"
$FlagNeutro = Join-Path $PastaBase "modo-neutro.txt"

function Cor([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

# Texto conforme o tema: o cyberpunk (primeiro) ou o neutro (segundo).
function Get-Rotulo([string]$tematico, [string]$neutro) {
    if ($script:TemaChave -eq "neutro") { return $neutro } else { return $tematico }
}

# ---- Faccoes (mesma paleta do HUD do CYBER-DECK) -----------------------------
$Temas = [ordered]@{
    arasaka   = @{ Nome = "ARASAKA CORP";          Titulo = "ARASAKA CORPORATION // DIVISAO DE IMPRESSAO";     Frase = "Saburo: A ordem nasce do controle. Cada pagina sai alinhada.";
                   Pri = "#b81428"; PriLuz = "#d6243c"; Sec = "#dcdcdc"; Fundo = "#060608"; Painel = "#0d0d12"; Borda = "#73101d"; Badge = "#1a080c" }
    militech  = @{ Nome = "MILITECH";              Titulo = "MILITECH INTERNATIONAL ARMAMENTS // NUSA";        Frase = "Solomon Reed: Eficiencia balistica aplicada ao cabecote. Sem falhas.";
                   Pri = "#d4c208"; PriLuz = "#fcee0a"; Sec = "#dcdcdc"; Fundo = "#080805"; Painel = "#14130b"; Borda = "#696005"; Badge = "#201e05" }
    kangtao   = @{ Nome = "KANG TAO";              Titulo = "KANG TAO // DIVISAO SMART-TECH";                  Frase = "Takemura: Precisao cirurgica. Nenhum jato entupido escapa.";
                   Pri = "#00b4cc"; PriLuz = "#00f0ff"; Sec = "#00ffaa"; Fundo = "#020a0e"; Painel = "#04141c"; Borda = "#035361"; Badge = "#021f2b" }
    netwatch  = @{ Nome = "NETWATCH / BLACKWALL";  Titulo = "NETWATCH // BARREIRA BLACKWALL";                  Frase = "Alt Cunningham: Spooler isolado. Nenhum trabalho fantasma passa.";
                   Pri = "#c90064"; PriLuz = "#ff007f"; Sec = "#b537ff"; Fundo = "#08000b"; Painel = "#13001b"; Borda = "#660033"; Badge = "#22002d" }
    afterlife = @{ Nome = "AFTERLIFE / MERC";      Titulo = "AFTERLIFE // EDGERUNNERS OS (2076-2078)";         Frase = "Rogue e David: Sem finais felizes em Night City... mas a impressora volta.";
                   Pri = "#ccb800"; PriLuz = "#ffe600"; Sec = "#00ffcc"; Fundo = "#08090c"; Painel = "#10121a"; Borda = "#635a02"; Badge = "#211d04" }
    trauma    = @{ Nome = "TRAUMA TEAM";           Titulo = "TRAUMA TEAM INTERNATIONAL // PLANO PLATINA";      Frase = "Viktor: Sinais vitais da impressora estaveis. Extracao em 3 min.";
                   Pri = "#00bf66"; PriLuz = "#00ff88"; Sec = "#ffffff"; Fundo = "#020b06"; Painel = "#06160e"; Borda = "#055e34"; Badge = "#032012" }
    # Sem tematica: sem personagens, falas nem o visual cyberpunk. Ativado por modo-neutro.txt.
    neutro    = @{ Nome = "SEM TEMATICA";          Titulo = "CONSOLE DE REPARO // SEM TEMATICA";               Frase = "Reparo e diagnostico de impressoras Epson.";
                   Pri = "#9aa0a6"; PriLuz = "#c4c8cc"; Sec = "#dcdcdc"; Fundo = "#0b0d0f"; Painel = "#121518"; Borda = "#3a3f45"; Badge = "#181b1f" }
}

# Cores fixas de estado (neon do CYBER-DECK)
$CorVerde    = Cor "#39ff14"   # OK
$CorCiano    = Cor "#00d4ff"   # informacao / saida
$CorAmarelo  = Cor "#ff8c00"   # aviso
$CorVermelho = Cor "#ff2d78"   # erro / perigo
$CorMagenta  = Cor "#e040fb"   # falas
$CorTexto    = Cor "#cfd6df"   # texto comum do HUD
$CorApagado  = Cor "#88929b"   # texto secundario

# ---- Fontes (usa as do HUD se estiverem instaladas) ---------------------------
$fontesInstaladas = (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }
$FamMono   = if ($fontesInstaladas -contains "Share Tech Mono") { "Share Tech Mono" } else { "Consolas" }
$FamTitulo = if ($fontesInstaladas -contains "Rajdhani") { "Rajdhani" } elseif ($fontesInstaladas -contains "Bahnschrift") { "Bahnschrift" } else { "Segoe UI" }
$FonteTexto   = New-Object System.Drawing.Font($FamMono, 10)
$FontePequena = New-Object System.Drawing.Font($FamMono, 8.5)
$FonteSecao   = New-Object System.Drawing.Font($FamMono, 9, [System.Drawing.FontStyle]::Bold)
$FonteTitulo  = New-Object System.Drawing.Font($FamTitulo, 26, [System.Drawing.FontStyle]::Bold)
$FonteFrase   = New-Object System.Drawing.Font($FamMono, 9, [System.Drawing.FontStyle]::Italic)

# Falas sorteadas a cada modulo (como o Show-BootBanner do CYBER-DECK)
$Falas = @(
    "[CAPRI // Edgerunners 2]: `"Spooler sincronizado. Todos os sensores da impressora online.`"",
    "[SONGBIRD // CP2077]: `"Conexao com a impressora estabelecida. Blackwall estavel.`"",
    "[JOHNNY SILVERHAND // CP2077]: `"Acorda, Samurai. Temos uma impressora pra domar.`"",
    "[DAVID MARTINEZ // Edgerunners]: `"Sandevistan ligado. Essa fila vai andar rapido.`"",
    "[LUCY // Edgerunners]: `"Acesso root confirmado. Nenhum ICE entre voce e o cabecote.`"",
    "[VIKTOR VEKTOR // CP2077]: `"Tudo pronto na bancada. Vamos cuidar desse cromo.`"",
    "[MISTY OLSZEWSKI // CP2077]: `"Cada impressora tem uma historia. Vamos ouvir a dela.`"",
    "[D // Snake Nation - Edgerunners 2]: `"Operacao fora do radar. Manda o comando.`""
)

# Tema inicial: o ultimo usado no CYBER-DECK / FIX-PRINTER, ou Afterlife
$script:TemaChave = "afterlife"
if (Test-Path $FlagNeutro) { $script:TemaChave = "neutro" }
elseif (Test-Path $TemaArq) {
    try {
        $salvo = (Get-Content $TemaArq -TotalCount 1 -ErrorAction Stop).Trim().ToLower()
        if ($Temas.Contains($salvo)) { $script:TemaChave = $salvo }
    } catch {}
}

function Get-Tema {
    $t = $Temas[$script:TemaChave]
    return @{
        Nome = $t.Nome; Titulo = $t.Titulo; Frase = $t.Frase
        Pri = Cor $t.Pri; PriLuz = Cor $t.PriLuz; Sec = Cor $t.Sec
        Fundo = Cor $t.Fundo; Painel = Cor $t.Painel; Borda = Cor $t.Borda; Badge = Cor $t.Badge
    }
}
$script:T = Get-Tema

function Test-Admin {
    $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
    $papel = New-Object Security.Principal.WindowsPrincipal($identidade)
    return $papel.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Write-Log([string]$texto, [System.Drawing.Color]$cor = $CorVerde) {
    $caixaLog.SelectionStart  = $caixaLog.TextLength
    $caixaLog.SelectionLength = 0
    $caixaLog.SelectionColor  = $cor
    $caixaLog.AppendText($texto + [Environment]::NewLine)
    $caixaLog.ScrollToCaret()
}

# Cabecalho de modulo no terminal: linha, titulo na cor da faccao e uma fala
function Write-Cabecalho([string]$titulo) {
    $hora = (Get-Date).ToString("HH:mm:ss")
    Write-Log "" $CorTexto
    Write-Log ("=" * 64) $script:T.Borda
    Write-Log "[$hora] $titulo // FIX-PRINTER ENGINE" $script:T.PriLuz
    if ($script:TemaChave -ne "neutro") { Write-Log ("  " + (Get-Random -InputObject $Falas)) $CorApagado }
    Write-Log ("=" * 64) $script:T.Borda
}

function Invoke-Acao([scriptblock]$acao, [bool]$precisaAdmin = $false) {
    if ($precisaAdmin -and -not (Test-Admin)) {
        Write-Log (Get-Rotulo "[ERRO DE ICE] ACESSO NEGADO PELA NETWATCH" "[ERRO] ACESSO NEGADO") $CorVermelho
        Write-Log "  [SOLOMON REED // FIA]: `"Sem credencial de Administrador voce nao passa nem da recepcao.`"" $CorTexto
        Write-Log "  Feche e abra com 'Executar como administrador'." $CorAmarelo
        return
    }
    try {
        $saida = & $acao | Out-String
        if ($saida.Trim()) { Write-Log $saida.TrimEnd() $CorCiano }
    }
    catch {
        Write-Log ((Get-Rotulo "[ERRO DE ICE]" "[ERRO]") + " " + $_.Exception.Message) $CorVermelho
    }
}

# Opcoes Windows ----------------------------------------------------------------
function Get-ListarImpressoras {
    Get-Printer | Format-Table Name, DriverName, PortName, PrinterStatus -AutoSize | Out-String -Width 200
}

function Get-ImpressoraPadrao {
    Get-CimInstance Win32_Printer -Filter 'Default=true' | Select-Object Name, PortName, PrinterStatus | Format-List
}

function Get-DriversImpressora {
    Get-PrinterDriver | Format-Table Name, MajorVersion, Manufacturer -AutoSize | Out-String -Width 200
}

function Restart-SpoolerServico {
    Restart-Service -Name Spooler -Force
    "[OK] Servico de impressao reiniciado."
}

function Clear-FilaImpressao {
    Stop-Service -Name Spooler -Force
    Remove-Item -Path "$env:SystemRoot\System32\spool\PRINTERS\*" -Force -ErrorAction SilentlyContinue
    Start-Service -Name Spooler
    "[OK] Fila limpa. Documentos pendentes foram removidos."
}

function Open-JanelaFila {
    $padrao = (Get-CimInstance Win32_Printer -Filter 'Default=true').Name
    if (-not $padrao) { throw "Nenhuma impressora padrao encontrada." }
    Get-PrintJob -PrinterName $padrao | Format-Table Id, DocumentName, UserName, JobStatus -AutoSize | Out-String -Width 200
    Start-Process -FilePath "rundll32.exe" -ArgumentList "printui.dll,PrintUIEntry /o /n `"$padrao`""
    "[OK] Janela da fila aberta: $padrao"
}

function Send-PaginaTeste {
    $padrao = (Get-CimInstance Win32_Printer -Filter 'Default=true').Name
    if (-not $padrao) { throw "Nenhuma impressora padrao encontrada." }
    Start-Process -FilePath "rundll32.exe" -ArgumentList "printui.dll,PrintUIEntry /k /n `"$padrao`"" -Wait
    "[OK] Pagina de teste enviada para: $padrao"
}

function Open-PainelImpressoras {
    Start-Process "ms-settings:printers"
    "[OK] Painel de impressoras aberto."
}

# Opcoes Epson (motor EWR) ---------------------------------------------------------
# Leitura (--list, --status): a saida volta para o log.
# Escrita (limpezas e reset): abre a janela do ewr.exe, onde as confirmacoes sao respondidas por voce.
function Test-EwrInstalado {
    if (-not (Test-Path $EwrExe)) {
        throw "Motor EWR nao encontrado em: $EwrExe`r`nBaixe o EWR em https://github.com/RxNaison/Epson-Waste-Reset/releases e extraia ewr.exe + database.json na pasta EWR."
    }
}

function Get-EpsonUsb {
    Test-EwrInstalado
    & $EwrExe --list 2>&1
}

function Get-EpsonStatus {
    Test-EwrInstalado
    & $EwrExe --status 2>&1
}

function Start-EpsonJanela([string[]]$argumentos, [string]$titulo) {
    Test-EwrInstalado
    $pasta = Split-Path -Parent $EwrExe
    Start-Process -FilePath $EwrExe -ArgumentList $argumentos -WorkingDirectory $pasta
    "[OK] $titulo aberto na janela do EWR. Siga as perguntas la."
}

function Read-IpRede {
    # Pergunta o IP da impressora na rede. Vazio = usar o cabo USB.
    Add-Type -AssemblyName Microsoft.VisualBasic
    $texto = "IP da impressora na rede Wi-Fi (ex.: 192.168.1.100).`r`nDeixe vazio para usar o cabo USB."
    return [Microsoft.VisualBasic.Interaction]::InputBox($texto, "FIX-PRINTER // REDE", "").Trim()
}

function Test-DiagInstalado {
    if (-not $temDiag) {
        throw "FIX-PRINTER-DIAG.ps1 nao encontrado em: $DiagScript`r`nMantenha FIX-PRINTER-DIAG.ps1 e epson-errors.json na mesma pasta deste arquivo."
    }
}

# Janela com um botao por opcao. Devolve o nome escolhido ou $null.
function Show-MenuOpcoes([string]$titulo, $opcoes) {
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text            = "FIX-PRINTER // MANUTENCAO"
    $dlg.StartPosition   = "CenterParent"
    $dlg.FormBorderStyle = "FixedDialog"
    $dlg.MaximizeBox     = $false
    $dlg.MinimizeBox     = $false
    $dlg.BackColor       = $script:T.Fundo
    $dlg.ForeColor       = $CorTexto

    $rotulo = New-Object System.Windows.Forms.Label
    $rotulo.Text      = $titulo
    $rotulo.AutoSize  = $true
    $rotulo.ForeColor = $script:T.PriLuz
    $rotulo.Location  = New-Object System.Drawing.Point(14, 12)
    $dlg.Controls.Add($rotulo)

    $script:EscolhaMenu = $null
    $yDlg = 40
    foreach ($nome in @($opcoes.Keys) + @("Cancelar")) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text      = $nome
        $b.Tag       = $nome
        $b.FlatStyle = "Flat"
        $b.TextAlign = "MiddleLeft"
        $b.ForeColor = if ($nome -eq "Cancelar") { $CorApagado } else { $script:T.PriLuz }
        $b.BackColor = $script:T.Painel
        $b.FlatAppearance.BorderColor = $script:T.Borda
        $b.Location  = New-Object System.Drawing.Point(14, $yDlg)
        $b.Size      = New-Object System.Drawing.Size(320, 28)
        $b.Add_Click({
            if ($this.Tag -ne "Cancelar") { $script:EscolhaMenu = $this.Tag }
            $this.FindForm().Close()
        })
        $dlg.Controls.Add($b)
        $yDlg += 34
    }
    $dlg.ClientSize = New-Object System.Drawing.Size(348, ($yDlg + 8))
    [void]$dlg.ShowDialog($form)
    $dlg.Dispose()
    return $script:EscolhaMenu
}

# [10] Detecta o modelo e oferece so as limpezas que ele tem no banco do EWR.
function Start-ManutencaoCabeca {
    Test-EwrInstalado
    Test-DiagInstalado
    $ipManut = Read-IpRede
    Write-Log "Lendo o modelo da impressora..." $CorApagado
    [System.Windows.Forms.Application]::DoEvents()
    $rec = Get-RecursosImpressora $ipManut
    if (-not $rec.Conhecido) {
        "Modelo nao reconhecido pelo banco do EWR: opcoes de limpeza ocultas."
        if ($rec.Erro) { "Motivo: " + $rec.Erro }
        return
    }
    $opcoes = [ordered]@{}
    if ($rec.Jatos)   { $opcoes["Verificacao de jatos (padrao de bicos)"] = @("--nozzle-check") }
    if ($rec.Normal)  { $opcoes["Limpeza normal da cabeca"]               = @("--head-clean", "normal") }
    if ($rec.Intensa) { $opcoes["Limpeza intensa da cabeca"]              = @("--head-clean", "strong") }
    if ($rec.Carga)   { $opcoes["Carga de tinta (gasta muita tinta)"]     = @("--power-clean") }
    "MODELO: " + $rec.Modelo + " // opcoes: " + $(if ($opcoes.Count) { @($opcoes.Keys) -join ", " } else { "nenhuma limpeza no banco do EWR" })
    if ($opcoes.Count -eq 0) { return }
    $escolha = Show-MenuOpcoes ("Modelo " + $rec.Modelo + ": escolha a operacao") $opcoes
    if (-not $escolha) { "Cancelado. Nada foi enviado a impressora."; return }
    Start-EpsonJanela ((Get-ArgsRede $ipManut) + $opcoes[$escolha]) $escolha
}

# [11] Diagnostico completo (status, tintas, almofadas e historico de erros fatais).
# ---- Monitoramento em segundo plano (Timer + Start-Job: a janela nao trava) ----------
$script:Monitor = @{ Ativo = $false; Ip = ""; Job = $null; Anterior = $null; Primeira = $true; SemResposta = $false; Proxima = [datetime]::MinValue; Segundos = 20 }
$monitorTimer = New-Object System.Windows.Forms.Timer
$monitorTimer.Interval = 1000
$avisoBandeja = New-Object System.Windows.Forms.NotifyIcon
$avisoBandeja.Icon = [System.Drawing.SystemIcons]::Warning
$avisoBandeja.Text = "FIX-PRINTER monitor"

function Show-AvisoMonitor([string]$titulo, [string]$texto, [bool]$erro) {
    try {
        $avisoBandeja.Visible = $true
        $avisoBandeja.ShowBalloonTip(8000, $titulo, $texto, $(if ($erro) { [System.Windows.Forms.ToolTipIcon]::Error } else { [System.Windows.Forms.ToolTipIcon]::Info }))
        if ($erro) { [System.Media.SystemSounds]::Exclamation.Play() }
    } catch {}
}

$monitorTimer.Add_Tick({
    $m = $script:Monitor
    if (-not $m.Ativo) { return }
    if ($m.Job) {
        if ($m.Job.State -eq 'Running') { return }
        $linhas = @(Receive-Job $m.Job -ErrorAction SilentlyContinue)
        Remove-Job $m.Job -Force -ErrorAction SilentlyContinue
        $m.Job = $null
        $v = @{}
        foreach ($l in $linhas) { $t = [string]$l; $i = $t.IndexOf('='); if ($i -gt 0) { $v[$t.Substring(0, $i)] = $t.Substring($i + 1) } }
        $hora = Get-Date -Format "HH:mm:ss"
        if (-not $v.ContainsKey('ERRO') -or $v['FALHA']) {
            $motivo = if ($v['FALHA']) { $v['FALHA'] } else { ($linhas -join ' ') }
            if (-not $m.SemResposta) {
                Write-Log "$hora  [ALERTA] A impressora parou de responder (desligada, cabo solto ou fora da rede)." $CorVermelho
                Write-Log "          $motivo" $CorAmarelo
                Show-AvisoMonitor "Impressora sem resposta" "Desligada, cabo solto ou fora da rede." $true
                $m.SemResposta = $true
            }
            else { Write-Log "$hora  [MONITOR] ainda sem resposta." $CorApagado }
        }
        else {
            $codigo = if ($v['ERRO'] -ne '') { [int]$v['ERRO'] } else { $null }
            if ($m.SemResposta) {
                $m.SemResposta = $false
                Write-Log "$hora  [OK] A impressora voltou a responder." $CorVerde
                Show-AvisoMonitor "Impressora de volta" "Ela voltou a responder." $false
                if ($null -eq $codigo) { $m.Anterior = $null; $m.Primeira = $false }
                else { $m.Primeira = $true }
            }
            if ($m.Primeira -or $codigo -ne $m.Anterior) {
                if ($null -ne $codigo) {
                    Write-Log $(if ($m.Primeira) { "$hora  [ALERTA] A impressora ja iniciou em estado de erro:" } else { "$hora  [ALERTA] Novo erro detectado:" }) $CorVermelho
                    $texto = @(Get-ExplicacaoCodigo $codigo)
                    foreach ($l in $texto) { Write-Log $l $CorAmarelo }
                    Show-AvisoMonitor "Impressora em erro" ([string]$texto[0]) $true
                }
                elseif ($null -ne $m.Anterior) {
                    Write-Log ("$hora  [OK] Erro 0x{0:X2} resolvido. Impressora sem erros." -f $m.Anterior) $CorVerde
                    Show-AvisoMonitor "Erro resolvido" "A impressora voltou ao normal." $false
                }
                else { Write-Log ("$hora  [OK] Primeira leitura: nenhum erro ativo (" + $v['MODELO'] + ", " + $v['ESTADO'] + ").") $CorVerde }
                $m.Anterior = $codigo; $m.Primeira = $false
            }
        }
        $m.Proxima = (Get-Date).AddSeconds($m.Segundos)
        return
    }
    if ((Get-Date) -lt $m.Proxima) { return }
    if (Test-FilaOcupada) {
        Write-Log ((Get-Date -Format "HH:mm:ss") + "  [MONITOR] impressao em andamento: leitura adiada.") $CorApagado
        $m.Proxima = (Get-Date).AddSeconds($m.Segundos)
        return
    }
    $argsJob = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $DiagScript, "-Acao", "estado")
    if ($m.Ip) { $argsJob += @("-Ip", $m.Ip) }
    $m.Job = Start-Job -ScriptBlock { param($a) & powershell.exe @a } -ArgumentList (,$argsJob)
})

function Switch-MonitorGui {
    $m = $script:Monitor
    if ($m.Ativo) {
        $m.Ativo = $false
        $monitorTimer.Stop()
        if ($m.Job) { Remove-Job $m.Job -Force -ErrorAction SilentlyContinue; $m.Job = $null }
        Write-Log "[MONITOR] Desligado." $CorCiano
        return
    }
    Test-EwrInstalado
    Test-DiagInstalado
    $m.Ip = Read-IpRede
    $m.Anterior = $null; $m.Primeira = $true; $m.SemResposta = $false; $m.Proxima = [datetime]::MinValue
    $m.Ativo = $true
    $monitorTimer.Start()
    $via = if ($m.Ip) { "rede " + $m.Ip } else { "USB" }
    "[MONITOR] Ligado pela $via, leitura a cada $($m.Segundos) s. Clique em [16] de novo para desligar."
    "Erros que ja existem ao ligar a impressora sao avisados na primeira leitura."
}

# [20] QR da impressora: escolhe na lista da rede ou digita o IP; abre no navegador.
function Show-QrImpressoraGui {
    Test-DiagInstalado
    Write-Log "Buscando impressoras Epson na rede..." $CorApagado
    [System.Windows.Forms.Application]::DoEvents()
    $lista = @(Get-ListaRedeEpson)
    $ip = ""; $modelo = ""
    if ($lista.Count -gt 0) {
        $opcoes = [ordered]@{}
        foreach ($n in $lista) { $opcoes[$n.Modelo + "  ->  " + $n.Ip] = $n }
        $opcoes["Digitar o IP"] = $null
        $escolha = Show-MenuOpcoes "Qual impressora vai para o QR code?" $opcoes
        if (-not $escolha) { "Cancelado."; return }
        if ($opcoes[$escolha]) { $ip = $opcoes[$escolha].Ip; $modelo = $opcoes[$escolha].Modelo }
    }
    else { "Nenhuma Epson respondeu na busca (ou o motor EWR nao esta instalado)." }
    if (-not $ip) {
        Add-Type -AssemblyName Microsoft.VisualBasic
        $ip = [Microsoft.VisualBasic.Interaction]::InputBox("IP da impressora na rede (ex.: 192.168.0.15):", "FIX-PRINTER // QR CODE", "").Trim()
        if (-not $ip) { "Cancelado."; return }
    }
    $arq = New-QrImpressora $ip $modelo
    "[OK] QR gerado para $ip com o tema " + (Get-CorpAtiva).ToUpper() + ". Aberto no navegador."
    "No celular: FIX-PRINTER > 2.Q e aponte para a tela. Ou use IMPRIMIR ETIQUETA na pagina."
    "Arquivo: $arq"
}

# [21] Baixa o EWR do GitHub oficial (ou atualiza). Cada passo pede confirmacao.
function Start-InstalacaoEwrGui([bool]$soSeNova) {
    if (-not $temEwrInst) { throw "FIX-PRINTER-EWR.ps1 nao encontrado em: $EwrInstScript" }
    $perguntar = {
        param($texto)
        $r = [System.Windows.Forms.MessageBox]::Show($form, $texto, "FIX-PRINTER // MOTOR EWR",
            [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
        return ($r -eq [System.Windows.Forms.DialogResult]::Yes)
    }
    [System.Windows.Forms.Application]::DoEvents()
    Install-Ewr $perguntar $soSeNova
    $script:temEwr = Test-Path $EwrExe
    $statusLink.Text = (Get-Rotulo "LINK NEURAL ATIVO" "LINK ATIVO") + "  //  " + $(if ($ehAdmin) { "ROOT: OK" } else { "ROOT: NEGADO" }) + "  //  " + $(if ($script:temEwr) { "MOTOR EWR: ONLINE" } else { "MOTOR EWR: AUSENTE" })
}

function Get-DiagnosticoGui {
    Test-EwrInstalado
    Test-DiagInstalado
    $ipDiag = Read-IpRede
    Write-Log "Lendo status, tintas, almofadas e historico de erros (somente leitura)..." $CorApagado
    [System.Windows.Forms.Application]::DoEvents()
    Get-DiagnosticoEpson $ipDiag
}

# [12] Consulta um codigo do catalogo. Vazio = padroes de luzes do painel.
function Get-ConsultaGui {
    Test-DiagInstalado
    Add-Type -AssemblyName Microsoft.VisualBasic
    $texto = "Codigo do erro (ex.: E-11, W-01, I-22, 0x31, 0x000031, L1 a L7, RECOVERY).`r`nDeixe vazio para ver os padroes de luzes do painel."
    $codigoGui = [Microsoft.VisualBasic.Interaction]::InputBox($texto, "FIX-PRINTER // CONSULTAR CODIGO", "").Trim()
    if ($codigoGui) { Get-ConsultaErro $codigoGui } else { Get-LuzesPainel }
}

function Confirm-ResetAlmofadas {
    $mensagem = "[ZONA VERMELHA] Isto grava o contador das almofadas de residuo da Epson.`r`n`r`nFaca so se a almofada foi trocada ou esvaziada. Sem isso, a tinta pode vazar.`r`n`r`nDeseja continuar?"
    $resposta = [System.Windows.Forms.MessageBox]::Show($mensagem, "FIX-PRINTER // ATENCAO", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
    return ($resposta -eq [System.Windows.Forms.DialogResult]::Yes)
}

# ---- Pintura do HUD ------------------------------------------------------------
function Set-DoubleBuffer($controle) {
    $prop = $controle.GetType().GetProperty("DoubleBuffered", [System.Reflection.BindingFlags]"NonPublic,Instance")
    if ($prop) { $prop.SetValue($controle, $true, $null) }
}

# Moldura com borda fina, cantos de mira na cor da faccao e scanlines
$PintarHud = {
    param($sender, $e)
    $g = $e.Graphics
    $w = $sender.ClientSize.Width
    $h = $sender.ClientSize.Height
    $scan = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(38, 0, 0, 0))
    for ($y = 0; $y -lt $h; $y += 3) { $g.DrawLine($scan, 0, $y, $w, $y) }
    $borda = New-Object System.Drawing.Pen ($script:T.Borda, 1)
    $g.DrawRectangle($borda, 0, 0, $w - 1, $h - 1)
    $canto = New-Object System.Drawing.Pen ($script:T.Pri, 2)
    $L = 16
    $g.DrawLine($canto, 1, 1, $L, 1);             $g.DrawLine($canto, 1, 1, 1, $L)
    $g.DrawLine($canto, $w - $L, 1, $w - 1, 1);   $g.DrawLine($canto, $w - 2, 1, $w - 2, $L)
    $g.DrawLine($canto, 1, $h - 2, $L, $h - 2);   $g.DrawLine($canto, 1, $h - $L, 1, $h - 2)
    $g.DrawLine($canto, $w - $L, $h - 2, $w - 1, $h - 2); $g.DrawLine($canto, $w - 2, $h - $L, $w - 2, $h - 2)
    $scan.Dispose(); $borda.Dispose(); $canto.Dispose()
}

function New-PainelHud([int]$x, [int]$y, [int]$w, [int]$h) {
    $p = New-Object System.Windows.Forms.Panel
    $p.Location = New-Object System.Drawing.Point($x, $y)
    $p.Size     = New-Object System.Drawing.Size($w, $h)
    Set-DoubleBuffer $p
    $p.Add_Paint($PintarHud)
    $p.Add_Resize({ $this.Invalidate() })
    return $p
}

# ---- Janela ----------------------------------------------------------------
$form = New-Object System.Windows.Forms.Form
$form.Text            = Get-Rotulo "FIX-PRINTER v2.0 // NIGHT CITY EDITION" "FIX-PRINTER v2.0"
$form.Size            = New-Object System.Drawing.Size(1000, 800)
$form.MinimumSize     = New-Object System.Drawing.Size(900, 600)
$form.StartPosition   = "CenterScreen"
$form.Font            = $FonteTexto
Set-DoubleBuffer $form

# Cabecalho ---------------------------------------------------------------------
$cabecalho = New-PainelHud 16 12 952 112
$cabecalho.Anchor = "Top,Left,Right"
$form.Controls.Add($cabecalho)

$ponto = New-Object System.Windows.Forms.Label
$ponto.Text     = [string][char]0x25CF
$ponto.AutoSize = $true
$ponto.Font     = $FontePequena
$ponto.Location = New-Object System.Drawing.Point(14, 10)
$cabecalho.Controls.Add($ponto)

$statusLink = New-Object System.Windows.Forms.Label
$statusLink.AutoSize = $true
$statusLink.Font     = $FontePequena
$statusLink.Location = New-Object System.Drawing.Point(30, 10)
$cabecalho.Controls.Add($statusLink)

$titulo = New-Object System.Windows.Forms.Label
$titulo.Text      = "FIX-PRINTER"
$titulo.Font      = $FonteTitulo
$titulo.AutoSize  = $true
$titulo.Location  = New-Object System.Drawing.Point(12, 28)
$cabecalho.Controls.Add($titulo)

$subtitulo = New-Object System.Windows.Forms.Label
$subtitulo.Text     = "// CONSOLE DE REPARO DE IMPRESSORAS  |  v2.0  |  MOTOR EWR"
$subtitulo.Font     = $FontePequena
$subtitulo.AutoSize = $true
$subtitulo.Location = New-Object System.Drawing.Point(16, 84)
$cabecalho.Controls.Add($subtitulo)

$rotuloFaccao = New-Object System.Windows.Forms.Label
$rotuloFaccao.Text     = Get-Rotulo "PROTOCOLO / FACCAO:" "TEMA:"
$rotuloFaccao.Font     = $FontePequena
$rotuloFaccao.AutoSize = $true
$rotuloFaccao.Anchor   = "Top,Right"
$rotuloFaccao.Location = New-Object System.Drawing.Point(690, 14)
$cabecalho.Controls.Add($rotuloFaccao)

$seletorFaccao = New-Object System.Windows.Forms.ComboBox
$seletorFaccao.DropDownStyle = "DropDownList"
$seletorFaccao.FlatStyle     = "Flat"
$seletorFaccao.Font          = $FonteTexto
$seletorFaccao.Anchor        = "Top,Right"
$seletorFaccao.Location      = New-Object System.Drawing.Point(690, 34)
$seletorFaccao.Size          = New-Object System.Drawing.Size(246, 26)
foreach ($k in $Temas.Keys) { [void]$seletorFaccao.Items.Add($Temas[$k].Nome) }
$cabecalho.Controls.Add($seletorFaccao)

$nomeFaccao = New-Object System.Windows.Forms.Label
$nomeFaccao.Font      = $FontePequena
$nomeFaccao.AutoSize  = $false
$nomeFaccao.TextAlign = "MiddleRight"
$nomeFaccao.Anchor    = "Top,Right"
$nomeFaccao.Location  = New-Object System.Drawing.Point(460, 82)
$nomeFaccao.Size      = New-Object System.Drawing.Size(476, 18)
$cabecalho.Controls.Add($nomeFaccao)

# Faixa da frase da faccao (borda esquerda na cor primaria, como no HUD) -------
$faixaFrase = New-Object System.Windows.Forms.Panel
$faixaFrase.Location = New-Object System.Drawing.Point(16, 132)
$faixaFrase.Size     = New-Object System.Drawing.Size(952, 26)
$faixaFrase.Anchor   = "Top,Left,Right"
$form.Controls.Add($faixaFrase)

$barraFrase = New-Object System.Windows.Forms.Panel
$barraFrase.Dock  = "Left"
$barraFrase.Width = 3
$faixaFrase.Controls.Add($barraFrase)

$frase = New-Object System.Windows.Forms.Label
$frase.Font      = $FonteFrase
$frase.Dock      = "Fill"
$frase.TextAlign = "MiddleLeft"
$frase.Padding   = New-Object System.Windows.Forms.Padding(10, 0, 0, 0)
$faixaFrase.Controls.Add($frase)
$frase.BringToFront()

# Menu ----------------------------------------------------------------------------
$painelMenu = New-PainelHud 16 168 340 550
$painelMenu.Anchor     = "Top,Bottom,Left"
$painelMenu.AutoScroll = $true
$painelMenu.Add_Scroll({ $this.Invalidate() })
$painelMenu.Add_MouseWheel({ $this.Invalidate() })
$form.Controls.Add($painelMenu)

# Terminal (log) ------------------------------------------------------------------
$painelLog = New-PainelHud 368 168 600 550
$painelLog.Anchor = "Top,Bottom,Left,Right"
$form.Controls.Add($painelLog)

$tituloLog = New-Object System.Windows.Forms.Label
$tituloLog.Text     = "[ TERMINAL // SAIDA DO SISTEMA ]"
$tituloLog.Font     = $FonteSecao
$tituloLog.AutoSize = $true
$tituloLog.Location = New-Object System.Drawing.Point(14, 10)
$painelLog.Controls.Add($tituloLog)

$caixaLog = New-Object System.Windows.Forms.RichTextBox
$caixaLog.Font        = $FonteTexto
$caixaLog.ReadOnly    = $true
$caixaLog.BorderStyle = "None"
$caixaLog.WordWrap    = $false
$caixaLog.Location    = New-Object System.Drawing.Point(14, 34)
$caixaLog.Size        = New-Object System.Drawing.Size(572, 502)
$caixaLog.Anchor      = "Top,Bottom,Left,Right"
$painelLog.Controls.Add($caixaLog)

# Rodape --------------------------------------------------------------------------
$rodape = New-Object System.Windows.Forms.Label
$rodape.Text      = "root@fix-printer:~$  [JACKIE WELLES // CP2077]: `"Aeh, mano. Tudo pronto pras grandes ligas.`""
$rodape.Font      = $FontePequena
$rodape.AutoSize  = $true
$rodape.Anchor    = "Bottom,Left"
$rodape.Location  = New-Object System.Drawing.Point(16, 728)
$form.Controls.Add($rodape)

# Botoes e secoes -----------------------------------------------------------------
# Tipo: normal (cor da faccao), info, aviso ou perigo (cores fixas de estado)
$script:Botoes = @()
$script:Secoes = @()

function Get-CorBotao([string]$tipo) {
    switch ($tipo) {
        "info"   { return $CorCiano }
        "aviso"  { return $CorAmarelo }
        "perigo" { return $CorVermelho }
        "sair"   { return $CorApagado }
        default  { return $script:T.Sec }
    }
}

function New-Secao([string]$texto, [int]$y) {
    $rotulo = New-Object System.Windows.Forms.Label
    $rotulo.Text     = $texto
    $rotulo.Font     = $FonteSecao
    $rotulo.AutoSize = $true
    $rotulo.Location = New-Object System.Drawing.Point(12, $y)
    $painelMenu.Controls.Add($rotulo)
    $script:Secoes += $rotulo
}

function New-Botao([string]$texto, [int]$y, [scriptblock]$acao, [string]$tipo = "normal") {
    $botao = New-Object System.Windows.Forms.Button
    $botao.Text      = $texto
    $botao.Tag       = $tipo
    $botao.Location  = New-Object System.Drawing.Point(12, $y)
    $botao.Size      = New-Object System.Drawing.Size(296, 25)
    $botao.FlatStyle = "Flat"
    $botao.FlatAppearance.BorderSize = 1
    $botao.TextAlign = "MiddleLeft"
    $botao.Padding   = New-Object System.Windows.Forms.Padding(6, 0, 0, 0)
    $botao.Cursor    = [System.Windows.Forms.Cursors]::Hand
    $botao.Add_Click($acao)
    # Ao passar o mouse a borda acende na cor primaria da faccao
    $botao.Add_MouseEnter({ $this.FlatAppearance.BorderColor = $script:T.PriLuz })
    $botao.Add_MouseLeave({
        if ($this.Tag -eq "normal") { $this.FlatAppearance.BorderColor = $script:T.Borda }
        else { $this.FlatAppearance.BorderColor = (Get-CorBotao $this.Tag) }
    })
    $painelMenu.Controls.Add($botao)
    $script:Botoes += $botao
}

$y = 12
$passo = 27
$secaoPasso = 20
New-Secao "[DIAGNOSTICO DE CROMO // WINDOWS]" $y; $y += $secaoPasso
New-Botao "[01] Listar impressoras e status"       $y { Write-Cabecalho "[1] DIAGNOSTICO // IMPRESSORAS"; Invoke-Acao { Get-ListarImpressoras } }; $y += $passo
New-Botao "[02] Mostrar impressora padrao"         $y { Write-Cabecalho "[2] IMPRESSORA PADRAO"; Invoke-Acao { Get-ImpressoraPadrao } }; $y += $passo
New-Botao "[03] Listar drivers instalados"         $y { Write-Cabecalho "[3] DRIVERS INSTALADOS"; Invoke-Acao { Get-DriversImpressora } }; $y += $passo + 4

New-Secao (Get-Rotulo "[LIMPEZA DE ICE // REPARO WINDOWS]" "[LIMPEZA E REPARO // WINDOWS]") $y; $y += $secaoPasso
New-Botao "[04] Reiniciar servico (Spooler)"       $y { Write-Cabecalho (Get-Rotulo "[4] REPARO // REBOOT NEURAL DO SPOOLER" "[4] REPARO // SPOOLER"); Invoke-Acao { Restart-SpoolerServico } $true }; $y += $passo
New-Botao "[05] Limpar fila travada"               $y { Write-Cabecalho (Get-Rotulo "[5] REPARO // PURGANDO ICE DA FILA" "[5] REPARO // LIMPAR FILA"); Invoke-Acao { Clear-FilaImpressao } $true }; $y += $passo
New-Botao "[06] Abrir janela da fila"              $y { Write-Cabecalho "[6] FILA DE IMPRESSAO"; Invoke-Acao { Open-JanelaFila } }; $y += $passo
New-Botao "[07] Imprimir pagina de teste"          $y { Write-Cabecalho "[7] PAGINA DE TESTE"; Invoke-Acao { Send-PaginaTeste } }; $y += $passo + 4

New-Secao "[NETRUNNING EPSON // MOTOR EWR]" $y; $y += $secaoPasso
New-Botao "[08] Listar Epson USB e rede"           $y { Write-Cabecalho "[8] EPSON // IMPRESSORAS"; Invoke-Acao { Get-EpsonUsb } } "info"; $y += $passo
New-Botao "[09] Status e contadores de tinta"      $y { Write-Cabecalho "[9] EPSON // STATUS"; Invoke-Acao { Get-EpsonStatus } } "info"; $y += $passo
New-Botao "[10] Manutencao da cabeca (por modelo)" $y { Write-Cabecalho "[10] EPSON // MANUTENCAO DA CABECA"; Invoke-Acao { Start-ManutencaoCabeca } } "aviso"; $y += $passo
New-Botao "[11] Diagnostico de erros"              $y { Write-Cabecalho "[11] EPSON // DIAGNOSTICO DE ERROS"; Invoke-Acao { Get-DiagnosticoGui } } "info"; $y += $passo
New-Botao "[12] Consultar codigo / luzes"          $y { Write-Cabecalho "[12] EPSON // CONSULTAR CODIGO"; Invoke-Acao { Get-ConsultaGui } } "info"; $y += $passo
New-Botao "[13] Resetar almofadas de residuo"      $y { Write-Cabecalho "[13] EPSON // RESET (ZONA VERMELHA)"; if (Confirm-ResetAlmofadas) { $ipRede = Read-IpRede; $argsReset = if ($ipRede) { @("--ip", $ipRede) } else { @() }; Invoke-Acao { Start-EpsonJanela $argsReset "Reset do EWR" } } else { Write-Log "Cancelado. Nada foi gravado." $CorCiano } } "perigo"; $y += $passo + 4

New-Secao "[PROTOCOLOS ESPECIAIS]" $y; $y += $secaoPasso
New-Botao "[14] Painel de impressoras (Windows)"   $y { Invoke-Acao { Open-PainelImpressoras } }; $y += $passo
New-Botao "[15] Rotina rapida (4 + 7)"             $y { Write-Cabecalho "[15] PROTOCOLO RAPIDO // 4 + 7"; Invoke-Acao { Restart-SpoolerServico } $true; Invoke-Acao { Send-PaginaTeste } } "aviso"; $y += $passo
New-Botao "[16] Monitorar erros (liga/desliga)"     $y { Write-Cabecalho "[16] EPSON // MONITORAMENTO"; Invoke-Acao { Switch-MonitorGui } } "info"; $y += $passo
New-Botao "[17] Impressoras na rede (IP e Wi-Fi)"  $y { Write-Cabecalho "[17] EPSON // IMPRESSORAS NA REDE"; Invoke-Acao { Test-EwrInstalado; Test-DiagInstalado; Get-RedeImpressoras } } "info"; $y += $passo
New-Botao "[18] Senha do Wi-Fi deste PC"           $y { Write-Cabecalho "[18] REDE // SENHA DO WI-FI"; Invoke-Acao { Test-DiagInstalado; Get-SenhaWifi } } "info"; $y += $passo
New-Botao "[19] RELATORIO COMPLETO (sem testes)"    $y { Write-Cabecalho "[19] EPSON // RELATORIO"; Invoke-Acao { Test-EwrInstalado; Test-DiagInstalado; $ipRel = Read-IpRede; Write-Log "Lendo tinta, almofadas, erros e contadores (somente leitura)..." $CorApagado; [System.Windows.Forms.Application]::DoEvents(); Invoke-RelatorioEpson $ipRel $true } } "info"; $y += $passo
New-Botao "[20] QR code da impressora (celular)"   $y { Write-Cabecalho "[20] REDE // QR CODE DA IMPRESSORA"; Invoke-Acao { Show-QrImpressoraGui } } "info"; $y += $passo
New-Botao "[21] Instalar / atualizar motor EWR"    $y { Write-Cabecalho "[21] MOTOR EWR // INSTALAR OU ATUALIZAR"; Invoke-Acao { Start-InstalacaoEwrGui (Test-Path $EwrExe) } } "info"; $y += $passo
New-Botao "[00] Sair"                              $y { $form.Close() } "sair"; $y += $passo

# ---- Aplicar tema ----------------------------------------------------------------
function Set-Tema([string]$chave) {
    $script:TemaChave = $chave
    $script:T = Get-Tema
    $T = $script:T

    $form.BackColor       = $T.Fundo
    $form.ForeColor       = $CorTexto
    foreach ($p in @($cabecalho, $painelMenu, $painelLog)) { $p.BackColor = $T.Painel; $p.Invalidate() }

    $titulo.ForeColor     = $T.PriLuz
    $subtitulo.ForeColor  = $CorApagado
    $statusLink.ForeColor = $CorApagado
    $ponto.ForeColor      = $T.Pri
    $rotuloFaccao.ForeColor = $CorApagado
    $nomeFaccao.ForeColor = $T.Pri
    $nomeFaccao.Text      = "[" + $T.Titulo + "]"

    $seletorFaccao.BackColor = $T.Fundo
    $seletorFaccao.ForeColor = $T.PriLuz

    $faixaFrase.BackColor = [System.Drawing.Color]::FromArgb(255, [int]($T.Fundo.R * 0.5), [int]($T.Fundo.G * 0.5), [int]($T.Fundo.B * 0.5))
    $barraFrase.BackColor = $T.Pri
    $frase.BackColor      = $faixaFrase.BackColor
    $frase.ForeColor      = $CorApagado
    $frase.Text           = "`"" + $T.Frase + "`""

    $tituloLog.ForeColor  = $T.Pri
    $caixaLog.BackColor   = $T.Fundo
    $caixaLog.ForeColor   = $CorTexto
    $rodape.ForeColor     = $CorApagado

    foreach ($s in $script:Secoes) { $s.ForeColor = $T.Pri; $s.BackColor = [System.Drawing.Color]::Transparent }
    foreach ($b in $script:Botoes) {
        $cor = Get-CorBotao $b.Tag
        $b.ForeColor = $cor
        $b.BackColor = $T.Fundo
        $b.FlatAppearance.BorderColor        = if ($b.Tag -eq "normal") { $T.Borda } else { $cor }
        $b.FlatAppearance.MouseOverBackColor = $T.Badge
        $b.FlatAppearance.MouseDownBackColor = $T.Borda
    }
    foreach ($l in @($ponto, $statusLink, $titulo, $subtitulo, $rotuloFaccao, $nomeFaccao, $tituloLog)) {
        $l.BackColor = [System.Drawing.Color]::Transparent
    }

    if ($chave -eq "neutro") {
        try { Set-Content -Path $FlagNeutro -Value "neutro" -Encoding ASCII -ErrorAction Stop } catch {}
    } else {
        if (Test-Path $FlagNeutro) { Remove-Item $FlagNeutro -Force -ErrorAction SilentlyContinue }
        try { Set-Content -Path $TemaArq -Value $chave -Encoding ASCII -ErrorAction Stop } catch {}
    }
}

$seletorFaccao.Add_SelectedIndexChanged({
    $chave = @($Temas.Keys)[$seletorFaccao.SelectedIndex]
    if ($chave -ne $script:TemaChave) {
        Set-Tema $chave
        Write-Log "" $CorTexto
        Write-Log ((Get-Rotulo "[PROTOCOLO ALTERADO]" "[TEMA ALTERADO]") + " " + $script:T.Titulo) $script:T.PriLuz
    }
})

# Status do link (admin e motor EWR)
$ehAdmin = Test-Admin
$temEwr  = Test-Path $EwrExe
$statusLink.Text = (Get-Rotulo "LINK NEURAL ATIVO" "LINK ATIVO") + "  //  " + $(if ($ehAdmin) { "ROOT: OK" } else { "ROOT: NEGADO" }) + "  //  " + $(if ($temEwr) { "MOTOR EWR: ONLINE" } else { "MOTOR EWR: AUSENTE" })

# Ponto piscando (como o indicador do HUD)
$pisca = New-Object System.Windows.Forms.Timer
$pisca.Interval = 800
$pisca.Add_Tick({
    if ($ponto.ForeColor.ToArgb() -eq $script:T.Pri.ToArgb()) { $ponto.ForeColor = $script:T.Painel } else { $ponto.ForeColor = $script:T.Pri }
})
$form.Add_FormClosed({
    $pisca.Stop(); $pisca.Dispose()
    $monitorTimer.Stop()
    if ($script:Monitor.Job) { Remove-Job $script:Monitor.Job -Force -ErrorAction SilentlyContinue }
    $avisoBandeja.Visible = $false; $avisoBandeja.Dispose()
})

Set-Tema $script:TemaChave
$seletorFaccao.SelectedIndex = [array]::IndexOf(@($Temas.Keys), $script:TemaChave)
$pisca.Start()

Write-Log ("=" * 64) $script:T.Borda
Write-Log (Get-Rotulo "FIX-PRINTER v2.0 // NIGHT CITY EDITION ONLINE" "FIX-PRINTER v2.0 ONLINE") $script:T.PriLuz
Write-Log ("[" + $script:T.Titulo + "]") $script:T.Pri
Write-Log ("=" * 64) $script:T.Borda
Write-Log "Escolha uma opcao a esquerda." $CorTexto
if ($script:TemaChave -ne "neutro") { Write-Log "[MISTY OLSZEWSKI // CP2077]: `"Cada impressora tem uma historia. Vamos ouvir a dela.`"" $CorMagenta }
if (-not $ehAdmin) {
    Write-Log "[AVISO] Sem administrador: as opcoes 4, 5 e 15 ficam bloqueadas." $CorVermelho
}
if (-not $temEwr) {
    Write-Log "[AVISO] Motor EWR ausente: as opcoes 8 a 11, 13, 16, 17, 19 e 20 (busca) precisam de EWR\ewr.exe." $CorAmarelo
    if ($temEwrInst) {
        Write-Log "        Use [21] ou aceite a oferta de download ao abrir." $CorAmarelo
        $form.Add_Shown({
            Write-Cabecalho "[21] MOTOR EWR // PRIMEIRA INSTALACAO"
            Invoke-Acao { Start-InstalacaoEwrGui $false }
        })
    }
}
if (-not $temDiag) {
    Write-Log "[AVISO] FIX-PRINTER-DIAG.ps1 ausente: as opcoes 10, 11 e 12 ficam indisponiveis." $CorAmarelo
}

[void]$form.ShowDialog()
