```
███████╗  ██╗  ██╗  ██╗       ██████╗   ██████╗   ██╗  ███╗   ██╗  ████████╗  ███████╗  ██████╗
██╔════╝  ██║  ╚██╗██╔╝       ██╔══██╗  ██╔══██╗  ██║  ████╗  ██║  ╚══██╔══╝  ██╔════╝  ██╔══██╗
█████╗    ██║   ╚███╔╝        ██████╔╝  ██████╔╝  ██║  ██╔██╗ ██║     ██║     █████╗    ██████╔╝
██╔══╝    ██║   ██╔██╗        ██╔═══╝   ██╔══██╗  ██║  ██║╚██╗██║     ██║     ██╔══╝    ██╔══██╗
██║       ██║  ██╔╝ ██╗       ██║       ██║  ██║  ██║  ██║ ╚████║     ██║     ███████╗  ██║  ██║
╚═╝       ╚═╝  ╚═╝  ╚═╝       ╚═╝       ╚═╝  ╚═╝  ╚═╝  ╚═╝  ╚═══╝     ╚═╝     ╚══════╝  ╚═╝  ╚═╝
```

<div align="center">

**`// NIGHT CITY EDITION · v2.0.0 · WINDOWS (CMD + POWERSHELL) · LINUX · ANDROID //`**

