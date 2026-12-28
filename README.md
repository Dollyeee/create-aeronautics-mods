# Conferidor de mods - All of Create Aeronautics

Lista dos mods extras do nosso servidor de Minecraft (modpack All of Create Aeronautics 3.5, Minecraft 1.21.1, NeoForge) e um programa que confere a instalacao de cada jogador.

## Como usar

1. Instale o modpack **All of Create Aeronautics** pelo CurseForge e abra o jogo uma vez.
2. Feche o jogo.
3. Baixe o arquivo [`Conferir Mods.bat`](https://github.com/Dollyeee/create-aeronautics-mods/raw/main/Conferir%20Mods.bat) e de dois cliques nele.
4. Se o Windows mostrar um aviso, clique em "Mais informacoes" e depois em "Executar assim mesmo".

O programa:

- acha a pasta do modpack no seu CurseForge;
- compara seus mods com a lista do servidor (`manifest.json`), arquivo por arquivo;
- baixa o que falta direto do Modrinth e do CurseForge e confere se o download chegou inteiro;
- troca versoes erradas e tira mods que travam o jogo;
- pergunta se voce quer os mods opcionais (so visuais).

Nada e apagado: o que sai da pasta `mods` vai para `mods-removidos-conferidor`, dentro da pasta do modpack.

Rode de novo sempre que o servidor ganhar mods novos. O mesmo arquivo `.bat` serve para sempre: ele busca a lista atual toda vez.

## Arquivos

- `manifest.json`: a lista de mods (nome, tamanho, hash SHA-512 e link de download).
- `conferir.ps1`: o programa (PowerShell).
- `Conferir Mods.bat`: atalho que baixa e roda o `conferir.ps1` mais recente.
