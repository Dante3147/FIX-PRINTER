#!/usr/bin/env python3
# ============================================================================
# FIX-PRINTER // DIAGNOSTICO EPSON (Linux)
# Mesmas regras do FIX-PRINTER-DIAG.ps1 do Windows. Usado pelo FIX-PRINTER.sh.
# So le a impressora: nada aqui grava nela.
#
#   recursos    [--ip X]   linhas CHAVE=VALOR com as limpezas do modelo (para o .sh)
#   diagnostico [--ip X]   erro atual, tintas, almofadas e historico de erros fatais
#   consultar CODIGO       explica E-11, W-01, I-22, 0x31, L5, RECOVERY...
#   luzes                  padroes de luzes do painel
#   rede                   Epson na rede (IP) e Wi-Fi deste computador
#   senhawifi              senha do Wi-Fi atual (NetworkManager; pode pedir sudo)
#   estado      [--ip X]   uma leitura: FALHA= ERRO= ESTADO= MODELO=
#   monitor     [--ip X] [--intervalo S]   le o status em loop (Ctrl+C para sair)
#   relatorio   [--ip X]   relatorio completo (sem testes); salva TXT e HTML
#   qrcode      [--ip X]   pagina com o QR da impressora no tema da faccao (navegador)
#   ligar       [--ip X]   espera a impressora responder e mostra o diagnostico completo
#   verificar                 compara a versao com o GitHub e lista o que mudou (0 em dia, 10 nova, 1 sem conexao)
#   atualizar                 baixa a versao nova do GitHub e substitui os arquivos desta pasta (EWR e relatorios ficam)
#
# O comando do EWR vem da variavel FIXPRINTER_EWR (ex.: "sudo /caminho/ewr").
# ============================================================================
import argparse
import datetime
import html
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
import tempfile
import urllib.request
import zipfile

PASTA = os.path.dirname(os.path.abspath(__file__))
RELATORIOS = os.path.join(PASTA, "relatorios")


# ---- Motor EWR ---------------------------------------------------------------

def ewr_cmd():
    env = os.environ.get("FIXPRINTER_EWR", "").strip()
    if env:
        return shlex.split(env)
    local = os.path.join(PASTA, "EWR", "ewr")
    if os.path.isfile(local):
        return [local]
    achado = shutil.which("ewr")
    if achado:
        return [achado]
    raise RuntimeError("Motor EWR nao encontrado. Use a opcao de instalar o EWR no menu.")


def ewr_json(args):
    """Roda o EWR com --json e devolve a linha "result" como dict."""
    cmd = ewr_cmd()
    exe = next((c for c in cmd if "/" in c or os.path.sep in c), cmd[-1])
    cwd = os.path.dirname(exe) if os.path.isfile(exe) else None
    proc = subprocess.run(cmd + list(args) + ["--json"], stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=cwd)
    result = None
    for linha in proc.stdout.decode("utf-8", "replace").splitlines():
        linha = linha.strip()
        if not linha.startswith("{"):
            continue
        try:
            obj = json.loads(linha)
        except ValueError:
            continue
        if obj.get("type") == "result":
            result = obj
    if result is None:
        raise RuntimeError("O EWR nao devolveu resultado. Veja ewr_trace.log na pasta do EWR.")
    return result


def falha_leitura(st, via):
    """None se a impressora respondeu; senao o texto da falha.
    Desligada ou fora da rede, o EWR devolve ok=false com data preenchido e printer=null
    (docs/json-output.md), nao um data vazio."""
    d = (st or {}).get("data") or {}
    if d.get("printer"):
        return None
    motivo = ((st or {}).get("error") or "a impressora nao respondeu").strip()
    if not motivo.endswith((".", "?", "!")):
        motivo += "."
    return "Nao consegui ler a impressora (%s): %s Ela esta ligada e conectada?" % (via, motivo)


def via_texto(ip):
    return "rede " + ip.strip() if ip else "USB"


def args_rede(ip):
    return ["--ip", ip.strip()] if ip else []


# ---- Banco do EWR: o que o modelo tem ----------------------------------------

def caminho_db():
    cmd = ewr_cmd()
    exe = next((c for c in cmd if "/" in c or os.path.sep in c), None)
    candidatos = []
    if exe:
        candidatos.append(os.path.join(os.path.dirname(exe), "database.json"))
    candidatos += [os.path.join(PASTA, "EWR", "database.json"),
                   "/usr/share/ewr/database.json", "/usr/local/share/ewr/database.json"]
    for c in candidatos:
        if os.path.isfile(c):
            return c
    return None


def recursos_modelo(modelo):
    r = {"Modelo": modelo or "", "Conhecido": False, "Jatos": False, "Normal": False, "Intensa": False, "Carga": False}
    db_path = caminho_db()
    if not modelo or not db_path:
        return r
    with open(db_path, encoding="utf-8") as f:
        db = json.load(f)
    entrada = (db.get("models") or {}).get(modelo) or (db.get("keyless_models") or {}).get(modelo)
    if not entrada:
        return r
    if "spec" in entrada:
        entrada = (db.get("specs") or {}).get(entrada["spec"])
        if not entrada:
            return r
    r["Conhecido"] = True
    r["Jatos"] = True
    limpeza = entrada.get("cleaning") or {}
    niveis = set((limpeza.get("clean") or {}).keys())
    r["Normal"] = "normal" in niveis
    r["Intensa"] = "strong" in niveis
    r["Carga"] = bool(limpeza.get("charge"))
    return r


