@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul
title FIX-PRINTER v2.0

:: ===========================================================================
::  FIX-PRINTER v2.0 // NIGHT CITY EDITION
::  Visual no padrao do CYBER-DECK: faccoes corporativas, HUD de terminal
::  e falas de Cyberpunk 2077 / Edgerunners. As funcoes nao mudaram.
:: ===========================================================================

:: Caractere ESC para as cores ANSI do CMD
for /F "tokens=1,2 delims=#" %%a in ('"prompt #$H#$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%b"

set "RST=%ESC%[0m"
set "RED=%ESC%[91m"
set "GRN=%ESC%[92m"
set "YLW=%ESC%[93m"
set "BLU=%ESC%[94m"
set "MAG=%ESC%[95m"
set "CYN=%ESC%[96m"
set "WHT=%ESC%[97m"
set "GRY=%ESC%[90m"

:: Nomes antigos mantidos para nao quebrar nada
set "VERDE=%GRN%"
set "CIANO=%CYN%"
set "AMARELO=%YLW%"
set "VERMELHO=%RED%"
set "MAGENTA=%MAG%"
set "CINZA=%GRY%"

:: Linhas do HUD
set "LINHA========================================================================================="
set "TRACO=----------------------------------------------------------------------------------------"

:: Falas do terminal (uma e sorteada a cada modulo)
set "QC0=%CYN%" & set "Q0=[CAPRI // Edgerunners 2]: "Spooler sincronizado. Todos os sensores da impressora online.""
set "QC1=%MAG%" & set "Q1=[SONGBIRD // CP2077]: "Conexao com a impressora estabelecida. Blackwall estavel.""
set "QC2=%RED%" & set "Q2=[JOHNNY SILVERHAND // CP2077]: "Acorda, Samurai. Temos uma impressora pra domar.""
set "QC3=%YLW%" & set "Q3=[DAVID MARTINEZ // Edgerunners]: "Sandevistan ligado. Essa fila vai andar rapido.""
set "QC4=%CYN%" & set "Q4=[LUCY // Edgerunners]: "Acesso root confirmado. Nenhum ICE entre voce e o cabecote.""
set "QC5=%GRN%" & set "Q5=[VIKTOR VEKTOR // CP2077]: "Tudo pronto na bancada. Vamos cuidar desse cromo.""
set "QC6=%YLW%" & set "Q6=[MISTY OLSZEWSKI // CP2077]: "Cada impressora tem uma historia. Vamos ouvir a dela.""
set "QC7=%GRN%" & set "Q7=[D // Snake Nation - Edgerunners 2]: "Operacao fora do radar. Manda o comando.""

:: Modo sem tematica: se existir o arquivo modo-neutro.txt ao lado deste .bat, o programa
:: abre sem personagens, falas, faccoes e sem o visual cyberpunk. Escolhido pela opcao [N].
set "NEUTRO=0"
if exist "%~dp0modo-neutro.txt" set "NEUTRO=1"

:: Motor EWR (Epson-Waste-Reset). Coloque ewr.exe e database.json na pasta EWR ao lado deste arquivo.
set "EWR=%~dp0EWR\ewr.exe"
:: Diagnostico (recursos do modelo e catalogo de erros). Fica ao lado deste arquivo,
:: junto com epson-errors.json. E o mesmo usado pela versao PowerShell.
set "DIAG=%~dp0FIX-PRINTER-DIAG.ps1"
:: Instalador do motor EWR (baixa do GitHub oficial e verifica a origem).
set "EWR_INST=%~dp0FIX-PRINTER-EWR.ps1"
:: Atualizacao automatica ao abrir: checa a versao no GitHub. Se houver nova, baixa,
:: instala e reabre sozinho (o atualizador roda numa janela separada, depois que este fecha).
set "ATUAL=%~dp0FIX-PRINTER-ATUALIZAR.ps1"
if exist "%ATUAL%" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%ATUAL%" -Acao verificar >nul 2>&1
    if errorlevel 10 (
        echo %YLW%  Nova versao encontrada. Atualizando e reabrindo sozinho...%RST%
        start "FIX-PRINTER // ATUALIZANDO" powershell -NoExit -NoProfile -ExecutionPolicy Bypass -File "%ATUAL%" -Acao aplicar -Esperar -Reabrir "%~f0"
        exit
    )
)

:: Tema compartilhado com o CYBER-DECK (mesmo arquivo de faccao ativa)
set "TEMA_ARQ=%TEMP%\cyberdeck_active_theme.txt"
set "CORPO_KEY=afterlife"
if exist "%TEMA_ARQ%" set /p "CORPO_KEY=" <"%TEMA_ARQ%"
for /f "tokens=* delims= " %%k in ("!CORPO_KEY!") do set "CORPO_KEY=%%k"

