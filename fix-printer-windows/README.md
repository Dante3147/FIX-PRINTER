# FIX-PRINTER

Console de reparo de impressoras para Windows, com o visual do CYBER-DECK
(tema terminal, menu numerado, falas de personagens Cyberpunk).

## Visual

Por padrao o FIX-PRINTER usa a estetica do CYBER-DECK. Quem prefere o programa sem
personagens e sem o visual cyberpunk escolhe **SEM TEMATICA** (`N` na tela de faccao do CMD,
ou o seletor de tema da GUI). Essa escolha fica salva no arquivo `modo-neutro.txt`, ao lado
do programa; para voltar ao tema cyberpunk, escolha uma faccao.

Estetica cyberpunk (padrao):

- **Faccoes corporativas**: Arasaka, Militech, Kang Tao, Netwatch, Afterlife e Trauma Team.
  Cada uma muda as cores do menu (CMD) ou da janela inteira (GUI).
- A faccao escolhida fica salva em `%TEMP%\cyberdeck_active_theme.txt`, o mesmo arquivo do
  CYBER-DECK. Se voce escolher uma faccao em um, o outro abre com ela.
- **CMD**: logo ASCII, tela de escolha de faccao (ENTER mantem a ultima), letra `F` no menu
  para trocar, e cabecalho de modulo com fala sorteada a cada opcao.
- **Sem tematica**: sem personagens, falas nem nomes de faccao. Vale para CMD e GUI.
- **GUI**: painel HUD com cantos de mira, scanlines, indicador piscando, seletor de faccao no
  topo e terminal de saida. Usa as fontes Share Tech Mono e Rajdhani se estiverem instaladas
  (senao Consolas e Bahnschrift).

## Arquivos