# ---- Catalogo de erros (epson-errors.json, o mesmo do Windows e do app) ------

_catalogo = None


def catalogo():
    global _catalogo
    if _catalogo is None:
        for c in (os.path.join(PASTA, "epson-errors.json"),
                  os.path.join(PASTA, "..", "fix-printer-windows", "epson-errors.json")):
            if os.path.isfile(c):
                with open(c, encoding="utf-8") as f:
                    _catalogo = json.load(f).get("erros", [])
                break
        else:
            raise RuntimeError("epson-errors.json nao encontrado ao lado do FIX-PRINTER.sh.")
    return _catalogo


def numero(texto):
    t = texto.strip().upper()
    if t.startswith("0X"):
        t = t[2:]
    return int(t, 16) if re.fullmatch(r"[0-9A-F]{1,8}", t) else None


def achar_erro(texto, tipos=()):
    alvo = texto.strip().upper()
    if not alvo:
        return []
    lista = [e for e in catalogo() if not tipos or e.get("tipo") in tipos]
    m = re.fullmatch(r"([EWI])-?0*(\d+)", alvo)
    if m:
        saida = []
        for e in lista:
            c = re.fullmatch(r"([EWI])-0*(\d+)", e.get("codigo", "").upper())
            if e.get("tipo") == "painel" and c and c.group(1) == m.group(1) and int(c.group(2)) == int(m.group(2)):
                saida.append(e)
        return saida
    if re.fullmatch(r"L\d", alvo):
        return [e for e in lista if e.get("tipo") == "luzes" and e.get("codigo") == alvo]
    if "RECOVERY" in alvo:
        return [e for e in lista if e.get("codigo") == "RECOVERY"]
    n = numero(alvo)
    if n is not None:
        return [e for e in lista if e.get("tipo") in ("status", "fatal") and numero(e.get("codigo", "")) == n]
    return [e for e in lista if e.get("nome", "").upper() == alvo]


ROTULOS = {"status": "ERRO ATUAL (status)", "fatal": "ERRO FATAL (historico)",
           "painel": "CODIGO DO VISOR", "luzes": "LUZES DO PAINEL"}


def formatar_erro(e, prefixo=""):
    return [
        "%s[%s] %s - %s" % (prefixo, ROTULOS.get(e.get("tipo"), e.get("tipo", "").upper()), e.get("codigo"), e.get("nome")),
        "    Onde:    " + e.get("onde", ""),
        "    Erro:    " + e.get("erro", ""),
        "    Causa:   " + e.get("causa", ""),
        "    Solucao: " + e.get("solucao", ""),
    ]


def explicar_codigo(codigo, tipo="status"):
    hexa = "0x%02X" % codigo
    achados = achar_erro(hexa, (tipo,))
    if not achados:
        return ["Codigo %s - nao esta no catalogo." % hexa]
    return [l for e in achados for l in formatar_erro(e)]


def consultar(codigo):
    achados = achar_erro(codigo)
    if not achados:
        print("Codigo '%s' nao esta no catalogo." % codigo.strip())
        print("Formatos aceitos: E-11, W-01, I-22, 0x31, 0x000031, L1 a L7 (luzes), RECOVERY.")
        return
    for i, e in enumerate(achados):
        if i:
            print()
        print("\n".join(formatar_erro(e)))


def luzes():
    print("Modelos sem visor, como L3250 e L3210.")
    for e in catalogo():
        if e.get("tipo") == "luzes":
            print()
            print("%s  %s" % (e.get("codigo"), e.get("nome")))
            print("    Causa:   " + e.get("causa", ""))
            print("    Solucao: " + e.get("solucao", ""))


NOMES_SLOT = {"printer": "impressora", "general": "geral", "scanner": "scanner", "battery": "bateria"}


def codigo_erro(dados):
    p = dados.get("printer") or {}
    c = p.get("error_code")
    return None if c is None else int(c)


def diagnostico(ip):
    st = ewr_json(args_rede(ip) + ["--status"])
    d = st.get("data")
    via = via_texto(ip)
    falha = falha_leitura(st, via)
    if falha:
        print("[FALHA] " + falha)
        return
    p = d.get("printer") or {}
    print("MODELO: %s   (via %s)" % (d.get("model") or "nao reconhecido pelo banco do EWR", via))
    if p.get("state"):
        print("ESTADO: " + str(p["state"]))
    print()
    print("-- ERRO ATUAL ------------------------------------------------")
    c = codigo_erro(d)
    print("\n".join(explicar_codigo(c)) if c is not None else "Nenhum erro ativo.")
    print()
    if p.get("inks"):
        print("-- TINTAS ----------------------------------------------------")
        for t in p["inks"]:
            nivel = "%s%%" % t["level"] if t.get("level") is not None else "?"
            print("  %-14s %5s  %s" % (t.get("color"), nivel, t.get("status") or ""))
        print()
    pads = d.get("pads") or []
    if pads:
        print("-- ALMOFADAS DE TINTA RESIDUAL -------------------------------")
        maior = max([a["percent"] for a in pads if a.get("percent") is not None] or [None]) if pads else None
        for a in pads:
            pct = "%s%%" % a["percent"] if a.get("percent") is not None else "?"
            print("  %-22s %6s  (%s de %s)" % (a.get("name"), pct, a.get("used"), a.get("max")))
        if maior is not None and maior >= 100:
            print(); print("\n".join(l for e in achar_erro("E-11") for l in formatar_erro(e)))
        elif maior is not None and maior >= 90:
            print(); print("\n".join(l for e in achar_erro("W-11") for l in formatar_erro(e)))
        print()
    print("-- HISTORICO DE ERROS FATAIS (gravado na impressora) ---------")
    try:
        info = ewr_json(args_rede(ip) + ["--info"]).get("data")
    except RuntimeError:
        info = None
    if not info:
        print("Nao foi possivel ler o historico.")
        return
    fatais = info.get("fatal_errors") or []
    if not fatais:
        print("Este modelo nao tem o historico de erros fatais no banco do EWR.")
        return
    registrados = 0
    for f in fatais:
        onde = "slot %s (%s)" % (f.get("slot"), NOMES_SLOT.get(f.get("kind"), f.get("kind")))
        code = f.get("code")
        if code is None or int(code) < 0:
            print("  %s: nao foi possivel ler." % onde)
            continue
        if int(code) == 0:
            continue
        registrados += 1
        achados = achar_erro("0x%02X" % int(code), ("fatal",))
        if achados:
            for e in achados:
                print("\n".join(formatar_erro(e, "  %s " % onde)))
        else:
            print("  %s: codigo 0x%02X - nao esta no catalogo." % (onde, int(code)))
    if registrados == 0:
        print("Nenhum erro fatal registrado.")


