# FIX-PRINTER (Linux)

Versao Linux do console de reparo, com o mesmo visual do FIX-PRINTER.bat: menu numerado,
faccoes (o tema fica em `/tmp/cyberdeck_active_theme.txt`) e falas.

**Sem tematica:** na tela de faccao, escolha `N` (ou `F` no menu). O programa abre sem personagens,
falas e sem o visual cyberpunk. A escolha fica no arquivo `modo-neutro.txt`, ao lado do
`FIX-PRINTER.sh`; apague o arquivo ou escolha uma faccao para voltar ao tema cyberpunk.

## Arquivos

| Arquivo | O que e |
| --- | --- |
| `FIX-PRINTER.sh` | Menu principal. Abra com `./FIX-PRINTER.sh` (ou `bash FIX-PRINTER.sh`). |
| `fixprinter_diag.py` | Diagnostico, relatorio e monitor (mesmas regras do FIX-PRINTER-DIAG.ps1). |
| `EWR/` | Motor EWR. Criada pelo proprio script na primeira vez, se voce aceitar o download. |
| `relatorios/` | Relatorios salvos (TXT, HTML e `historico.json`). |

O catalogo de erros e o mesmo do Windows: `../fix-printer-windows/epson-errors.json`.
O QR code usa a mesma pagina do Windows: `../fix-printer-windows/qr-impressora.html` e `qrcode.min.js`.
Se copiar so esta pasta para outro computador, leve `epson-errors.json`, `qr-impressora.html` e
`qrcode.min.js` junto (ao lado do `.sh`).

## Requisitos

- `bash`, `python3`, `curl` (ou `wget`) e `tar`. Ja vem na maioria das distribuicoes.
- CUPS para as opcoes 1 a 7 (`lpstat`, `lp`, `cancel`).
- Opcional: GitHub CLI (`gh`, logado com `gh auth login`) para verificar a origem do EWR.
- Opcional: NetworkManager (`nmcli`) para mostrar o Wi-Fi e a senha (opcoes 17 e 18).

## Primeiro uso

    chmod +x FIX-PRINTER.sh
    ./FIX-PRINTER.sh

Sem o EWR, o script oferece baixar. Ele:
1. consulta a ultima versao em github.com/RxNaison/Epson-Waste-Reset e escolhe o arquivo da sua
   maquina (`-linux.tar.gz`, `-linux-aarch64.tar.gz` ou `-linux-armhf.tar.gz` para Raspberry Pi);
2. pergunta antes de baixar, mostrando nome e tamanho;
3. verifica a origem com `gh attestation verify` (se falhar, descarta e nao instala;
   sem o `gh`, avisa e pergunta se segue);
4. extrai em `./EWR` e, se o pacote trouxer a regra udev, oferece instalar (pede sudo).

Opcao **21** atualiza o EWR para a versao mais recente.

## USB e sudo

O acesso direto ao USB exige root. Sem a regra udev, o FIX-PRINTER chama o EWR com `sudo`
nas opcoes pelo cabo e pede a senha uma vez. Pela rede (IP) nao precisa de sudo.
Com os pacotes `.deb`/`.rpm` oficiais do EWR a regra ja vem instalada.

## Opcoes

| # | Opcao |
| --- | --- |
| 1-7 | CUPS: impressoras, padrao, filas, reiniciar CUPS, limpar fila, ver fila, pagina de teste |
| 8, 9 | EWR: listar Epson (USB e rede), status e contadores |
| 10 | Manutencao da cabeca: mostra so o que o modelo tem |
| 11, 12 | Diagnostico de erros explicado; consulta de codigo e luzes |
| 13 | Reset das almofadas (pede a palavra `RESETAR`) |
| 15 | Rotina rapida (4 + 7) |
| 16 | Monitorar erros em tempo real (avisa erro ja presente na primeira leitura) |
| 17, 18 | Impressoras na rede com IP; senha do Wi-Fi deste computador |
| 19 | Relatorio completo, sem testes |
| 20 | QR code da impressora para o celular (pagina no navegador, no tema da faccao) |
| 21 | Instalar / atualizar o motor EWR |

## QR code (opcao 20)

Busca as Epson na rede (ou voce digita o IP), gera `/tmp/fixprinter_qr.html` com o tema da faccao
ativa e abre com `xdg-open`. O QR leva `http://IP/`: no celular, abra o app FIX-PRINTER > **2.Q** e
aponte para a tela. Tem o botao **IMPRIMIR ETIQUETA**. Sem interface grafica (SSH), o script mostra o
caminho do arquivo para abrir em outro lugar.

## Limites

- Escrito e conferido no Windows (sintaxe e logica com dados simulados); ainda nao rodou numa
  maquina Linux com impressora.
