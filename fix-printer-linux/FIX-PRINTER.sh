#!/usr/bin/env bash
# ============================================================================
# FIX-PRINTER // CONSOLE DE REPARO DE IMPRESSORAS (Linux)
# Mesma estetica do FIX-PRINTER.bat: menu numerado, faccoes, falas.
# Impressoras do sistema pelo CUPS; Epson pelo motor EWR (RxNaison, Apache 2.0),
# que este script baixa do GitHub oficial na primeira vez, se voce aceitar.
# Requer: bash, python3, curl (ou wget), tar. Opcional: gh (verificar a origem).
# ============================================================================
set -u

PASTA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EWR_DIR="$PASTA/EWR"
DIAG="$PASTA/fixprinter_diag.py"
EWR_REPO="RxNaison/Epson-Waste-Reset"
TEMA_ARQ="${TMPDIR:-/tmp}/cyberdeck_active_theme.txt"
# Modo sem tematica: se existir o arquivo modo-neutro.txt nesta pasta, abre sem personagens e sem o visual cyberpunk.
MODO_NEUTRO_ARQ="$PASTA/modo-neutro.txt"
NEUTRO=0
[ -f "$MODO_NEUTRO_ARQ" ] && NEUTRO=1

# ---- Cores ------------------------------------------------------------------
E=$'\e'
RST="$E[0m"; RED="$E[91m"; GRN="$E[92m"; YLW="$E[93m"; BLU="$E[94m"
MAG="$E[95m"; CYN="$E[96m"; WHT="$E[97m"; GRY="$E[90m"
LINHA="=========================================================================="

FALAS=(
  "${YLW}[JACKIE WELLES // CP2077]: \"Aeh, choom. Bora fazer essa impressora voltar a viver.\""
  "${RED}[JOHNNY SILVERHAND // CP2077]: \"Acorda, Samurai. Temos uma impressora pra domar.\""
  "${YLW}[DAVID MARTINEZ // Edgerunners]: \"Sandevistan ligado. Essa fila vai andar rapido.\""
  "${CYN}[LUCY // Edgerunners]: \"Acesso root confirmado. Nenhum ICE entre voce e o cabecote.\""
  "${GRN}[VIKTOR VEKTOR // CP2077]: \"Tudo pronto na bancada. Vamos cuidar desse cromo.\""
  "${YLW}[MISTY OLSZEWSKI // CP2077]: \"Cada impressora tem uma historia. Vamos ouvir a dela.\""
)

aplicar_neutro() {
  NEUTRO=1
  COR_PRI="$WHT"; COR_SEC="$GRY"; CORPO_NOME="CONSOLE DE REPARO"; CORPO_KEY="neutro"
}

aplicar_corpo() {
  NEUTRO=0
  [ -f "$MODO_NEUTRO_ARQ" ] && rm -f "$MODO_NEUTRO_ARQ"
  case "$1" in
    arasaka)  COR_PRI="$RED"; COR_SEC="$WHT"; CORPO_NOME="ARASAKA CORP // PROTOCOLO DE SEGURANCA" ;;
    militech) COR_PRI="$YLW"; COR_SEC="$WHT"; CORPO_NOME="MILITECH ARMAMENTS // LINK TATICO" ;;
    kangtao)  COR_PRI="$CYN"; COR_SEC="$GRN"; CORPO_NOME="KANG TAO SMART-TECH // NEURAL LINK" ;;
    netwatch) COR_PRI="$MAG"; COR_SEC="$BLU"; CORPO_NOME="NETWATCH BLACKWALL // CONTENCAO" ;;
    trauma)   COR_PRI="$GRN"; COR_SEC="$WHT"; CORPO_NOME="TRAUMA TEAM INTERNATIONAL // PLANO PLATINA" ;;
    *)        COR_PRI="$YLW"; COR_SEC="$CYN"; CORPO_NOME="AFTERLIFE EDGERUNNERS // SUBMUNDO"; set -- afterlife ;;
  esac
  CORPO_KEY="$1"
}