:: ===========================================================================
:SELECAO_CORPO
if "%NEUTRO%"=="1" if not defined TELA_VISTA goto NEUTRO_ENTRADA
set "TELA_VISTA=1"
set "COR_PRI=%YLW%"
set "COR_SEC=%CYN%"
cls
echo %COR_PRI%%LINHA%%RST%
call :LOGO
echo %COR_PRI%%LINHA%%RST%
echo %CYN%  FIX-PRINTER v2.0 // CONSOLE DE REPARO DE IMPRESSORAS // MOTOR EWR%RST%
echo %GRY%  Visual CYBER-DECK por Adonis Peixoto (Dante3147)%RST%
echo %COR_PRI%%LINHA%%RST%
echo %RED%  [JOHNNY SILVERHAND]: "Acorda, Samurai. Tem uma impressora travada na rede."%RST%
echo %CYN%  [V]: "Escolhe logo a faccao e vamos destravar esse hardware."%RST%
echo.
echo %WHT%  SELECIONE SEU PROTOCOLO CORPORATIVO / FACCAO:%RST%
echo.
echo   %RED%[1] ARASAKA CORP%RST%         - %GRY%Vermelho/Branco (Saburo, Hanako, Capri)%RST%
echo   %YLW%[2] MILITECH%RST%             - %GRY%Amarelo Tatico/Cinza (NUSA, Reed, Songbird)%RST%
echo   %CYN%[3] KANG TAO%RST%             - %GRY%Ciano/Azul (Smart-Tech, Takemura)%RST%
echo   %MAG%[4] NETWATCH / BLACKWALL%RST% - %GRY%Magenta/Ciano (Alt Cunningham, Contencao)%RST%
echo   %YLW%[5] AFTERLIFE / MERC%RST%     - %GRY%Neon Edgerunners (David, Lucy, Rebecca)%RST%
echo   %GRN%[6] TRAUMA TEAM%RST%          - %GRY%Verde/Branco (Viktor, Suporte Vital)%RST%
echo   %WHT%[N] SEM TEMATICA%RST%         - %GRY%Sem personagens, falas nem faccoes. Visual simples.%RST%
echo.
echo %GRY%  ENTER sem numero = manter a ultima faccao (%CORPO_KEY%)%RST%
echo.
set "corpo="
set /p "corpo=%WHT%  Escolha sua afiliacao [1-6] ou N (sem tematica): %RST%"