| Arquivo | O que e |
| --- | --- |
| `FIX-PRINTER.bat` | Versao CMD: menu numerado no terminal, com cores ANSI. |
| `FIX-PRINTER-GUI.ps1` | Versao grafica: janela WinForms com o mesmo menu e log colorido. |
| `Iniciar_FIX-PRINTER_GUI.bat` | Atalho para abrir a versao grafica com duplo clique. |
| `FIX-PRINTER-EWR.ps1` | Instalador do motor EWR: baixa do GitHub oficial, verifica a origem e extrai na pasta `EWR`. |
| `FIX-PRINTER-DIAG.ps1` | Diagnostico Epson usado pelo CMD e pela GUI: opcoes de limpeza por modelo e explicacao dos erros. |
| `qr-impressora.html` + `qrcode.min.js` | Modelo da pagina do QR code (opcao 20) e o gerador de QR (QRCode.js, licenca MIT), sem internet. |
| `epson-errors.json` | Catalogo de erros Epson (onde, erro, causa e solucao). O app Android usa o mesmo arquivo. |
| `EWR\` | Pasta do motor Epson (`ewr.exe` + `database.json`). Criada pelo instalador na primeira vez. |

Nao precisa instalar nada alem do que ja vem no Windows. As opcoes Epson usam o motor
[EWR (Epson-Waste-Reset)](https://github.com/RxNaison/Epson-Waste-Reset), que e um programa
separado, de outro autor, licenciado sob Apache 2.0. O FIX-PRINTER nao contem codigo dele:
apenas chama o `ewr.exe` que voce colocar na pasta `EWR`.

## Instalando o motor EWR

**Automatico:** ao abrir o FIX-PRINTER (CMD ou GUI) sem a pasta `EWR`, ele oferece baixar.
Tambem pela opcao **21**, que atualiza para a versao mais recente. O instalador:
1. consulta a ultima versao em github.com/RxNaison/Epson-Waste-Reset e escolhe `-win.zip`
   (ou `-win-arm64.zip` em PC ARM);
2. pergunta antes de baixar, mostrando nome e tamanho;
3. verifica a origem com `gh attestation verify` se a GitHub CLI estiver instalada e logada.
   Se a verificacao falhar, o arquivo e descartado. Sem o `gh`, avisa e pergunta se segue;
4. extrai `ewr.exe` e `database.json` na pasta `EWR` e grava a versao em `EWRersao.txt`.

**Manual:**

1. Baixe o pacote Windows somente em https://github.com/RxNaison/Epson-Waste-Reset/releases
   (`EWR-<versao>-win.zip`, ou `-win-arm64.zip` em PCs ARM).
2. Verifique a origem com a GitHub CLI, logado (`gh auth login`):
   `gh attestation verify EWR-<versao>-win.zip -R RxNaison/Epson-Waste-Reset`
3. Extraia `ewr.exe` e `database.json` em uma pasta chamada `EWR` ao lado do `FIX-PRINTER.bat`.

## Opcoes

| # | Opcao | Admin | Onde roda |
| --- | --- | --- | --- |
| 1 | Listar impressoras e status | Nao | Windows |
| 2 | Mostrar impressora padrao | Nao | Windows |
| 3 | Listar drivers instalados | Nao | Windows |
| 4 | Reiniciar servico de impressao (Spooler) | Sim | Windows |
| 5 | Limpar fila de impressao travada | Sim | Windows |
| 6 | Abrir janela da fila de impressao | Nao | Windows |
| 7 | Imprimir pagina de teste | Nao | Windows |
| 8 | Listar impressoras Epson USB e rede (`ewr --list`) | Talvez | EWR |
| 9 | Status e contadores de tinta (`ewr --status`) | Talvez | EWR |
| 10 | Manutencao da cabeca: detecta o modelo e mostra so o que ele tem (verificacao de jatos, limpeza normal, intensa, carga de tinta). USB ou Wi-Fi | Talvez | EWR + DIAG |
| 11 | Diagnostico de erros: erro atual, tintas, almofadas e historico de erros fatais, cada um com onde, causa e solucao. Somente leitura. USB ou Wi-Fi | Talvez | EWR + DIAG |
| 12 | Consultar codigo de erro (E-11, W-01, I-22, 0x31...) ou padroes de luzes do painel. Nao precisa da impressora | Nao | DIAG |
| 13 | Resetar contador das almofadas de residuo (interativo) | Talvez | EWR |
| 14 | Painel de impressoras do Windows | Nao | Windows |
| 15 | Rotina rapida (4 + 7) | Sim | Windows |
| 16 | Monitorar erros em tempo real: le o status a cada N segundos (padrao 20). Avisa na primeira leitura se a impressora ja ligou em erro, e depois so quando surge ou some um erro. Espera enquanto ha impressao na fila. GUI: roda em segundo plano, com aviso na bandeja | Talvez | EWR + DIAG |
| 17 | Impressoras na rede: Epson que respondem na rede (modelo e IP), filas do Windows com porta TCP/IP e o Wi-Fi do PC | Talvez | EWR + DIAG |
| 19 | Relatorio da impressora: nota de saude (0 a 100), nivel de tinta, almofadas com vida restante estimada, erro atual, erros fatais, paginas e contadores (limpezas, trocas de tinta, digitalizacoes...), limpezas por 1.000 paginas e comparacao com o ultimo relatorio. Salva TXT e HTML em `relatorios\` e abre o HTML | Talvez | EWR + DIAG |
| 20 | QR code da impressora: busca as Epson na rede (ou aceita o IP digitado) e abre no navegador uma pagina com o QR, no tema da faccao escolhida (base: pareamento sem fio do CYBER-DECK). No celular, o app FIX-PRINTER le pela opcao **2.Q** e conecta pela rede. Botao para imprimir etiqueta | Nao | DIAG |
| 18 | Senha do Wi-Fi em que o PC esta conectado (perfil salvo no Windows) | Nao | DIAG |
| 21 | Instalar / atualizar o motor EWR (GitHub oficial, com verificacao de origem) | Nao | EWR-INST |
| 0 | Sair | - | - |

Se a opcao EWR falhar por acesso ao USB, abra o FIX-PRINTER com **Executar como administrador**.

## Cuidados com as opcoes Epson

- **Limpezas (opcao 10)** gastam tinta, que vai para as almofadas de residuo. A carga de tinta
  gasta bastante. Use-a so quando as normais nao resolverem. As opcoes aparecem conforme o
  banco do EWR: um modelo que ele nao reconhece fica sem opcoes de limpeza.
- **Diagnostico (11)**: o erro atual vale para todos os modelos. O historico de erros fatais
  so aparece nos modelos em que o banco do EWR sabe onde ele fica (cerca de 840 de 1.450).
  Um codigo que nao esta em `epson-errors.json` aparece como "nao esta no catalogo": anote e
  acrescente no arquivo, que vale para o CMD, a GUI e o app.
- **Reset (13)** grava o contador das almofadas. Use somente se a almofada foi trocada ou
  esvaziada. Sem isso, a tinta pode vazar. O CMD pede a palavra `RESETAR`, a GUI pede
  confirmacao, e o EWR faz a verificacao final e salva um backup antes de gravar.
- Deixe a impressora ligada e com papel durante as operacoes.
- Depois de qualquer escrita, desligue e ligue a impressora pelo botao fisico, como o EWR pede.

## Opcoes do Windows

- **Limpar fila (5)** apaga os arquivos pendentes em `%SystemRoot%\System32\spool\PRINTERS`.
  Documentos que ainda estavam na fila sao perdidos e precisam ser reimpressos.
- **Janela da fila (6)** mostra os trabalhos pendentes e abre a janela de fila da impressora padrao.

## Limites conhecidos

- Versao Linux: pasta `fix-printer-linux` (`FIX-PRINTER.sh`). O .bat e a GUI sao so Windows. Nao ha versao iPhone: o iOS nao permite que apps de terceiros
  conversem com impressoras USB, e o caminho por rede do EWR (`--ip`) e bloqueado em varios
  modelos Epson.
- A impressora nao informa a senha do Wi-Fi em que esta. A opcao 18 mostra a senha salva no PC,
  que e a da mesma rede quando PC e impressora estao juntos.
- A busca na rede nao distingue Wi-Fi de cabo de rede: diz so que a impressora esta na rede e o IP.
- Relatorio (19): os contadores de paginas existem so nos modelos em que o banco do EWR os conhece
  (paginas totais em cerca de 360 modelos). A vida restante das almofadas e uma estimativa pelo ritmo
  de uso ate hoje. O historico para comparar fica em `relatorios\historico.json`.
- O monitor le o status da impressora. Erros que so aparecem no visor e nao no status nao sao vistos.