[![License](https://img.shields.io/badge/LICENSE-Custom%20NC--NM-magenta?style=for-the-badge)](LICENSE.md)
[![Platform](https://img.shields.io/badge/PLATAFORMA-Windows%20%7C%20Linux%20%7C%20Android-00d4ff?style=for-the-badge)](https://github.com/Dante3147/FIX-PRINTER)
[![Engine](https://img.shields.io/badge/MOTOR-EWR%20(Epson--Waste--Reset)-ff2d78?style=for-the-badge)](NOTICE)
[![Version](https://img.shields.io/badge/VERSAO-v2.0.0-39ff14?style=for-the-badge)](version.json)
[![Portable](https://img.shields.io/badge/MODO-Portátil-ff8c00?style=for-the-badge)](https://github.com/Dante3147/FIX-PRINTER)

</div>

---

> **`[V // ARASAKA]:`** *"Escolhe logo a faccao e vamos destravar esse hardware."*
>
> **`[SONGBIRD // CP2077]:`** *"Conexao com a impressora estabelecida. Blackwall estavel."*

---

## ◈ O QUE É O FIX-PRINTER?

**FIX-PRINTER** é um console de reparo para impressoras **Epson**, com a estética do universo **Cyberpunk 2077 / Edgerunners** e a mesma linha visual do meu outro projeto o  **[CYBER-DECK](https://github.com/Dante3147/CYBER-DECK)**. Ele reúne diagnóstico, limpeza de cabeça, relatório de estado, monitoramento de erros e reset de almofadas de resíduo em **um único lugar**, para o Windows, o Linux e o celular Android.

O trabalho pesado de falar com a impressora é feito pelo motor **EWR (Epson-Waste-Reset)**, de RxNaison (Apache 2.0). O FIX-PRINTER organiza a leitura, explica cada erro (onde está, causa e solução) e chama os comandos certos.

---

## ◈ NOVIDADES DA VERSÃO v2.0.0

- 🔄 **Atualização automática ao abrir:** o programa checa a versão no GitHub. Se houver versão nova, ele mostra o que mudou, atualiza e reabre sozinho (Windows e Linux). No app, a checagem avisa e leva ao APK novo.
- 📋 **Checagem de versão (opção 23):** lista o que mudou desde a sua versão, nos três sistemas.
- ⏱️ **Aguardar a impressora LIGAR (opção 22):** espera a impressora responder e mostra, na primeira resposta, o erro com onde está, a causa e a solução.
- 🧾 **Relatório completo (opção 19) e manutenção por modelo (opção 10)** voltaram a abrir o que deveriam abrir.
- 🚫 **Impressora desligada não aparece mais como BOA:** o monitor avisa quando ela para de responder e quando volta.
- 🧭 **Modo sem temática (`N`):** tira personagens, falas e o visual cyberpunk. Vale para Windows, Linux e app.
- 🔎 **12 códigos novos no catálogo de erros:** tampa, cortador, bateria, enchimento de tinta, caixa de manutenção, driver e outros.

---

## ◈ ATUALIZAÇÃO AUTOMÁTICA

Cada programa tem um `version.json` com a versão e o changelog. Ao abrir, ele compara com o `version.json` do repositório no GitHub:

| Onde | O que acontece |
|---|---|
| **Windows (`FIX-PRINTER.bat`)** | Se houver versão nova, a janela `FIX-PRINTER // ATUALIZANDO` baixa o pacote, copia os arquivos e reabre o programa. |
| **Linux (`FIX-PRINTER.sh`)** | Mesma regra: atualiza e reexecuta o script novo. |
| **App Android** | Mostra a linha de versão na tela. A opção **24** baixa o APK novo; o Android pede a sua confirmação para instalar. |

- A pasta `EWR\` (motor) e a pasta `relatorios\` **nunca são apagadas** pela atualização.
- Sem internet, o programa abre normalmente e avisa que não conseguiu checar.
- O endereço usado é `github.com/Dante3147/FIX-PRINTER` (branch `main`), definido em `version.json`.

---

## ◈ WINDOWS — MENU DO `FIX-PRINTER.bat`

### `[DIAGNOSTICO DE CROMO // WINDOWS]`

| Nº | Função | Descrição |
|---|---|---|
| `01` | **Listar impressoras e status** | Impressoras instaladas no Windows e o estado de cada uma |
| `02` | **Mostrar impressora padrão** | A impressora que o Windows usa por padrão |
| `03` | **Listar drivers instalados** | Drivers de impressão do sistema |

### `[LIMPEZA DE ICE // REPARO WINDOWS]`

| Nº | Função | Descrição |
|---|---|---|
| `04` | **Reiniciar o spooler** | Reboot neural do serviço de impressão |
| `05` | **Limpar a fila travada** | Purga os trabalhos presos na fila |
| `06` | **Abrir a janela da fila** | Mostra os trabalhos de impressão |
| `07` | **Imprimir página de teste** | Confirma que a impressora responde |

### `[NETRUNNING EPSON // MOTOR EWR (USB E REDE)]`

| Nº | Função | Descrição |
|---|---|---|
| `08` | **Listar Epson USB e rede** | Impressoras Epson conectadas por cabo ou Wi-Fi |
| `09` | **Status e contadores de tinta** | Nível de tinta, almofadas de resíduo e contadores |
| `10` | **Manutenção da cabeça** | Mostra **só** as limpezas que o modelo tem no banco do EWR: verificação de jatos, normal, intensa e carga |
| `11` | **Diagnóstico de erros** | Onde está o erro, a causa, a solução e o histórico de erros fatais |
| `12` | **Consultar código de erro** | Explica E-11, W-01, 0x31 e luzes do painel |
| `13` | **Resetar almofadas de resíduo** | Zera o contador das almofadas (pede confirmação) |

### `[PROTOCOLOS ESPECIAIS]`

| Nº | Função | Descrição |
|---|---|---|
| `14` | **Painel de impressoras do Windows** | Abre a tela padrão de dispositivos |
| `15` | **Rotina rápida (4 + 7)** | Reinicia o spooler e imprime a página de teste |
| `16` | **Monitorar erros em tempo real** | Lê o status a cada intervalo e avisa quando surge ou some um erro |
| `17` | **Impressoras na rede** | IP das Epson na rede e o Wi-Fi deste PC |
| `18` | **Senha do Wi-Fi deste PC** | Lida do perfil salvo no Windows (a impressora não informa a senha) |
| `19` | **Relatório completo** | Estado atual de tudo, sem testes. Salva TXT e HTML em `relatorios\` |
| `20` | **QR code da impressora** | Abre no navegador o QR com o IP, para gerenciar pelo celular |
| `21` | **Instalar / atualizar o motor EWR** | Baixa o EWR da origem oficial e verifica antes de usar |
| `22` | **Aguardar a impressora LIGAR** | Espera a primeira resposta e mostra o diagnóstico completo |
| `23` | **Checar versão e ver o que mudou** | Compara com o GitHub e pergunta antes de atualizar |
| `F` | **Trocar facção** | Muda o tema visual (Arasaka, Militech, Kang Tao, Netwatch, Afterlife, Trauma Team) |
| `0` | **Sair** | Encerra o console |

---

## ◈ APP ANDROID (OTG E WI-FI)

| Nº | Função | Descrição |
|---|---|---|
| `01` | **Procurar impressoras Epson USB** | Lista as Epson conectadas pelo cabo OTG |
| `2.n` | **Conectar** | Conecta a impressora USB escolhida e pede a permissão do Android |
| `2.W` / `2.B` / `2.Q` | **Rede Wi-Fi** | Conecta pelo IP digitado, busca na rede ou lê um QR code |
| `03` | **Ler status e contadores** | Detecta o modelo e mostra só as limpezas que ele tem |
| `04` a `07` | **Limpezas e jatos** | Limpeza normal, intensa, carga de tinta e verificação de jatos |
| `09` | **Informações da impressora** | Dados do modelo e do equipamento |
| `11` | **Diagnóstico completo** | Erro atual, tintas, almofadas e histórico de erros fatais |
| `12` | **Consultar código de erro** | Explica o código digitado |
| `13` | **Padrões de luzes do painel** | Explica o que cada padrão de luz significa |
| `14` | **Monitoramento** | Lê o status a cada 20 s e avisa quando surge ou some um erro |
| `15` | **Relatório completo** | Estado atual, sem testes; compartilhável |
| `22` | **Aguardar a impressora LIGAR** | Mesma função da opção 22 do PC |
| `23` / `24` | **Versão** | Checa a versão e baixa o APK novo |
| `08` | **Resetar almofadas de resíduo** | Pede a confirmação `RESETAR` antes de gravar |
| `10` | **Fila de impressão do Android** | Abre a tela de impressão do celular |

---

## ◈ LINUX — `FIX-PRINTER.sh`

Mesmo menu numerado do Windows, com o motor EWR e as impressoras do sistema pelo CUPS. O diagnóstico Python (`fixprinter_diag.py`) usa as mesmas regras do PowerShell. A opção **23** verifica a versão e a checagem roda ao abrir.

---

## ◈ ESTRUTURA DO PROJETO

```
FIX-PRINTER/
├── fix-printer-windows/      # .bat, PowerShell, GUI, atualizador, catálogo de erros
│   ├── FIX-PRINTER.bat
│   ├── FIX-PRINTER-DIAG.ps1
│   ├── FIX-PRINTER-ATUALIZAR.ps1
│   ├── FIX-PRINTER-EWR.ps1   # instalador do motor EWR
│   ├── epson-errors.json     # catálogo de erros (usado pelo .bat, PS e app)
│   └── version.json
├── fix-printer-linux/        # script de terminal e diagnóstico em Python
│   ├── FIX-PRINTER.sh
│   ├── fixprinter_diag.py
│   └── version.json
├── version.json              # versão e changelog lidos pelo GitHub
├── LICENSE.md
└── NOTICE                    # créditos do motor EWR e das fontes
```

---

## ◈ COMO USAR

**Windows**
1. Conecte a impressora Epson por USB ou pela rede Wi-Fi.
2. Coloque a pasta `fix-printer-windows` em qualquer lugar do PC e abra o `FIX-PRINTER.bat` (recomendado: como administrador).
3. Na primeira vez, o programa oferece baixar o motor EWR do GitHub oficial (opção `21`).
4. Quer o programa sem personagens e sem o visual cyberpunk? Escolha `N` na tela de facção (ou `F` no menu para trocar).

**Linux**
1. Tenha `python3` e `curl` (ou `wget`) instalados.
2. Rode `bash FIX-PRINTER.sh` dentro da pasta `fix-printer-linux`.
3. Para o modo sem temática, escolha `N` na tela de facção (ou `F` no menu).

**Android**
1. O aplicativo não fica neste repositório. Ele é distribuído fora do GitHub; pelo app, a opção `24` leva ao APK novo quando houver versão nova.
2. Conecte a impressora com cabo OTG ou use o Wi-Fi, e siga o menu do app.

---

## ◈ O QUE NÃO ESTÁ NO GITHUB

- **Aplicativo Android:** o código-fonte e o APK não ficam neste repositório (`.gitignore`). Este repositório publica os scripts de Windows e Linux, o `version.json` e a documentação.
- **Motor EWR:** não é copiado para cá. O programa baixa a versão oficial da origem (veja `NOTICE`).
- **Relatórios gerados** (`relatorios\`) e arquivos de configuração local também ficam fora.

---

## ◈ CUIDADOS

- Limpezas gastam tinta, que vai para as almofadas de resíduo. A carga de tinta gasta muito.
- O reset (opção `13` no PC, `08` no app) grava o contador das almofadas. Use **somente** se a almofada foi trocada ou esvaziada; senão a tinta pode vazar.
- Depois de qualquer gravação, desligue e ligue a impressora pelo botão físico.
- Muitos modelos recentes bloqueiam a gravação pela rede. Nesse caso o EWR avisa e para sem gravar, e o caminho é o cabo.

---

## ◈ LIMITES DESTA VERSÃO

- O app ainda não foi testado num celular real com impressora; o primeiro teste confiável é o APK gerado.
- O Linux foi testado com simulador e nas partes em Python; ainda não em uma máquina Linux real com impressora.
- A interface gráfica do Windows (`FIX-PRINTER-GUI.ps1`) não tem a checagem automática de versão.
- O app não é instalado sozinho: a atualização do APK depende da sua confirmação no Android.
- Um erro que aparece e some antes da primeira leitura pode não ser capturado pelo status; o histórico de erros fatais cobre parte desses casos.
- Os códigos de erro e as soluções vêm do catálogo do projeto; a ligação de cada código com uma peça específica (como o encoder) não foi confirmada em hardware.

---

## ◈ CRÉDITOS, LICENÇAS E AVISO LEGAL

- **Motor EWR (Epson-Waste-Reset):** RxNaison, Apache 2.0. Não é copiado para este repositório: é baixado da origem oficial. Veja `NOTICE`.
- **Fontes da interface:** Share Tech Mono e Rajdhani, SIL Open Font License 1.1 (pasta `licenses/`).
- **Visual:** inspirado no [CYBER-DECK](https://github.com/Dante3147/CYBER-DECK), do mesmo autor.

- **Criador:** Adonis Peixoto (Dante3147)
- **Discord:** `dante_3147`
- **E-mail de suporte:** `suporte@dante3147.anonaddy.me`
- **Repositório:** [https://github.com/Dante3147/FIX-PRINTER](https://github.com/Dante3147/FIX-PRINTER)

> ⚠️ **AVISO LEGAL:**
> Este software foi desenvolvido estritamente para **fins educacionais e de uso pessoal**.
> **COMERCIALIZAÇÃO ESTRITAMENTE PROIBIDA.** O uso é de responsabilidade do usuário final. Leia `LICENSE.md`.
> Cyberpunk 2077 e Edgerunners são propriedade da CD PROJEKT RED e de seus respectivos titulares.