if not defined corpo goto CORPO_ULTIMA
if /i "%corpo%"=="N" goto NEUTRO_LIGAR
if "%corpo%"=="1" goto CORPO_1
if "%corpo%"=="2" goto CORPO_2
if "%corpo%"=="3" goto CORPO_3
if "%corpo%"=="4" goto CORPO_4
if "%corpo%"=="5" goto CORPO_5
if "%corpo%"=="6" goto CORPO_6
echo %RED%  [REBECCA // Edgerunners]: "Ei, escolhe um numero de 1 a 6, choom."%RST%
timeout /t 2 >nul
goto SELECAO_CORPO

:CORPO_ULTIMA
if /i "%CORPO_KEY%"=="arasaka"  goto CORPO_1
if /i "%CORPO_KEY%"=="militech" goto CORPO_2
if /i "%CORPO_KEY%"=="kangtao"  goto CORPO_3
if /i "%CORPO_KEY%"=="netwatch" goto CORPO_4
if /i "%CORPO_KEY%"=="trauma"   goto CORPO_6
goto CORPO_5

:CORPO_1
set "COR_PRI=%RED%"
set "COR_SEC=%WHT%"
set "CORPO_NOME=ARASAKA CORPORATION // DIVISAO DE IMPRESSAO"
set "CORPO_FRASE=Saburo: A ordem nasce do controle. Cada pagina sai alinhada."
set "CORPO_KEY=arasaka"
goto CORPO_SALVAR

:CORPO_2
set "COR_PRI=%YLW%"
set "COR_SEC=%GRY%"
set "CORPO_NOME=MILITECH INTERNATIONAL ARMAMENTS // NUSA"
set "CORPO_FRASE=Solomon Reed: Eficiencia balistica aplicada ao cabecote. Sem falhas."
set "CORPO_KEY=militech"
goto CORPO_SALVAR

:CORPO_3
set "COR_PRI=%CYN%"
set "COR_SEC=%BLU%"
set "CORPO_NOME=KANG TAO // DIVISAO SMART-TECH"
set "CORPO_FRASE=Takemura: Precisao cirurgica. Nenhum jato entupido escapa."
set "CORPO_KEY=kangtao"
goto CORPO_SALVAR

:CORPO_4
set "COR_PRI=%MAG%"
set "COR_SEC=%CYN%"
set "CORPO_NOME=NETWATCH // BARREIRA BLACKWALL"
set "CORPO_FRASE=Alt Cunningham: Spooler isolado. Nenhum trabalho fantasma passa."
set "CORPO_KEY=netwatch"
goto CORPO_SALVAR

:CORPO_5
set "COR_PRI=%YLW%"
set "COR_SEC=%CYN%"
set "CORPO_NOME=AFTERLIFE // EDGERUNNERS OS (2076-2078)"
set "CORPO_FRASE=Rogue e David: Sem finais felizes em Night City... mas a impressora volta."
set "CORPO_KEY=afterlife"
goto CORPO_SALVAR

:CORPO_6
set "COR_PRI=%GRN%"
set "COR_SEC=%WHT%"
set "CORPO_NOME=TRAUMA TEAM INTERNATIONAL // PLANO PLATINA"
set "CORPO_FRASE=Viktor: Sinais vitais da impressora estaveis. Extracao em 3 min."
set "CORPO_KEY=trauma"
goto CORPO_SALVAR

:CORPO_SALVAR
(echo %CORPO_KEY%)>"%TEMA_ARQ%" 2>nul
if exist "%~dp0modo-neutro.txt" del "%~dp0modo-neutro.txt" >nul 2>&1
set "NEUTRO=0"
call :DEFINIR_TEXTOS
goto EWR_UMA_VEZ

:: Sem tematica: grava a escolha, define os textos neutros e segue para o menu.
:NEUTRO_LIGAR
echo.>"%~dp0modo-neutro.txt"
set "NEUTRO=1"
set "TELA_VISTA=1"
call :DEFINIR_TEXTOS
goto EWR_UMA_VEZ

:NEUTRO_ENTRADA
set "TELA_VISTA=1"
call :DEFINIR_TEXTOS
goto EWR_UMA_VEZ

:EWR_UMA_VEZ
:: Primeira abertura sem o motor: oferece baixar (so uma vez por sessao).
if not defined EWR_OFERECIDO (
    set "EWR_OFERECIDO=1"
    if not exist "%EWR%" (
        call :INSTALAR_EWR
        call :PAUSA_CURTA
    )
)
goto MENU

:: ===========================================================================
:MENU
title FIX-PRINTER v2.0 // %CORPO_NOME%
cls
echo %COR_PRI%%LINHA%%RST%
call :LOGO
echo %COR_PRI%%LINHA%%RST%
echo %COR_PRI%  [%CORPO_NOME%]%RST%
echo %GRY%  "%CORPO_FRASE%"%RST%
echo %COR_PRI%%LINHA%%RST%
echo.
echo %COR_SEC%  [%T_SEC1%]%RST%
echo    %COR_PRI%1.%RST% Listar impressoras e status
echo    %COR_PRI%2.%RST% Mostrar impressora padrao
echo    %COR_PRI%3.%RST% Listar drivers instalados
echo.
echo %COR_SEC%  [%T_SEC2%]%RST%
echo    %COR_PRI%4.%RST% %T_SPOOL%
echo    %COR_PRI%5.%RST% %T_PURGE%
echo    %COR_PRI%6.%RST% Abrir janela da fila de impressao
echo    %COR_PRI%7.%RST% Imprimir pagina de teste
echo.
echo %COR_SEC%  [%T_SEC3%]%RST%
echo    %CYN%8.%RST% Listar impressoras Epson USB e rede
echo    %CYN%9.%RST% Status e contadores de tinta
echo   %YLW%10.%RST% Manutencao da cabeca: jatos e limpezas (so o que o modelo tem)
echo   %CYN%11.%RST% Diagnostico de erros da impressora (onde, causa e solucao)
echo   %CYN%12.%RST% Consultar codigo de erro (E-11, W-01, 0x31...) ou luzes do painel
echo   %RED%13.%RST% Resetar contador das almofadas de tinta residual
echo.
echo %COR_SEC%  [PROTOCOLOS ESPECIAIS]%RST%
echo   %COR_PRI%14.%RST% Abrir painel de impressoras do Windows
echo   %YLW%15.%RST% Rotina rapida (4 + 7)
echo   %YLW%16.%RST% Monitorar erros em tempo real (USB ou Wi-Fi)
echo   %YLW%17.%RST% Impressoras na rede: IP e Wi-Fi
echo   %YLW%18.%RST% Senha do Wi-Fi deste PC
echo   %YLW%19.%RST% RELATORIO COMPLETO (estado atual de tudo, sem testes)
echo   %YLW%20.%RST% QR code da impressora (gerenciar pelo celular)
echo   %YLW%21.%RST% Instalar / atualizar o motor EWR
echo   %YLW%22.%RST% Aguardar a impressora LIGAR (diagnostico na primeira resposta)
echo   %YLW%23.%RST% Checar versao e ver o que mudou (atualiza se quiser)
echo    %COR_PRI%F.%RST% %T_TROCA%
echo.
echo %COR_SEC%  [DESCONECTAR]%RST%
echo    %GRY%0.%RST% Sair
echo.
echo %COR_PRI%%TRACO%%RST%
set "OPCAO="
set /p "OPCAO=%WHT%  root@fix-printer:~$ %COR_PRI%Escolha uma opcao: %RST%"

if "%OPCAO%"=="1" goto LISTAR
if "%OPCAO%"=="2" goto PADRAO
if "%OPCAO%"=="3" goto DRIVERS
if "%OPCAO%"=="4" goto SPOOLER
if "%OPCAO%"=="5" goto FILA
if "%OPCAO%"=="6" goto JANELA_FILA
if "%OPCAO%"=="7" goto TESTE
if "%OPCAO%"=="8" goto EWR_LISTAR
if "%OPCAO%"=="9" goto EWR_STATUS
if "%OPCAO%"=="10" goto EWR_MANUT
if "%OPCAO%"=="11" goto EWR_DIAG
if "%OPCAO%"=="12" goto EWR_CODIGO
if "%OPCAO%"=="13" goto EWR_RESET
if "%OPCAO%"=="14" goto PAINEL
if "%OPCAO%"=="15" goto RAPIDA
if "%OPCAO%"=="16" goto EWR_MONITOR
if "%OPCAO%"=="17" goto EWR_REDE
if "%OPCAO%"=="18" goto SENHA_WIFI
if "%OPCAO%"=="19" goto EWR_RELATORIO
if "%OPCAO%"=="20" goto QR_IMPRESSORA
if "%OPCAO%"=="21" goto EWR_ATUALIZAR
if "%OPCAO%"=="22" goto EWR_LIGAR
if "%OPCAO%"=="23" goto EWR_VERSAO
if /i "%OPCAO%"=="F" goto SELECAO_CORPO
if "%OPCAO%"=="0" goto SAIR

if "%NEUTRO%"=="1" (echo %YLW%  Opcao nao existe. Olhe o menu de novo.%RST%) else (echo %RED%  [REBECCA // Edgerunners]: "Essa opcao nao existe, choom. Olha o menu de novo."%RST%)
timeout /t 2 >nul
goto MENU

:: ---------------------------------------------------------------------------
:LISTAR
cls
call :BANNER "[1] DIAGNOSTICO // IMPRESSORAS CONECTADAS"
powershell -NoProfile -Command "Get-Printer | Format-Table Name, DriverName, PortName, PrinterStatus -AutoSize"
echo.
echo %MAG%  [JOHNNY SILVERHAND // CP2077]: "Se nao esta na lista, nao existe. Simples assim."%RST%
goto PAUSA

:PADRAO
cls
call :BANNER "[2] IMPRESSORA PADRAO"
powershell -NoProfile -Command "Get-CimInstance Win32_Printer -Filter 'Default=true' | Select-Object Name, PortName, PrinterStatus | Format-List"
goto PAUSA

:DRIVERS
cls
call :BANNER "[3] DRIVERS INSTALADOS"
powershell -NoProfile -Command "Get-PrinterDriver | Format-Table Name, MajorVersion, Manufacturer -AutoSize"
goto PAUSA

:: ---------------------------------------------------------------------------
:SPOOLER
cls
call :CHECAR_ADMIN
if errorlevel 1 goto PAUSA
call :BANNER "[4] %T_B4%"
net stop spooler /y
net start spooler
echo.
echo %GRN%  [OK] Servico de impressao reiniciado.%RST%
echo %CYN%  [V // CP2077]: "Tudo liso, Vik. Spooler de volta no ar."%RST%
goto PAUSA

:FILA
cls
call :CHECAR_ADMIN
if errorlevel 1 goto PAUSA
call :BANNER "[5] %T_B5%"
echo %YLW%  [1/3] Parando o Spooler...%RST%
net stop spooler /y >nul 2>&1
echo %YLW%  [2/3] Apagando trabalhos presos...%RST%
del /q /f "%SystemRoot%\System32\spool\PRINTERS\*.*" >nul 2>&1
echo %YLW%  [3/3] Iniciando o Spooler...%RST%
net start spooler >nul 2>&1
echo.
echo %GRN%  [OK] Fila limpa. Documentos pendentes foram removidos.%RST%
goto PAUSA

:JANELA_FILA
cls
call :BANNER "[6] FILA DE IMPRESSAO // JANELA"
set "IMPRESSORA="
for /f "usebackq delims=" %%p in (`powershell -NoProfile -Command "(Get-CimInstance Win32_Printer -Filter 'Default=true').Name"`) do set "IMPRESSORA=%%p"
if not defined IMPRESSORA (
    echo %RED%  [%T_ERRO%] Nenhuma impressora padrao encontrada.%RST%
    goto PAUSA
)
echo %COR_SEC%  Alvo:%RST% !IMPRESSORA!
powershell -NoProfile -Command "Get-PrintJob -PrinterName '!IMPRESSORA!' | Format-Table Id, DocumentName, UserName, JobStatus -AutoSize"
rundll32 printui.dll,PrintUIEntry /o /n "!IMPRESSORA!"
echo %GRN%  [OK] Janela da fila aberta.%RST%
goto PAUSA

:TESTE
cls
call :BANNER "[7] PAGINA DE TESTE"
set "IMPRESSORA="
for /f "usebackq delims=" %%p in (`powershell -NoProfile -Command "(Get-CimInstance Win32_Printer -Filter 'Default=true').Name"`) do set "IMPRESSORA=%%p"
if not defined IMPRESSORA (
    echo %RED%  [%T_ERRO%] Nenhuma impressora padrao encontrada.%RST%
    goto PAUSA
)
echo %COR_SEC%  Enviando pagina de teste para:%RST% !IMPRESSORA!
rundll32 printui.dll,PrintUIEntry /k /n "!IMPRESSORA!"
echo.
echo %GRN%  [OK] Pagina enviada. Confira a impressora.%RST%
goto PAUSA

:RAPIDA
cls
call :BANNER "[15] PROTOCOLO RAPIDO // 4 + 7"
call :SPOOLER_SILENCIOSO
goto TESTE

:PAINEL
start "" ms-settings:printers
echo %GRN%  [OK] Painel de impressoras aberto.%RST%
timeout /t 2 >nul
goto MENU

:: ---------------------------------------------------------------------------
:: Opcoes Epson (motor EWR). Cada uma apenas chama o ewr.exe; o EWR faz a
:: leitura, a confirmacao e a verificacao. Nada aqui responde "sim" por voce.
:EWR_LISTAR
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :BANNER "[8] EPSON // IMPRESSORAS USB E REDE"
"%EWR%" --list
goto PAUSA

:EWR_STATUS
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :BANNER "[9] EPSON // STATUS E CONTADORES"
"%EWR%" --status
goto PAUSA

:: [10] Manutencao: detecta o modelo e mostra so as opcoes que ele tem no banco do EWR.
:EWR_MANUT
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[10] EPSON // MANUTENCAO DA CABECA"
goto TEXTO_RECURSOS
call :: [16] Monitoramento: le o status em loop. Avisa erro ja presente na primeira leitura.
:EWR_MONITOR
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[16] EPSON // MONITORAMENTO DE ERROS"
call :: [22] Aguarda a impressora responder e mostra o diagnostico completo (erro de inicializacao).
:EWR_LIGAR
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[22] EPSON // AGUARDAR LIGAR A IMPRESSORA"
call :PERGUNTAR_IP
echo.
echo %GRY%  Ligue a impressora agora. Verifica a cada 2 s; ao responder, mostra o erro (se houver),%RST%
echo %GRY%  onde esta, a causa, a solucao e o historico de erros fatais. Depois segue monitorando.%RST%
echo %GRY%  Ctrl+C e N para cancelar.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao ligar %ARG_DIAG_IP%
goto PAUSA

:: [23] Checar versao, mostrar o que mudou e perguntar antes de atualizar.
:EWR_VERSAO
cls
call :BANNER "[23] FIX-PRINTER // VERSAO E ATUALIZACAO"
if not exist "%ATUAL%" (
    echo %RED%  FIX-PRINTER-ATUALIZAR.ps1 nao encontrado ao lado deste arquivo.%RST%
    goto PAUSA
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%ATUAL%" -Acao verificar
if errorlevel 10 (
    echo.
    set "RESP_ATUAL="
    set /p "RESP_ATUAL=%WHT%  Atualizar agora e reabrir? (S/N): %RST%"
    if /i "!RESP_ATUAL!"=="S" (
        start "FIX-PRINTER // ATUALIZANDO" powershell -NoExit -NoProfile -ExecutionPolicy Bypass -File "%ATUAL%" -Acao aplicar -Esperar -Reabrir "%~f0"
        exit
    )
)
goto PAUSA

call :: [19] Relatorio completo. Somente leitura; salva TXT e HTML em relatorios\ e abre o HTML.
:EWR_RELATORIO
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[19] EPSON // RELATORIO DA IMPRESSORA"
goto TEXTO_RELATORIO
call :: [21] Instala o motor EWR ou atualiza para a versao mais recente.
:EWR_ATUALIZAR
cls
call :BANNER "[21] MOTOR EWR // INSTALAR OU ATUALIZAR"
if not exist "%EWR_INST%" (
    echo %RED%  FIX-PRINTER-EWR.ps1 nao encontrado ao lado deste arquivo.%RST%
    goto PAUSA
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%EWR_INST%" -Acao atualizar
goto PAUSA

:: Oferece baixar o EWR do GitHub oficial. O instalador pergunta antes de baixar.
:INSTALAR_EWR
if not exist "%EWR_INST%" exit /b 1
echo %YLW%%LINHA%%RST%
echo %YLW%  MOTOR EWR NAO ENCONTRADO em %EWR%%RST%
echo %GRY%  O FIX-PRINTER pode baixar o EWR do repositorio oficial e verificar a origem.%RST%
echo %YLW%%LINHA%%RST%
powershell -NoProfile -ExecutionPolicy Bypass -File "%EWR_INST%" -Acao instalar
echo.
exit /b 0

:PAUSA_CURTA
echo %GRY%  Pressione qualquer tecla para ir ao menu...%RST%
pause >nul
exit /b 0

:: [20] QR code da impressora: abre no navegador, com o tema da corporacao, para o app (2.Q).
:QR_IMPRESSORA
cls
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[20] REDE // QR CODE DA IMPRESSORA"
echo %GRY%  Busca as Epson na rede ^(precisa do EWR^) ou aceita o IP digitado.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao qrcode
goto PAUSA

:TEXTO_RELATORIO
echo.
echo %GRY%  Lendo tinta, almofadas, erros e contadores. Somente leitura.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao relatorio %ARG_DIAG_IP%
goto PAUSA

:MONITOR_INTERVALO
set "INTERVALO="
set /p "INTERVALO=%WHT%  Intervalo em segundos (Enter = 20): %RST%"
if "!INTERVALO!"=="" set "INTERVALO=20"
echo.
echo %GRY%  Somente leitura. Pausa sozinho enquanto houver impressao na fila. Ctrl+C e N para voltar.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao monitor -Intervalo !INTERVALO! %ARG_DIAG_IP%
goto PAUSA

:: [17] Impressoras Epson na rede (IP) e Wi-Fi do PC.
:EWR_REDE
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[17] EPSON // IMPRESSORAS NA REDE"
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao rede
goto PAUSA

:: [18] Senha do Wi-Fi atual, lida do perfil salvo no Windows.
:SENHA_WIFI
cls
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[18] REDE // SENHA DO WI-FI DESTE PC"
echo %GRY%  A impressora nao informa a senha do Wi-Fi: ela vem do perfil salvo neste PC.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao senhawifi
goto PAUSA

:TEXTO_RECURSOS
echo.
echo %GRY%  Lendo o modelo da impressora...%RST%
for %%V in (MODELO JATOS NORMAL INTENSA CARGA ERRO) do set "REC_%%V="
for /f "usebackq tokens=1,* delims==" %%A in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao recursos %ARG_DIAG_IP%`) do set "REC_%%A=%%B"
if "!REC_MODELO!"=="" (
    echo %RED%  Modelo nao reconhecido pelo banco do EWR: opcoes de limpeza ocultas.%RST%
    if not "!REC_ERRO!"=="" echo %GRY%  Motivo: !REC_ERRO!%RST%
    goto PAUSA
)

:MANUT_MENU
echo.
echo %COR_SEC%  MODELO: !REC_MODELO!%RST%
echo %GRY%  Opcoes disponiveis para este modelo:%RST%
if "!REC_JATOS!"=="1" echo    %CYN%1.%RST% Verificacao de jatos ^(padrao de bicos^)
if "!REC_NORMAL!"=="1" echo    %YLW%2.%RST% Limpeza normal da cabeca
if "!REC_INTENSA!"=="1" echo    %YLW%3.%RST% Limpeza intensa da cabeca
if "!REC_CARGA!"=="1" echo    %MAG%4.%RST% Carga de tinta ^(power cleaning, gasta muita tinta^)
echo    %GRY%0.%RST% Voltar ao menu
if "!REC_JATOS!!REC_NORMAL!!REC_INTENSA!!REC_CARGA!"=="0000" echo %YLW%  Este modelo nao tem opcoes de limpeza no banco do EWR.%RST%
echo.
set "SUB="
set /p "SUB=%WHT%  Escolha: %RST%"
if "!SUB!"=="0" goto MENU
if "!SUB!"=="1" if "!REC_JATOS!"=="1" goto MANUT_JATOS
if "!SUB!"=="2" if "!REC_NORMAL!"=="1" goto MANUT_NORMAL
if "!SUB!"=="3" if "!REC_INTENSA!"=="1" goto MANUT_INTENSA
if "!SUB!"=="4" if "!REC_CARGA!"=="1" goto MANUT_CARGA
echo %RED%  Opcao indisponivel para este modelo.%RST%
goto MANUT_MENU

:MANUT_JATOS
echo %YLW%  Coloque papel comum. A impressora vai imprimir o padrao de bicos.%RST%
echo.
"%EWR%" %ARG_EWR_IP% --nozzle-check
goto PAUSA

:MANUT_NORMAL
echo %YLW%  Usa um pouco de tinta. Deixe a impressora ligada e com papel.%RST%
echo.
"%EWR%" %ARG_EWR_IP% --head-clean normal
goto PAUSA

:MANUT_INTENSA
echo %YLW%  Usa mais tinta que a limpeza normal.%RST%
echo.
"%EWR%" %ARG_EWR_IP% --head-clean strong
goto PAUSA

:MANUT_CARGA
echo %RED%  [ALERTA] Gasta MUITA tinta e enche a almofada rapido.%RST%
echo %YLW%  Use so se as limpezas normais nao resolveram.%RST%
echo.
"%EWR%" %ARG_EWR_IP% --power-clean
goto PAUSA

:: [11] Diagnostico: le status, tintas, almofadas e historico de erros fatais
:: e explica cada erro (onde, erro, causa e solucao). Somente leitura.
:EWR_DIAG
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[11] EPSON // DIAGNOSTICO DE ERROS"
call :PERGUNTAR_IP
echo.
echo %GRY%  Lendo status, tintas, almofadas e historico de erros. Somente leitura.%RST%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao diagnostico %ARG_DIAG_IP%
goto PAUSA

:: [12] Consulta de codigo (nao precisa da impressora conectada).
:EWR_CODIGO
cls
call :CHECAR_DIAG
if errorlevel 1 goto PAUSA
call :BANNER "[12] EPSON // CONSULTAR CODIGO DE ERRO"
echo %GRY%  Exemplos: E-11, W-01, I-22, 0x31, 0x000031, L1 a L7 ^(luzes^), RECOVERY%RST%
echo %GRY%  Deixe vazio para ver os padroes de luzes do painel.%RST%
echo.
set "CODIGO="
set /p "CODIGO=%WHT%  Codigo: %RST%"
echo.
if "!CODIGO!"=="" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao luzes
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%DIAG%" -Acao consultar -Codigo "!CODIGO!"
)
goto PAUSA

:: Pergunta o IP da impressora (vazio = USB) e monta os argumentos de rede.
:PERGUNTAR_IP
echo %CYN%  Impressora pela rede Wi-Fi? Digite o IP (ex.: 192.168.1.100).%RST%
echo %GRY%  Deixe vazio para usar o cabo USB.%RST%
set "IP_REDE="
set /p "IP_REDE=%WHT%  IP da impressora (Enter = USB): %RST%"
set "ARG_EWR_IP="
set "ARG_DIAG_IP="
if not "!IP_REDE!"=="" (
    set "ARG_EWR_IP=--ip !IP_REDE!"
    set "ARG_DIAG_IP=-Ip !IP_REDE!"
)
exit /b 0

:CHECAR_DIAG
if exist "%DIAG%" exit /b 0
echo %RED%  [%T_ERRO%] FIX-PRINTER-DIAG.ps1 nao encontrado em: %DIAG%%RST%
echo %YLW%  Mantenha FIX-PRINTER-DIAG.ps1 e epson-errors.json na mesma pasta deste arquivo.%RST%
exit /b 1

:EWR_RESET
cls
call :CHECAR_EWR
if errorlevel 1 goto PAUSA
echo %RED%%LINHA%%RST%
echo %RED%  [ZONA VERMELHA] RESET DAS ALMOFADAS DE RESIDUO // MOTOR EWR%RST%
echo %RED%%LINHA%%RST%
echo %WHT%  ATENCAO: isto grava o contador das almofadas de residuo da Epson.%RST%
echo %YLW%  Faca so se a almofada foi trocada ou esvaziada. Sem isso, a tinta pode vazar.%RST%
echo %YLW%  O EWR salva um backup do que altera e pede confirmacao antes de gravar.%RST%
if "%NEUTRO%"=="0" echo %MAG%  [ALT CUNNINGHAM]: "Mexer na EEPROM e atravessar a Blackwall. Tenha certeza."%RST%
echo %RED%%LINHA%%RST%
echo.
echo %CYN%  Impressora pela rede Wi-Fi? Digite o IP (ex.: 192.168.1.100).%RST%
echo %GRY%  Deixe vazio para usar o cabo USB.%RST%
set "IP_REDE="
set /p "IP_REDE=%WHT%  IP da impressora (Enter = USB): %RST%"
set "CONFIRMA="
set /p "CONFIRMA=%WHT%  Digite RESETAR para continuar (qualquer outra coisa cancela): %RST%"
if not "!CONFIRMA!"=="RESETAR" (
    echo %GRY%  Cancelado. Nada foi gravado.%RST%
    goto PAUSA
)
if "!IP_REDE!"=="" (
    "%EWR%"
) else (
    echo %CYN%  Usando a rede: !IP_REDE!%RST%
    "%EWR%" --ip !IP_REDE!
)
goto PAUSA

:CHECAR_EWR
if exist "%EWR%" exit /b 0
call :INSTALAR_EWR
if exist "%EWR%" exit /b 0
echo %RED%%LINHA%%RST%
echo %RED%  [%T_ERRO%] MOTOR EWR NAO ENCONTRADO%RST%
echo %RED%%LINHA%%RST%
echo %GRY%  Procurado em: %EWR%%RST%
echo.
echo %YLW%  Como instalar:%RST%
echo    %COR_PRI%1.%RST% Baixe o EWR somente em https://github.com/RxNaison/Epson-Waste-Reset/releases
echo    %COR_PRI%2.%RST% Verifique com: gh attestation verify EWR-*-win.zip -R RxNaison/Epson-Waste-Reset
echo    %COR_PRI%3.%RST% Extraia em uma pasta chamada EWR ao lado deste arquivo (ewr.exe + database.json)
echo.
echo %CYN%  [VIKTOR VEKTOR // CP2077]: "Sem o implante certo, nao tem como operar."%RST%
exit /b 1

:: ---------------------------------------------------------------------------
:CHECAR_ADMIN
net session >nul 2>&1
if not errorlevel 1 exit /b 0
echo %RED%%LINHA%%RST%
echo %RED%  [%T_ERRO%] ACESSO NEGADO%RST%
echo %CYN%  [SOLOMON REED // FIA - CP2077]:%RST%
echo %WHT%  "Sem credencial de Administrador voce nao passa nem da recepcao.%RST%
echo %WHT%   Feche e abra o FIX-PRINTER com 'Executar como administrador'."%RST%
if "%NEUTRO%"=="0" echo %MAG%  [SONGBIRD]: "Relaxa, choom. So elevar o privilegio que eu abro a porta."%RST%
echo %RED%%LINHA%%RST%
exit /b 1

:SPOOLER_SILENCIOSO
call :CHECAR_ADMIN
if errorlevel 1 exit /b 0
net stop spooler /y >nul 2>&1
net start spooler >nul 2>&1
echo %GRN%  [OK] Spooler reiniciado.%RST%
exit /b 0

:: ---------------------------------------------------------------------------
:: Cabecalho de modulo com fala sorteada (igual ao Show-BootBanner do CYBER-DECK)
:BANNER
set /a "QN=%RANDOM% %% 8"
echo %COR_PRI%%LINHA%%RST%
if "%NEUTRO%"=="1" (echo %COR_SEC%  %~1%RST%) else (echo %COR_SEC%  %~1 // FIX-PRINTER ENGINE%RST%)
if "%NEUTRO%"=="0" echo !QC%QN%!  !Q%QN%!%RST%
echo %COR_PRI%%LINHA%%RST%
echo.
exit /b 0

:LOGO
if "%NEUTRO%"=="1" (
    echo %COR_SEC%  FIX-PRINTER // REPARO DE IMPRESSORAS EPSON%RST%
    exit /b 0
)
echo %COR_SEC%   ______  _____ __   __      _____   _____   _____  _   _  _______  ______  _____%RST%
echo %COR_SEC%  ^|  ____^|^|_   _^|\ \ / /     ^|  __ \ ^|  __ \ ^|_   _^|^| \ ^| ^|^|__   __^|^|  ____^|^|  __ \%RST%
echo %COR_SEC%  ^| ^|__     ^| ^|   \ V /  ___ ^| ^|__) ^|^| ^|__) ^|  ^| ^|  ^|  \^| ^|   ^| ^|   ^| ^|__   ^| ^|__) ^|%RST%
echo %COR_SEC%  ^|  __^|    ^| ^|    ^> ^<  ^|___^|^|  ___/ ^|  _  /   ^| ^|  ^| . ` ^|   ^| ^|   ^|  __^|  ^|  _  /%RST%
echo %COR_SEC%  ^| ^|      _^| ^|_  / . \      ^| ^|     ^| ^| \ \  _^| ^|_ ^| ^|\  ^|   ^| ^|   ^| ^|____ ^| ^| \ \%RST%
echo %COR_SEC%  ^|_^|     ^|_____^|/_/ \_\     ^|_^|     ^|_^|  \_\^|_____^|^|_^| \_^|   ^|_^|   ^|______^|^|_^|  \_\%RST%
exit /b 0

:: Textos que mudam conforme o modo. Modo tematico: os nomes cyberpunk de sempre.
:DEFINIR_TEXTOS
if "%NEUTRO%"=="1" (
    set "COR_PRI=%WHT%"
    set "COR_SEC=%GRY%"
    set "CORPO_NOME=CONSOLE DE REPARO"
    set "CORPO_FRASE=Reparo e diagnostico de impressoras Epson."
    set "T_SEC1=DIAGNOSTICO // WINDOWS"
    set "T_SEC2=LIMPEZA E REPARO // WINDOWS"
    set "T_SEC3=EPSON // MOTOR EWR (USB E REDE)"
    set "T_SPOOL=Reiniciar servico de impressao (Spooler)"
    set "T_PURGE=Limpar fila de impressao travada"
    set "T_TROCA=Trocar tema (faccao ou sem tematica)"
    set "T_B4=REPARO // REINICIAR O SPOOLER"
    set "T_B5=REPARO // LIMPAR A FILA DE IMPRESSAO"
    set "T_ERRO=ERRO"
    set "T_SAIR=DESCONECTANDO DO FIX-PRINTER..."
) else (
    set "T_SEC1=DIAGNOSTICO DE CROMO // WINDOWS"
    set "T_SEC2=LIMPEZA DE ICE // REPARO WINDOWS"
    set "T_SEC3=NETRUNNING EPSON // MOTOR EWR (USB E REDE)"
    set "T_SPOOL=Reiniciar servico de impressao (Spooler - Reboot Neural)"
    set "T_PURGE=Limpar fila de impressao travada (Purgar ICE)"
    set "T_TROCA=Trocar faccao / tema"
    set "T_B4=REPARO // REBOOT NEURAL DO SPOOLER"
    set "T_B5=REPARO // PURGANDO ICE DA FILA DE IMPRESSAO"
    set "T_ERRO=ERRO DE ICE"
    set "T_SAIR=DESCONECTANDO DO FIX-PRINTER... LINK NEURAL ENCERRADO"
)
exit /b 0

:PAUSA
echo.
echo %COR_PRI%%TRACO%%RST%
echo %GRY%  Pressione uma tecla para voltar ao menu...%RST%
pause >nul
goto MENU

:SAIR
cls
echo %COR_PRI%%LINHA%%RST%
echo %COR_SEC%  %T_SAIR%%RST%
if "%NEUTRO%"=="0" echo %YLW%  [JACKIE WELLES // CP2077]: "Nos vemos nas grandes ligas, mano."%RST%
echo %COR_PRI%%LINHA%%RST%
timeout /t 2 >nul
exit /b 0