logo() {
  if [ "$NEUTRO" = 1 ]; then echo "${COR_SEC}  FIX-PRINTER // REPARO DE IMPRESSORAS EPSON${RST}"; return; fi
  echo "${COR_SEC}   ______  _____ __   __      _____   _____   _____  _   _  _______  ______  _____${RST}"
  echo "${COR_SEC}  |  ____||_   _|\\ \\ / /     |  __ \\ |  __ \\ |_   _|| \\ | ||__   __||  ____||  __ \\${RST}"
  echo "${COR_SEC}  | |__     | |   \\ V /  ___ | |__) || |__) |  | |  |  \\| |   | |   | |__   | |__) |${RST}"
  echo "${COR_SEC}  |  __|    | |    > <  |___||  ___/ |  _  /   | |  | . \` |   | |   |  __|  |  _  /${RST}"
  echo "${COR_SEC}  | |      _| |_  / . \\      | |     | | \\ \\  _| |_ | |\\  |   | |   | |____ | | \\ \\${RST}"
  echo "${COR_SEC}  |_|     |_____|/_/ \\_\\     |_|     |_|  \\_\\|_____||_| \\_|   |_|   |______||_|  \\_\\${RST}"
}

banner() {
  clear
  echo "${COR_PRI}${LINHA}${RST}"
  if [ "$NEUTRO" = 1 ]; then
    echo "${COR_SEC}  $1${RST}"
  else
    echo "${COR_SEC}  $1 // FIX-PRINTER ENGINE${RST}"
    echo "  ${FALAS[$((RANDOM % ${#FALAS[@]}))]}${RST}"
  fi
  echo "${COR_PRI}${LINHA}${RST}"
  echo
}

pausa() { echo; read -r -p "${GRY}  Pressione ENTER para voltar ao menu...${RST}" _; }

selecao_corpo() {
  clear
  echo "${COR_PRI}${LINHA}${RST}"; logo; echo "${COR_PRI}${LINHA}${RST}"
  echo "${CYN}  FIX-PRINTER v2.0 (Linux) // CONSOLE DE REPARO DE IMPRESSORAS // MOTOR EWR${RST}"
  echo "${COR_PRI}${LINHA}${RST}"
  echo
  echo "${WHT}  SELECIONE SEU PROTOCOLO CORPORATIVO / FACCAO:${RST}"
  echo
  echo "  ${RED}[1] ARASAKA CORP${RST}"
  echo "  ${YLW}[2] MILITECH${RST}"
  echo "  ${CYN}[3] KANG TAO${RST}"
  echo "  ${MAG}[4] NETWATCH${RST}"
  echo "  ${YLW}[5] AFTERLIFE${RST}"
  echo "  ${GRN}[6] TRAUMA TEAM${RST}"
  echo "  ${WHT}[N] SEM TEMATICA${RST}  ${GRY}(sem personagens, falas nem faccoes)${RST}"
  echo
  read -r -p "${WHT}  Faccao [1-6] ou N (ENTER = manter $( [ "$NEUTRO" = 1 ] && echo SEM TEMATICA || echo "${CORPO_KEY^^}" )): ${RST}" f
  case "${f^^}" in
    1) aplicar_corpo arasaka ;; 2) aplicar_corpo militech ;; 3) aplicar_corpo kangtao ;;
    4) aplicar_corpo netwatch ;; 5) aplicar_corpo afterlife ;; 6) aplicar_corpo trauma ;;
    N) aplicar_neutro; echo "neutro" > "$MODO_NEUTRO_ARQ" ;;
  esac
  [ "$NEUTRO" = 1 ] || echo "$CORPO_KEY" > "$TEMA_ARQ" 2>/dev/null
}

# ---- Motor EWR: localizar, permissao USB, instalar ------------------------------

ewr_bin() {
  if [ -x "$EWR_DIR/ewr" ]; then echo "$EWR_DIR/ewr"; return 0; fi
  command -v ewr 2>/dev/null && return 0
  return 1
}