# ---- Rede ----------------------------------------------------------------------

def lista_rede():
    try:
        dados = ewr_json(["--list"]).get("data") or {}
    except RuntimeError:
        return []
    return [n for n in (dados.get("network_printers") or []) if n and n.get("address")]


def wifi_atual():
    if not shutil.which("nmcli"):
        return None
    out = subprocess.run(["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL", "dev", "wifi"],
                         stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.decode("utf-8", "replace")
    for linha in out.splitlines():
        partes = linha.split(":")
        if len(partes) >= 3 and partes[0] in ("yes", "sim"):
            return {"ssid": partes[1], "sinal": partes[2] + "%"}
    return None


def ip_local():
    out = subprocess.run(["hostname", "-I"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.decode()
    return (out.split() or [""])[0]


def rede():
    print("-- EPSON NA REDE (busca do EWR, cerca de 2 s) ----------------")
    achou = lista_rede()
    for n in achou:
        print("[REDE] %s conectada na rede no IP %s%s" % (n.get("reported_model") or "Epson", n["address"],
              "" if n.get("model_match") else "  (modelo fora do banco do EWR)"))
    if not achou:
        print("Nenhuma Epson respondeu na rede. Confira se a impressora e este computador estao na mesma rede.")
    print()
    print("-- FILAS DO CUPS COM ENDERECO DE REDE -------------------------")
    filas = 0
    if shutil.which("lpstat"):
        out = subprocess.run(["lpstat", "-v"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.decode("utf-8", "replace")
        for linha in out.splitlines():
            m = re.search(r"(\d{1,3}(?:\.\d{1,3}){3})", linha)
            if m:
                filas += 1
                print("  " + linha.strip())
    if not filas:
        print("  Nenhuma fila usa endereco IP (USB, IPP Everywhere por nome ou CUPS ausente).")
    print()
    print("-- WI-FI DESTE COMPUTADOR -------------------------------------")
    w = wifi_atual()
    if w:
        print("  Rede: %s   Sinal: %s   IP deste computador: %s" % (w["ssid"], w["sinal"], ip_local()))
    else:
        print("  Sem Wi-Fi ativo pelo NetworkManager (cabo de rede, outro gerenciador ou sem Wi-Fi).")


def senha_wifi():
    w = wifi_atual()
    if not w:
        print("Este computador nao esta em uma rede Wi-Fi do NetworkManager.")
        return
    print("Rede Wi-Fi: " + w["ssid"])
    out = subprocess.run(["nmcli", "-s", "-g", "802-11-wireless-security.psk", "connection", "show", w["ssid"]],
                         stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.decode("utf-8", "replace").strip()
    if out:
        print("Senha:      " + out)
    else:
        print("Senha:      (nao disponivel: rede aberta, empresarial ou sem permissao. Tente: sudo ./FIX-PRINTER.sh)")
    print("Use esta senha para colocar a impressora na mesma rede (painel da impressora ou Epson Smart Panel).")


# ---- Estado e monitoramento ---------------------------------------------------

def ler_estado(ip):
    try:
        r = ewr_json(args_rede(ip) + ["--status"])
    except RuntimeError as e:
        return {"falha": str(e)}
    d = r.get("data")
    falha = falha_leitura(r, via_texto(ip))
    if falha:
        return {"falha": falha}
    p = d.get("printer") or {}
    return {"falha": None, "codigo": codigo_erro(d), "estado": str(p.get("state") or ""), "modelo": str(d.get("model") or "")}


def fila_ocupada():
    if not shutil.which("lpstat"):
        return False
    out = subprocess.run(["lpstat", "-o"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.decode()
    return bool(out.strip())


def monitor(ip, segundos):
    segundos = max(5, segundos)
    print("MONITORAMENTO pela %s, leitura a cada %d s. Ctrl+C para parar." % ("rede " + ip if ip else "USB", segundos))
    print()
    anterior, primeira, sem_resposta = None, True, False
    try:
        while True:
            hora = time.strftime("%H:%M:%S")
            if fila_ocupada():
                print("%s  impressao em andamento: leitura adiada." % hora)
            else:
                e = ler_estado(ip)
                if e.get("falha"):
                    if not sem_resposta:
                        print("%s  [ALERTA] A impressora parou de responder (desligada, cabo solto ou fora da rede)." % hora)
                        print("          " + e["falha"])
                        sys.stdout.write("\a")
                        sem_resposta = True
                    else:
                        print("%s  ainda sem resposta." % hora)
                elif sem_resposta:
                    sem_resposta = False
                    print("%s  [OK] A impressora voltou a responder." % hora)
                    if e["codigo"] is not None:
                        print("%s  [ALERTA] Ela voltou em estado de erro:" % hora)
                        print("\n".join(explicar_codigo(e["codigo"])))
                    anterior, primeira = e["codigo"], False
                elif primeira or e["codigo"] != anterior:
                    if e["codigo"] is not None:
                        print("%s  [ALERTA] %s" % (hora, "A impressora ja iniciou em estado de erro:" if primeira else "Novo erro detectado:"))
                        print("\n".join(explicar_codigo(e["codigo"])))
                        sys.stdout.write("\a")
                    elif anterior is not None:
                        print("%s  [OK] Erro 0x%02X resolvido. Impressora sem erros." % (hora, anterior))
                    else:
                        print("%s  [OK] Primeira leitura: nenhum erro ativo (%s, %s)." % (hora, e["modelo"], e["estado"]))
                    anterior, primeira = e["codigo"], False
                else:
                    print("%s  sem mudanca (%s)" % (hora, "ERRO 0x%02X" % e["codigo"] if e["codigo"] is not None else "OK " + e["estado"]))
            sys.stdout.flush()
            time.sleep(segundos)
    except KeyboardInterrupt:
        print("\nMonitoramento encerrado.")


def aguardar_ligar(ip, segundos=2):
    """Espera a impressora responder; na primeira resposta mostra o diagnostico completo
    (erro atual com onde/causa/solucao e historico de erros fatais) e segue monitorando."""
    print("AGUARDANDO A IMPRESSORA pela %s (verificando a cada %d s). Ligue a impressora agora." % (via_texto(ip), segundos))
    print("Assim que ela responder, o diagnostico completo aparece aqui. Ctrl+C para cancelar.")
    print()
    tentativas = 0
    try:
        while ler_estado(ip).get("falha"):
            tentativas += 1
            if tentativas % 15 == 1:
                print("%s  ainda sem resposta..." % time.strftime("%H:%M:%S"))
            time.sleep(segundos)
    except KeyboardInterrupt:
        print("\nCancelado.")
        return
    print()
    print("%s  [LIGOU] A impressora respondeu. Diagnostico:" % time.strftime("%H:%M:%S"))
    print()
    diagnostico(ip)
    print()
    monitor(ip, 20)


# ---- Relatorio completo ---------------------------------------------------------

NOMES_CONTADOR = {
    "total_print_page_counter": "Paginas impressas (total)",
    "total_print_page_counter_duplex": "Paginas frente e verso",
    "total_print_pass_counter": "Passadas da cabeca de impressao",
    "manual_cleaning_counter": "Limpezas manuais",
    "timer_cleaning_counter": "Limpezas automaticas (por tempo)",
    "ink_replacement_cleaning_counter": "Limpezas por troca de tinta",
    "total_scan_counter": "Digitalizacoes (scanner)",
    "total_scan_counter_adf": "Digitalizacoes pelo alimentador (ADF)",
    "maintenance_box_replacement_counter": "Trocas da caixa de manutencao",
    "total_print_cd_r_counter": "Impressoes em CD/DVD",
}


def nome_contador(k):
    if k in NOMES_CONTADOR:
        return NOMES_CONTADOR[k]
    m = re.match(r"^ink_replacement_counter_(.+)$", k)
    if m:
        return "Trocas de tinta: " + m.group(1).replace("_", " ")
    return k.replace("_counter", "").replace("_", " ")


def barra(pct, largura=20):
    if pct is None:
        return "[" + "?" * largura + "]"
    v = max(0, min(100, int(pct)))
    cheio = int(round(v * largura / 100.0))
    return "[" + "#" * cheio + "-" * (largura - cheio) + "]"


def saude(tintas, pads, erro, fatais):
    nota, motivos = 100, []
    pcts = [a["percent"] for a in pads if a.get("percent") is not None]
    maior = max(pcts) if pcts else None
    if maior is not None:
        if maior >= 100: nota -= 60; motivos.append("Almofada no limite (%d%%): a impressora trava com E-11 ate o reset/troca." % maior)
        elif maior >= 90: nota -= 40; motivos.append("Almofada quase cheia (%d%%)." % maior)
        elif maior >= 75: nota -= 20; motivos.append("Almofada acima de 75%% (%d%%)." % maior)
        elif maior >= 50: nota -= 10; motivos.append("Almofada acima da metade (%d%%)." % maior)
    vazias = [t["color"] for t in tintas if t.get("level") is not None and t["level"] <= 5]
    baixas = [t["color"] for t in tintas if t.get("level") is not None and 5 < t["level"] <= 15]
    if vazias: nota -= 15; motivos.append("Tinta acabando: %s." % ", ".join(vazias))
    elif baixas: nota -= 5; motivos.append("Tinta baixa: %s." % ", ".join(baixas))
    if erro is not None: nota -= 30; motivos.append("Erro ativo agora (0x%02X)." % erro)
    if fatais: nota -= min(20, 5 * len(fatais)); motivos.append("%d erro(s) fatal(is) no historico." % len(fatais))
    nota = max(0, nota)
    classe = "BOA" if nota >= 80 else ("ATENCAO" if nota >= 50 else "MANUTENCAO URGENTE")
    return nota, classe, motivos, maior


def historico():
    arq = os.path.join(RELATORIOS, "historico.json")
    try:
        with open(arq, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return []


def montar_relatorio(st, info, ip, rede_linhas):
    p = st.get("printer") or {}
    tintas = p.get("inks") or []
    pads = st.get("pads") or []
    contadores = {}
    for c in (info or {}).get("counters") or []:
        if c and c.get("key"):
            contadores[c["key"]] = c.get("value")
    fatais = [int(f["code"]) for f in (info or {}).get("fatal_errors") or [] if f and f.get("code") is not None and int(f["code"]) > 0]
    erro = codigo_erro(st)
    modelo = st.get("model") or "nao reconhecido"
    serie = (info or {}).get("serial") or ""
    nota, classe, motivos, maior = saude(tintas, pads, erro, fatais)
    paginas = contadores.get("total_print_page_counter")
    chave = serie or modelo
    anterior = next((h for h in reversed(historico()) if h.get("chave") == chave), None)
    agora = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")

    L = []
    a = L.append
    a("=" * 66)
    a(" FIX-PRINTER // RELATORIO COMPLETO (somente leitura, nenhum teste executado)")
    a("=" * 66)
    a(" Data:      " + agora)
    a(" Modelo:    " + modelo)
    if serie: a(" Serie:     " + serie)
    if (info or {}).get("firmware"): a(" Firmware:  " + str(info["firmware"]))
    a(" Conexao:   " + ("Rede (IP %s)" % ip if ip else "Cabo USB"))
    if p.get("state"): a(" Estado:    " + str(p["state"]))
    a("")
    a("-- SAUDE GERAL " + "-" * 51)
    a(" Nota: %d/100  %s  %s" % (nota, barra(nota), classe))
    L.extend(["  - " + m for m in motivos] or ["  Nenhum problema encontrado."])
    a("")
    a("-- NIVEL DE TINTA " + "-" * 48)
    if not tintas: a("  O modelo nao informou os niveis.")
    for t in tintas:
        n = "%s%%" % t["level"] if t.get("level") is not None else "?"
        a("  %-14s %s %5s  %s" % (t.get("color"), barra(t.get("level")), n, t.get("status") or ""))
    a("")
    a("-- SAUDE DAS PECAS " + "-" * 47)
    a("  Almofadas de tinta residual:")
    if not pads: a("    O banco do EWR nao tem as almofadas deste modelo.")
    for x in pads:
        pct = "%s%%" % x["percent"] if x.get("percent") is not None else "?"
        a("    %-20s %s %5s  (%s de %s)" % (x.get("name"), barra(x.get("percent")), pct, x.get("used"), x.get("max")))
    if maior and paginas:
        if maior >= 100:
            a("    Vida restante: esgotada. Troque ou esvazie a almofada e faca o reset.")
        else:
            a("    Vida restante estimada: cerca de %d paginas (pelo ritmo de uso ate hoje; e uma estimativa)." % round(paginas * (100 - maior) / float(maior)))
    a("  Erro atual: " + ("0x%02X" % erro if erro is not None else "nenhum"))
    if erro is not None: L.extend("    " + l for l in explicar_codigo(erro))
    a("  Erros fatais no historico: " + ("nao foi possivel ler" if info is None else ("nenhum" if not fatais else ", ".join("0x%02X" % c for c in fatais))))
    for c in sorted(set(fatais)):
        L.extend("    " + l for l in explicar_codigo(c, "fatal"))
    a("")
    a("-- PAGINAS E CONTADORES " + "-" * 42)
    if not contadores: a("  Este modelo nao tem contadores no banco do EWR (ou a leitura falhou).")
    for k, v in contadores.items():
        a("  %-42s %10s" % (nome_contador(k), v))
    limp = [contadores[k] for k in ("manual_cleaning_counter", "timer_cleaning_counter") if k in contadores]
    if limp and paginas:
        taxa = round(sum(limp) * 1000.0 / paginas, 1)
        a("  Limpezas por 1.000 paginas: %s%s" % (taxa, "  (alto: verifique bicos entupidos ou a qualidade da tinta)" if taxa > 20 else ""))
    a("")
    a("-- RECURSOS DE MANUTENCAO DO MODELO (banco do EWR, nada executado)")
    rec = recursos_modelo(st.get("model"))
    if not rec["Conhecido"]:
        a("  Modelo fora do banco do EWR: sem informacao de limpezas.")
    else:
        sn = lambda b: "sim" if b else "nao"
        a("  Verificacao de jatos (padrao de bicos): " + sn(rec["Jatos"]))
        a("  Limpeza normal da cabeca:               " + sn(rec["Normal"]))
        a("  Limpeza intensa:                        " + sn(rec["Intensa"]))
        a("  Carga de tinta:                         " + sn(rec["Carga"]))
        a("  Reset das almofadas:                    " + ("sim (%d contador(es))" % len(pads) if pads else "nao mapeado"))
    a("")
    a("-- REDE " + "-" * 58)
    a("  A impressora esta conectada na rede: Rede (IP %s)" % ip if ip else "  Lida pelo cabo USB.")
    L.extend("  " + l for l in rede_linhas)
    a("")
    a("-- COMPARACAO COM O ULTIMO RELATORIO " + "-" * 29)
    if not anterior:
        a("  Primeiro relatorio desta impressora.")
    else:
        a("  Anterior: " + str(anterior.get("data")))
        if paginas is not None and anterior.get("paginas") is not None:
            a("  Paginas: %+d desde o anterior" % (paginas - anterior["paginas"]))
        if maior is not None and anterior.get("almofada") is not None:
            a("  Almofada: %s%% -> %s%%" % (anterior["almofada"], maior))
        a("  Nota de saude: %s -> %s" % (anterior.get("nota"), nota))
    resumo = {"chave": chave, "data": agora, "modelo": modelo, "paginas": paginas, "almofada": maior, "nota": nota}
    return L, resumo, nota, classe


def relatorio(ip):
    st = ewr_json(args_rede(ip) + ["--status"])
    falha = falha_leitura(st, via_texto(ip))
    if falha:
        raise RuntimeError(falha)
    try:
        info = ewr_json(args_rede(ip) + ["--info"]).get("data")
    except RuntimeError:
        info = None
    rede_linhas = ["Epson na rede: %s no IP %s" % (n.get("reported_model") or "Epson", n["address"]) for n in lista_rede()]
    rede_linhas = rede_linhas or ["Nenhuma Epson respondeu na busca da rede."]
    w = wifi_atual()
    if w:
        rede_linhas.append("Wi-Fi deste computador: %s (IP %s)" % (w["ssid"], ip_local()))
    linhas, resumo, nota, classe = montar_relatorio(st["data"], info, ip, rede_linhas)
    print("\n".join(linhas))
    os.makedirs(RELATORIOS, exist_ok=True)
    base = "relatorio_%s_%s" % (re.sub(r"[^A-Za-z0-9_-]", "_", resumo["modelo"]), time.strftime("%Y%m%d_%H%M%S"))
    txt = os.path.join(RELATORIOS, base + ".txt")
    pagina = os.path.join(RELATORIOS, base + ".html")
    with open(txt, "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")
    cor = "#39ff14" if nota >= 80 else ("#fcee0a" if nota >= 50 else "#ff2d4b")
    with open(pagina, "w", encoding="utf-8") as f:
        f.write('<!DOCTYPE html><html lang="pt-br"><head><meta charset="utf-8"><title>Relatorio %s</title>'
                "<style>body{background:#060608;color:#cfd6df;font-family:monospace;padding:24px}"
                ".box{border:1px solid #73101d;box-shadow:0 0 14px #b81428;padding:18px;max-width:900px}"
                "h1{color:#d6243c;letter-spacing:3px;margin:0 0 6px}.nota{font-size:28px;color:%s}"
                "pre{white-space:pre-wrap;font-size:13px}</style></head><body><div class=\"box\">"
                "<h1>FIX-PRINTER // RELATORIO</h1><div class=\"nota\">SAUDE %d/100 - %s</div><pre>%s</pre></div></body></html>"
                % (html.escape(resumo["modelo"]), cor, nota, classe, html.escape("\n".join(linhas))))
    hist = historico()
    hist.append(resumo)
    with open(os.path.join(RELATORIOS, "historico.json"), "w", encoding="utf-8") as f:
        json.dump(hist, f, indent=1)
    print()
    print("Relatorio salvo em: " + pagina + " (e .txt na mesma pasta)")
    abrir = shutil.which("xdg-open")
    if abrir and (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
        subprocess.Popen([abrir, pagina], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# ---- QR code da impressora (mesma pagina do Windows, tema da faccao) -------------------
# O QR leva "http://IP/": o app FIX-PRINTER (opcao 2.Q) le o IP e conecta pela rede;
# a camera comum abre a pagina da impressora.

CORPS = {
    "arasaka":  ("ARASAKA CORP // CONTROLE DE PERIFERICOS",
                 'Goro Takemura: "Um so ponto de acesso. Escaneie e assuma o comando."'),
    "trauma":   ("TRAUMA TEAM INTL // TELEMETRIA REMOTA",
                 'Paramedico TT: "Paciente estavel na rede. Monitore de onde estiver."'),
    "militech": ("MILITECH ARMAMENTS // LINK TATICO",
                 'Operador Militech: "Alvo marcado. Controle remoto autorizado."'),
    "kangtao":  ("KANG TAO SMART-TECH // SMART-LINK",
                 'Engenheira Kang Tao: "Matriz pronta. A camera faz o resto."'),
    "netwatch": ("NETWATCH BLACKWALL // CANAL MONITORADO",
                 'Agente Netwatch: "Canal limpo, sem IA rogue. Pode escanear."'),
    "afterlife": ("AFTERLIFE EDGERUNNERS // CANAL DO SUBMUNDO",
                  'Rogue: "Escaneia, choom. Do celular voce cuida dessa maquina."'),
    "neutro":   ("FIX-PRINTER // CONTROLE DA IMPRESSORA",
                 "Escaneie o QR code para abrir o controle da impressora no celular."),
}
IPV4 = re.compile(r"^((25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(25[0-5]|2[0-4]\d|1?\d?\d)$")


def corp_ativa():
    # Modo sem tematica (arquivo modo-neutro.txt ao lado do programa): pagina neutra.
    if os.path.isfile(os.path.join(PASTA, "modo-neutro.txt")):
        return "neutro"
    arq = os.path.join(os.environ.get("TMPDIR") or "/tmp", "cyberdeck_active_theme.txt")
    try:
        with open(arq, encoding="utf-8") as f:
            v = f.readline().strip().lower()
        if v in CORPS:
            return v
    except OSError:
        pass
    return "arasaka"


def arquivo_qr(nome):
    for c in (os.path.join(PASTA, nome), os.path.join(PASTA, "..", "fix-printer-windows", nome)):
        if os.path.isfile(c):
            return c
    raise RuntimeError("Faltam qr-impressora.html e qrcode.min.js (leve-os junto do FIX-PRINTER.sh).")


def gerar_qr(ip, modelo=""):
    ip = ip.strip()
    if not IPV4.match(ip):
        raise RuntimeError("IP invalido: '%s'. Exemplo: 192.168.0.15" % ip)
    with open(arquivo_qr("qr-impressora.html"), encoding="utf-8-sig") as f:
        pagina = f.read()
    with open(arquivo_qr("qrcode.min.js"), encoding="utf-8-sig") as f:
        lib = f.read()
    corp = corp_ativa()
    marca, fala = CORPS[corp]
    wifi = wifi_atual()
    trocas = {
        "{{CORP}}": corp,
        "{{BRAND}}": html.escape(marca),
        "{{QUOTE}}": html.escape(fala),
        "{{MODEL}}": html.escape(modelo or "Epson"),
        "{{IP}}": ip,
        "{{WIFI}}": (' (rede <span class="highlight">%s</span>)' % html.escape(wifi["ssid"])) if wifi else "",
        "{{DATE}}": datetime.datetime.now().strftime("%d/%m/%Y %H:%M"),
        "{{PAYLOAD}}": "http://%s/" % ip,
    }
    for k, v in trocas.items():
        pagina = pagina.replace(k, v)
    pagina = pagina.replace("{{QRLIB}}", lib)  # por ultimo: a biblioteca nao passa pelas outras trocas
    saida = os.path.join(os.environ.get("TMPDIR") or "/tmp", "fixprinter_qr.html")
    with open(saida, "w", encoding="utf-8") as f:
        f.write(pagina)
    return saida, corp


def qrcode(ip):
    modelo = ""
    if not ip:
        print("Buscando impressoras Epson na rede (cerca de 2 s)...")
        achou = lista_rede()
        if achou:
            for i, n in enumerate(achou, 1):
                print("  [%d] %s  ->  IP %s" % (i, n.get("reported_model") or "Epson", n["address"]))
            print("  [D] Digitar o IP")
            esc = input("Escolha: ").strip()
            if esc.isdigit() and 1 <= int(esc) <= len(achou):
                ip = achou[int(esc) - 1]["address"]
                modelo = achou[int(esc) - 1].get("reported_model") or ""
        else:
            print("Nenhuma Epson respondeu na busca (ou o motor EWR nao esta instalado).")
        if not ip:
            ip = input("IP da impressora (ex.: 192.168.0.15): ").strip()
    if not ip:
        print("Cancelado.")
        return
    arq, corp = gerar_qr(ip, modelo)
    print("[OK] QR gerado para %s com o tema %s." % (ip.strip(), corp.upper()))
    abrir = shutil.which("xdg-open")
    if abrir and (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
        subprocess.Popen([abrir, arq], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print("Abrindo no navegador: " + arq)
    else:
        print("Sem interface grafica: abra no navegador o arquivo " + arq)
    print("No celular: FIX-PRINTER > 2.Q e aponte para a tela. Ou use IMPRIMIR ETIQUETA.")


# ---- Linha de comando -------------------------------------------------------------

# ---- Versao e atualizacao (GitHub) -------------------------------------------------
# Mesmo padrao do CYBER-DECK: version.json no repositorio, comparado com o local ao abrir.
# Endereco de teste (simulador): variaveis FIXPRINTER_URL_VERSAO e FIXPRINTER_URL_ZIP.

PASTA_PROG = os.path.dirname(os.path.abspath(__file__))
IGNORAR_NA_ATUALIZACAO = {"EWR", "relatorios", "__pycache__"}


def versao_tupla(v):
    nums = [int(x) for x in re.findall(r"\d+", str(v or ""))]
    return tuple(nums) if nums else (0,)


def versao_local():
    with open(os.path.join(PASTA_PROG, "version.json"), encoding="utf-8-sig") as f:
        return json.load(f)


def versao_nuvem(local):
    url = os.environ.get("FIXPRINTER_URL_VERSAO") or (
        "https://raw.githubusercontent.com/%s/%s/version.json" % (local["repo"], local["branch"]))
    with urllib.request.urlopen(url, timeout=6) as r:
        texto = r.read().decode("utf-8-sig")
    obj = json.loads(texto)
    if not obj.get("version"):
        raise ValueError("version.json remoto sem o campo version")
    return obj


def mudancas_novas(local, remoto):
    atual = versao_tupla(local["version"])
    return [e for e in remoto.get("changelog", []) if versao_tupla(e.get("version")) > atual]


def imprimir_mudancas(lista):
    for e in lista:
        print("  [ v%s ]  %s" % (e.get("version"), e.get("date", "")))
        for c in e.get("changes", []):
            print("    + " + c)
        print()


def checar_versao():
    """Retorna 0 (em dia), 10 (ha versao nova) ou 1 (sem conexao / erro)."""
    try:
        local = versao_local()
    except (OSError, ValueError) as e:
        print("  [AVISO] version.json local nao encontrado: %s" % e)
        return 1
    try:
        remoto = versao_nuvem(local)
    except Exception:
        print("  [AVISO] Nao foi possivel checar a versao (sem conexao ou arquivo invalido).")
        return 1
    if versao_tupla(remoto["version"]) <= versao_tupla(local["version"]):
        print("  Versao v%s - em dia (GitHub: v%s)." % (local["version"], remoto["version"]))
        return 0
    print("  [ATUALIZACAO] Versao nova disponivel: v%s  (sua versao: v%s)" % (remoto["version"], local["version"]))
    print()
    imprimir_mudancas(mudancas_novas(local, remoto))
    return 10


def preparar_copia(origem, destino, plano):
    """Monta a lista (arquivo novo, destino) sem tocar em nada ainda."""
    for nome in os.listdir(origem):
        if nome in IGNORAR_NA_ATUALIZACAO:
            continue
        src = os.path.join(origem, nome)
        dst = os.path.join(destino, nome)
        if os.path.isdir(src):
            preparar_copia(src, dst, plano)
        else:
            plano.append((src, dst))


def copiar_pasta(origem, destino):
    """Copia em duas fases: prepara todos os arquivos (.novo) e so depois troca.
    Se a preparacao falhar, nada da instalacao atual muda."""
    plano = []
    preparar_copia(origem, destino, plano)
    feitos = []
    try:
        for src, dst in plano:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(src, dst + ".novo")
            feitos.append(dst)
    except Exception:
        for dst in feitos + [d for _, d in plano]:
            try:
                os.remove(dst + ".novo")
            except OSError:
                pass
        raise
    for _, dst in plano:
        os.replace(dst + ".novo", dst)  # troca atomica: o .sh em execucao continua no arquivo antigo


def atualizar_programa():
    """Baixa o repositorio e substitui os arquivos desta pasta. Retorna 0 ou 1."""
    try:
        local = versao_local()
        remoto = versao_nuvem(local)
    except Exception as e:
        print("  [ERRO] Nao foi possivel checar a versao: %s" % e)
        return 1
    if versao_tupla(remoto["version"]) <= versao_tupla(local["version"]):
        print("  Ja esta na versao v%s. Nada a fazer." % local["version"])
        return 0
    print("  Atualizando v%s -> v%s ..." % (local["version"], remoto["version"]))
    print()
    imprimir_mudancas(mudancas_novas(local, remoto))
    url_zip = os.environ.get("FIXPRINTER_URL_ZIP") or (
        "https://github.com/%s/archive/refs/heads/%s.zip" % (local["repo"], local["branch"]))
    tmp = tempfile.mkdtemp(prefix="fixprinter-upd-")
    try:
        zip_path = os.path.join(tmp, "pacote.zip")
        print("  Baixando o pacote do GitHub...")
        with urllib.request.urlopen(url_zip, timeout=180) as r, open(zip_path, "wb") as f:
            shutil.copyfileobj(r, f)
        extr = os.path.join(tmp, "extraido")
        with zipfile.ZipFile(zip_path) as z:
            z.extractall(extr)
        raizes = [d for d in os.listdir(extr) if os.path.isdir(os.path.join(extr, d))]
        if not raizes:
            raise RuntimeError("pacote vazio ou fora do formato esperado")
        origem = os.path.join(extr, raizes[0], "fix-printer-linux")
        if not os.path.isdir(origem):
            raise RuntimeError("pasta fix-printer-linux nao encontrada no pacote baixado")
        copiar_pasta(origem, PASTA_PROG)
        if versao_tupla(versao_local()["version"]) < versao_tupla(remoto["version"]):
            raise RuntimeError("os arquivos copiados nao trouxeram a versao v%s" % remoto["version"])
    except Exception as e:
        print("  [ERRO] Nao foi possivel atualizar: %s" % e)
        print("  O programa atual continua no lugar. Tente de novo mais tarde.")
        return 1
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print("  [OK] Atualizado para v%s." % remoto["version"])
    return 0


def main():
    ap = argparse.ArgumentParser(description="FIX-PRINTER diagnostico Epson (Linux)")
    ap.add_argument("acao")
    ap.add_argument("codigo", nargs="?", default="")
    ap.add_argument("--ip", default="")
    ap.add_argument("--intervalo", type=int, default=20)
    a = ap.parse_args()
    acao = a.acao.lower()
    try:
        if acao == "recursos":
            erro, modelo = "", ""
            try:
                det = ewr_json(args_rede(a.ip) + ["--status"])
                modelo = (det.get("data") or {}).get("model") or ""
                if not modelo:
                    erro = det.get("error") or "modelo nao reconhecido"
            except RuntimeError as e:
                erro = str(e)
            rec = recursos_modelo(modelo)
            print("MODELO=" + (rec["Modelo"] if rec["Conhecido"] else ""))
            for k, v in (("JATOS", "Jatos"), ("NORMAL", "Normal"), ("INTENSA", "Intensa"), ("CARGA", "Carga")):
                print("%s=%d" % (k, int(rec[v])))
            if erro:
                print("ERRO=" + erro)
        elif acao == "diagnostico": diagnostico(a.ip)
        elif acao == "consultar": consultar(a.codigo)
        elif acao == "luzes": luzes()
        elif acao == "rede": rede()
        elif acao == "senhawifi": senha_wifi()
        elif acao == "monitor": monitor(a.ip, a.intervalo)
        elif acao == "relatorio": relatorio(a.ip)
        elif acao == "qrcode": qrcode(a.ip)
        elif acao == "ligar": aguardar_ligar(a.ip)
        elif acao == "verificar": return checar_versao()
        elif acao == "atualizar": return atualizar_programa()
        elif acao == "estado":
            e = ler_estado(a.ip)
            print("FALHA=" + (e.get("falha") or ""))
            print("ERRO=" + ("" if e.get("codigo") is None else str(e["codigo"])))
            print("ESTADO=" + e.get("estado", ""))
            print("MODELO=" + e.get("modelo", ""))
        else:
            print("Acao desconhecida: " + a.acao)
            return 2
    except RuntimeError as e:
        print("[ERRO] " + str(e))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