tem_regra_udev() {
  ls /etc/udev/rules.d/*ewr*.rules /usr/lib/udev/rules.d/*ewr*.rules /lib/udev/rules.d/*ewr*.rules >/dev/null 2>&1
}

# Comando do EWR em EWR_RUN (array). USB sem regra udev precisa de root; rede nao.
montar_ewr() {
  local ip="${1:-}" bin
  bin="$(ewr_bin)" || return 1
  EWR_RUN=("$bin")
  if [ -z "$ip" ] && [ "$(id -u)" -ne 0 ] && ! tem_regra_udev; then
    EWR_RUN=(sudo "$bin")
    # Pede a senha agora: o diagnostico chama o EWR sem teclado (stdin fechado).
    echo "${GRY}  Cabo USB sem regra udev: o EWR precisa de root (sudo).${RST}"
    sudo -v || return 1
  fi
  export FIXPRINTER_EWR
  FIXPRINTER_EWR="$(printf '%q ' "${EWR_RUN[@]}")"
}

baixar() { # url destino
  if command -v curl >/dev/null; then curl -fsSL -H "User-Agent: FIX-PRINTER" -o "$2" "$1"
  else wget -q --header="User-Agent: FIX-PRINTER" -O "$2" "$1"; fi
}

sufixo_arquitetura() {
  case "$(uname -m)" in
    x86_64|amd64)          echo "-linux.tar.gz" ;;
    aarch64|arm64)         echo "-linux-aarch64.tar.gz" ;;
    armv7l|armv6l|armhf)   echo "-linux-armhf.tar.gz" ;;
    *) return 1 ;;
  esac
}

# Baixa do GitHub oficial, verifica (gh) e instala em ./EWR. $1 = "atualizar" para so instalar se houver nova.
instalar_ewr() {
  local modo="${1:-instalar}" sufixo tmp info tag nome url tamanho atual
  if ! sufixo="$(sufixo_arquitetura)"; then
    echo "${RED}  Arquitetura $(uname -m) sem pacote do EWR. Compile pelo README do EWR.${RST}"; return 1
  fi
  command -v python3 >/dev/null || { echo "${RED}  Falta o python3.${RST}"; return 1; }
  tmp="$(mktemp -d)"
  echo "${GRY}  Consultando a ultima versao em github.com/${EWR_REPO} ...${RST}"
  if ! baixar "https://api.github.com/repos/${EWR_REPO}/releases/latest" "$tmp/rel.json"; then
    echo "${RED}  Sem acesso ao GitHub. Confira a internet.${RST}"; rm -rf "$tmp"; return 1
  fi
  info="$(python3 - "$tmp/rel.json" "$sufixo" "$EWR_REPO" <<'PY'
import json, sys
rel = json.load(open(sys.argv[1]))
tag = rel["tag_name"]
nome = "EWR-" + tag + sys.argv[2]
for a in rel.get("assets", []):
    url = a["browser_download_url"]
    if a["name"] == nome and url.startswith("https://github.com/%s/releases/download/" % sys.argv[3]):
        print(tag, nome, url, a["size"])
        break
PY
)"
  if [ -z "$info" ]; then echo "${RED}  Arquivo EWR-*${sufixo} nao encontrado na ultima versao.${RST}"; rm -rf "$tmp"; return 1; fi
  read -r tag nome url tamanho <<<"$info"
  atual="$(cat "$EWR_DIR/versao.txt" 2>/dev/null || true)"
  echo "  Instalada: ${atual:-nenhuma}   Ultima: $tag"
  if [ "$modo" = "atualizar" ] && [ "$atual" = "$tag" ] && [ -x "$EWR_DIR/ewr" ]; then
    echo "${GRN}  [OK] O EWR ja esta na versao mais recente.${RST}"; rm -rf "$tmp"; return 0
  fi
  read -r -p "${WHT}  Baixar $nome ($((tamanho / 1024)) KB) de github.com/${EWR_REPO} e instalar em ./EWR? [S/N] ${RST}" r
  [[ "$r" =~ ^[sS] ]] || { echo "${GRY}  Cancelado. Nada foi baixado.${RST}"; rm -rf "$tmp"; return 1; }

  echo "${GRY}  Baixando $nome ...${RST}"
  if ! baixar "$url" "$tmp/$nome" || [ "$(stat -c %s "$tmp/$nome")" != "$tamanho" ]; then
    echo "${RED}  Download falhou ou veio incompleto.${RST}"; rm -rf "$tmp"; return 1
  fi
  if command -v gh >/dev/null && gh attestation verify "$tmp/$nome" -R "$EWR_REPO" >/dev/null 2>&1; then
    echo "${GRN}  [OK] Origem verificada: gerado pelo repositorio oficial.${RST}"
  elif command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    echo "${RED}  A verificacao de origem FALHOU. Arquivo descartado, nada instalado.${RST}"; rm -rf "$tmp"; return 1
  else
    echo "${YLW}  [AVISO] Nao deu para verificar a origem: falta a GitHub CLI (gh) ou o login (gh auth login).${RST}"
    read -r -p "${WHT}  Instalar mesmo assim? Veio do GitHub oficial do EWR, mas nao foi verificado. [S/N] ${RST}" r
    [[ "$r" =~ ^[sS] ]] || { echo "${GRY}  Cancelado. Nada foi instalado.${RST}"; rm -rf "$tmp"; return 1; }
  fi
  mkdir -p "$tmp/x" "$EWR_DIR"
  tar -xzf "$tmp/$nome" -C "$tmp/x"
  local exe; exe="$(find "$tmp/x" -type f -name ewr | head -n1)"
  if [ -z "$exe" ]; then echo "${RED}  ewr nao encontrado dentro de $nome.${RST}"; rm -rf "$tmp"; return 1; fi
  cp -f "$(dirname "$exe")"/* "$EWR_DIR"/
  chmod +x "$EWR_DIR/ewr"
  echo "$tag" > "$EWR_DIR/versao.txt"
  echo "${GRN}  [OK] EWR $tag instalado em $EWR_DIR${RST}"
  local regra; regra="$(find "$tmp/x" -type f -name '*ewr*.rules' | head -n1)"
  if [ -n "$regra" ] && ! tem_regra_udev; then
    echo "${GRY}  O pacote traz uma regra udev: com ela o USB funciona sem sudo a cada uso.${RST}"
    read -r -p "${WHT}  Instalar a regra em /etc/udev/rules.d (pede sudo)? [S/N] ${RST}" r
    if [[ "$r" =~ ^[sS] ]]; then
      sudo cp "$regra" /etc/udev/rules.d/ && sudo udevadm control --reload-rules && sudo udevadm trigger \
        && echo "${GRN}  [OK] Regra instalada. Desconecte e conecte o cabo da impressora.${RST}"
    fi
  elif ! tem_regra_udev; then
    echo "${GRY}  Pelo cabo USB o FIX-PRINTER vai chamar o EWR com sudo (acesso USB direto exige root).${RST}"
  fi
  rm -rf "$tmp"
}

checar_ewr() {
  ewr_bin >/dev/null && return 0
  echo "${YLW}${LINHA}${RST}"
  echo "${YLW}  MOTOR EWR NAO ENCONTRADO${RST}"
  echo "${GRY}  O FIX-PRINTER pode baixar o EWR do repositorio oficial e verificar a origem.${RST}"
  echo "${YLW}${LINHA}${RST}"
  instalar_ewr
  ewr_bin >/dev/null
}

checar_diag() {
  command -v python3 >/dev/null || { echo "${RED}  Falta o python3 (sudo apt install python3).${RST}"; return 1; }
  [ -f "$DIAG" ] || { echo "${RED}  fixprinter_diag.py nao encontrado em $PASTA.${RST}"; return 1; }
}

diag() { python3 "$DIAG" "$@"; }

perguntar_ip() {
  echo "${CYN}  Impressora pela rede Wi-Fi? Digite o IP (ex.: 192.168.1.100).${RST}"
  echo "${GRY}  Deixe vazio para usar o cabo USB.${RST}"
  read -r -p "${WHT}  IP da impressora (ENTER = USB): ${RST}" IP_REDE
  ARG_IP=(); [ -n "$IP_REDE" ] && ARG_IP=(--ip "$IP_REDE")
}

# ---- Opcoes do CUPS (sistema) ----------------------------------------------------

op_listar()   { banner "[01] CUPS // IMPRESSORAS E STATUS"; lpstat -p 2>&1 || echo "${RED}  CUPS nao encontrado.${RST}"; }
op_padrao()   { banner "[02] CUPS // IMPRESSORA PADRAO"; lpstat -d 2>&1; }
op_disp()     { banner "[03] CUPS // FILAS E ENDERECOS"; lpstat -v 2>&1; }
op_cups()     { banner "[04] CUPS // REINICIAR SERVICO"; sudo systemctl restart cups && echo "${GRN}  [OK] CUPS reiniciado.${RST}"; }
op_limpar()   {
  banner "[05] CUPS // LIMPAR FILA TRAVADA"
  echo "${YLW}  Os documentos que ainda estao na fila serao perdidos.${RST}"
  read -r -p "${WHT}  Cancelar TODOS os trabalhos? [S/N] ${RST}" r
  [[ "$r" =~ ^[sS] ]] && { cancel -a 2>/dev/null || sudo cancel -a; } && echo "${GRN}  [OK] Fila limpa.${RST}"
}
op_fila()     { banner "[06] CUPS // FILA DE IMPRESSAO"; lpstat -o 2>&1; [ -z "$(lpstat -o 2>/dev/null)" ] && echo "  Nenhum trabalho na fila."; }
op_teste()    {
  banner "[07] CUPS // PAGINA DE TESTE"
  local f=/usr/share/cups/data/testprint
  [ -f "$f" ] || { echo "${RED}  Pagina de teste do CUPS nao encontrada.${RST}"; return; }
  lp "$f" && echo "${GRN}  [OK] Enviada para a impressora padrao.${RST}"
}

# ---- Opcoes do EWR -----------------------------------------------------------------

op_ewr_list()   { banner "[08] EPSON // IMPRESSORAS USB E REDE"; checar_ewr || return; montar_ewr ""; "${EWR_RUN[@]}" --list; }
op_ewr_status() { banner "[09] EPSON // STATUS E CONTADORES"; checar_ewr || return; perguntar_ip; montar_ewr "$IP_REDE"; "${EWR_RUN[@]}" "${ARG_IP[@]}" --status; }

op_manut() {
  banner "[10] EPSON // MANUTENCAO DA CABECA"
  checar_ewr || return; checar_diag || return
  perguntar_ip; montar_ewr "$IP_REDE"
  echo; echo "${GRY}  Lendo o modelo da impressora...${RST}"
  local MODELO="" JATOS=0 NORMAL=0 INTENSA=0 CARGA=0 ERRO=""
  while IFS='=' read -r k v; do
    case "$k" in MODELO|JATOS|NORMAL|INTENSA|CARGA|ERRO) printf -v "$k" '%s' "$v" ;; esac
  done < <(diag recursos "${ARG_IP[@]}")
  if [ -z "$MODELO" ]; then
    echo "${RED}  Modelo nao reconhecido pelo banco do EWR: opcoes de limpeza ocultas.${RST}"
    [ -n "$ERRO" ] && echo "${GRY}  Motivo: $ERRO${RST}"
    return
  fi
  echo; echo "${COR_SEC}  MODELO: $MODELO${RST}"; echo "${GRY}  Opcoes disponiveis para este modelo:${RST}"
  [ "$JATOS" = 1 ]   && echo "   ${COR_PRI}1.${RST} Verificacao de jatos (padrao de bicos)"
  [ "$NORMAL" = 1 ]  && echo "   ${COR_PRI}2.${RST} Limpeza normal da cabeca"
  [ "$INTENSA" = 1 ] && echo "   ${COR_PRI}3.${RST} Limpeza intensa da cabeca"
  [ "$CARGA" = 1 ]   && echo "   ${RED}4.${RST} Carga de tinta (gasta muita tinta)"
  echo "   ${COR_PRI}0.${RST} Voltar"
  read -r -p "${WHT}  Escolha: ${RST}" s
  case "$s" in
    1) [ "$JATOS" = 1 ]   && "${EWR_RUN[@]}" "${ARG_IP[@]}" --nozzle-check ;;
    2) [ "$NORMAL" = 1 ]  && "${EWR_RUN[@]}" "${ARG_IP[@]}" --head-clean normal ;;
    3) [ "$INTENSA" = 1 ] && "${EWR_RUN[@]}" "${ARG_IP[@]}" --head-clean strong ;;
    4) if [ "$CARGA" = 1 ]; then
         read -r -p "${YLW}  A carga gasta muita tinta e enche as almofadas. Continuar? [S/N] ${RST}" r
         [[ "$r" =~ ^[sS] ]] && "${EWR_RUN[@]}" "${ARG_IP[@]}" --power-clean
       fi ;;
  esac
}

op_diag()      { banner "[11] EPSON // DIAGNOSTICO DE ERROS"; checar_ewr || return; checar_diag || return; perguntar_ip; montar_ewr "$IP_REDE"; echo; diag diagnostico "${ARG_IP[@]}"; }
op_codigo()    {
  banner "[12] EPSON // CONSULTAR CODIGO DE ERRO"; checar_diag || return
  echo "${GRY}  Exemplos: E-11, W-01, I-22, 0x31, L1 a L7 (luzes), RECOVERY. Vazio = luzes do painel.${RST}"
  read -r -p "${WHT}  Codigo: ${RST}" c
  echo; if [ -z "$c" ]; then diag luzes; else diag consultar "$c"; fi
}
op_reset() {
  clear
  checar_ewr || return
  echo "${RED}${LINHA}${RST}"
  echo "${RED}  [ZONA VERMELHA] RESET DAS ALMOFADAS DE RESIDUO // MOTOR EWR${RST}"
  echo "${RED}${LINHA}${RST}"
  echo "${WHT}  ATENCAO: isto grava o contador das almofadas de residuo da Epson.${RST}"
  echo "${YLW}  Faca so se a almofada foi trocada ou esvaziada. Sem isso, a tinta pode vazar.${RST}"
  echo "${YLW}  O EWR salva um backup do que altera e pede confirmacao antes de gravar.${RST}"
  [ "$NEUTRO" = 1 ] || echo "${MAG}  [ALT CUNNINGHAM]: \"Mexer na EEPROM e atravessar a Blackwall. Tenha certeza.\"${RST}"
  echo "${RED}${LINHA}${RST}"; echo
  perguntar_ip
  read -r -p "${WHT}  Digite RESETAR para continuar (qualquer outra coisa cancela): ${RST}" conf
  [ "$conf" = "RESETAR" ] || { echo "${GRY}  Cancelado. Nada foi gravado.${RST}"; return; }
  montar_ewr "$IP_REDE"
  "${EWR_RUN[@]}" "${ARG_IP[@]}"
}
op_rapida()    { op_cups; op_teste; }
op_monitor()   {
  banner "[16] EPSON // MONITORAMENTO DE ERROS"; checar_ewr || return; checar_diag || return
  perguntar_ip; montar_ewr "$IP_REDE"
  read -r -p "${WHT}  Intervalo em segundos (ENTER = 20): ${RST}" iv
  echo; echo "${GRY}  Somente leitura. Espera enquanto houver impressao na fila. Ctrl+C para voltar.${RST}"; echo
  diag monitor "${ARG_IP[@]}" --intervalo "${iv:-20}"
}
# A busca na rede nao precisa de root: "rede" faz montar_ewr nao usar sudo.
op_rede()      { banner "[17] EPSON // IMPRESSORAS NA REDE"; checar_ewr || return; checar_diag || return; montar_ewr "rede"; diag rede; }
op_senha()     {
  banner "[18] REDE // SENHA DO WI-FI DESTE COMPUTADOR"; checar_diag || return
  echo "${GRY}  A impressora nao informa a senha do Wi-Fi: ela vem do NetworkManager deste computador.${RST}"; echo
  diag senhawifi
}
op_relatorio() {
  banner "[19] EPSON // RELATORIO COMPLETO"; checar_ewr || return; checar_diag || return
  perguntar_ip; montar_ewr "$IP_REDE"
  echo; echo "${GRY}  Lendo tinta, almofadas, erros e contadores. Somente leitura, nenhum teste.${RST}"; echo
  diag relatorio "${ARG_IP[@]}"
}
op_qr() {
  banner "[20] EPSON // QR CODE PARA O CELULAR"; checar_diag || return
  echo "${GRY}  Gera uma pagina com o QR da impressora no tema da faccao. O app FIX-PRINTER (2.Q) le e conecta.${RST}"; echo
  read -r -p "${WHT}  IP da impressora (ENTER = buscar na rede): ${RST}" ipqr
  if [ -z "$ipqr" ] && [ -n "$(ewr_bin)" ]; then montar_ewr "rede"; fi
  if [ -n "$ipqr" ]; then diag qrcode --ip "$ipqr"; else diag qrcode; fi
}
op_ligar() {
  banner "[22] EPSON // AGUARDAR LIGAR A IMPRESSORA"; checar_ewr || return; checar_diag || return
  perguntar_ip; montar_ewr "$IP_REDE"
  echo; echo "${GRY}  Ligue a impressora agora. Verifica a cada 2 s; ao responder, mostra o erro (se houver),${RST}"
  echo "${GRY}  onde esta, a causa, a solucao e o historico de erros fatais. Depois segue monitorando.${RST}"; echo
  diag ligar "${ARG_IP[@]}"
}
op_instalar()  { banner "[21] MOTOR EWR // INSTALAR OU ATUALIZAR"; instalar_ewr atualizar; }

# ---- Versao e atualizacao (GitHub) -------------------------------------------------

# Ao abrir: checa a versao no GitHub. Se houver nova, atualiza e reabre sozinho.
atualizar_ao_abrir() {
  [ "${1:-}" = "--depois-atualizar" ] && return 0
  command -v python3 >/dev/null 2>&1 || return 0
  python3 "$DIAG" verificar >/dev/null 2>&1
  if [ $? -eq 10 ]; then
    echo "${YLW}  Nova versao encontrada. Atualizando e reabrindo sozinho...${RST}"
    if python3 "$DIAG" atualizar; then
      sleep 2
      exec bash "$PASTA/FIX-PRINTER.sh" --depois-atualizar
    fi
    sleep 3
  fi
}

op_versao() {
  banner "[23] FIX-PRINTER // VERSAO E ATUALIZACAO"
  command -v python3 >/dev/null 2>&1 || { echo "${RED}  python3 nao encontrado.${RST}"; return; }
  python3 "$DIAG" verificar
  if [ $? -eq 10 ]; then
    echo
    read -r -p "${WHT}  Atualizar agora e reabrir? (S/N): ${RST}" r
    if [[ "$r" =~ ^[sS] ]]; then
      if python3 "$DIAG" atualizar; then exec bash "$PASTA/FIX-PRINTER.sh" --depois-atualizar; fi
    fi
  fi
}

# ---- Menu ------------------------------------------------------------------------

menu() {
  while true; do
    clear
    echo "${COR_PRI}${LINHA}${RST}"; logo; echo "${COR_PRI}${LINHA}${RST}"
    echo "${COR_SEC}  [${CORPO_NOME}]${RST}"
    [ "$NEUTRO" = 1 ] || echo "  ${FALAS[$((RANDOM % ${#FALAS[@]}))]}${RST}"
    echo "${COR_PRI}${LINHA}${RST}"
    echo "${WHT}  [IMPRESSORAS DO SISTEMA - CUPS]${RST}"
    echo "   ${COR_PRI}1.${RST} Listar impressoras e status        ${COR_PRI}5.${RST} Limpar fila travada"
    echo "   ${COR_PRI}2.${RST} Impressora padrao                  ${COR_PRI}6.${RST} Ver fila de impressao"
    echo "   ${COR_PRI}3.${RST} Filas e enderecos                  ${COR_PRI}7.${RST} Imprimir pagina de teste"
    echo "   ${COR_PRI}4.${RST} Reiniciar o CUPS (sudo)           ${COR_PRI}15.${RST} Rotina rapida (4 + 7)"
    echo "${WHT}  [EPSON - MOTOR EWR]${RST}"
    echo "   ${COR_PRI}8.${RST} Listar Epson USB e rede            ${COR_PRI}16.${RST} Monitorar erros em tempo real"
    echo "   ${COR_PRI}9.${RST} Status e contadores de tinta       ${COR_PRI}17.${RST} Impressoras na rede: IP e Wi-Fi"
    echo "  ${COR_PRI}10.${RST} Manutencao da cabeca (por modelo)  ${COR_PRI}18.${RST} Senha do Wi-Fi deste computador"
    echo "  ${COR_PRI}11.${RST} Diagnostico de erros               ${COR_PRI}19.${RST} RELATORIO COMPLETO (sem testes)"
    echo "  ${COR_PRI}12.${RST} Consultar codigo / luzes           ${COR_PRI}20.${RST} QR code para o celular"
    echo "  ${RED}13.${RST} ${RED}Resetar almofadas de residuo${RST}       ${COR_PRI}21.${RST} Instalar / atualizar o motor EWR"
    echo "  ${COR_PRI}22.${RST} Aguardar a impressora LIGAR (diagnostico)"
    echo "  ${COR_PRI}23.${RST} Checar versao e ver o que mudou"
    echo "   ${COR_PRI}F.${RST} Trocar tema (faccao ou sem tematica)  ${COR_PRI}0.${RST} Sair"
    echo
    read -r -p "${WHT}  Opcao: ${RST}" op
    case "${op^^}" in
      1) op_listar ;; 2) op_padrao ;; 3) op_disp ;; 4) op_cups ;; 5) op_limpar ;; 6) op_fila ;; 7) op_teste ;;
      8) op_ewr_list ;; 9) op_ewr_status ;; 10) op_manut ;; 11) op_diag ;; 12) op_codigo ;; 13) op_reset ;;
      15) op_rapida ;; 16) op_monitor ;; 17) op_rede ;; 18) op_senha ;; 19) op_relatorio ;; 20) op_qr ;; 21) op_instalar ;; 22) op_ligar ;; 23) op_versao ;;
      F) selecao_corpo; continue ;;
      0) if [ "$NEUTRO" = 1 ]; then echo "${COR_PRI}  Desconectando. Ate a proxima.${RST}"; else echo "${COR_PRI}  Desconectando... ate a proxima, choom.${RST}"; fi; exit 0 ;;
      *) continue ;;
    esac
    pausa
  done
}

# ---- Inicio ----------------------------------------------------------------------

atualizar_ao_abrir "${1:-}"
if [ "$NEUTRO" = 1 ]; then
  aplicar_neutro
else
  aplicar_corpo "$(tr -d '[:space:]' < "$TEMA_ARQ" 2>/dev/null || echo afterlife)"
  selecao_corpo
fi
if ! ewr_bin >/dev/null; then
  checar_ewr || true
  pausa
fi
menu
