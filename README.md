# Conferidor de mods - All of Create Aeronautics

Lista dos mods extras do nosso servidor de Minecraft (modpack All of Create Aeronautics 3.5, Minecraft 1.21.1, NeoForge) e um programa que confere a instalacao de cada jogador.

## Como usar

1. Instale o modpack **All of Create Aeronautics** pelo CurseForge e abra o jogo uma vez.
2. Feche o jogo.
3. Baixe o arquivo por este link direto: [ConferirMods.bat](https://github.com/Dollyeee/create-aeronautics-mods/releases/latest/download/ConferirMods.bat). De dois cliques nele.
4. Se o Windows mostrar um aviso, clique em "Mais informacoes" e depois em "Executar assim mesmo".

O programa:

- acha a pasta do modpack no seu CurseForge;
- compara seus mods com a lista do servidor (`manifest.json`), arquivo por arquivo;
- baixa o que falta direto do Modrinth e do CurseForge e confere se o download chegou inteiro;
- troca versoes erradas e tira mods que travam o jogo;
- pergunta se voce quer os mods opcionais (so visuais).

Nada e apagado: o que sai da pasta `mods` vai para `mods-removidos-conferidor`, dentro da pasta do modpack.

Se a janela fechar sozinha ou der erro, mande o arquivo `%TEMP%\conferidor-mods.log` (cole esse caminho na barra do Explorador de Arquivos) para quem cuida do servidor.

Rode de novo sempre que o servidor ganhar mods novos. O mesmo arquivo `.bat` serve para sempre: ele busca a lista atual toda vez.

## Arquivos

- `manifest.json`: a lista de mods (nome, tamanho, hash SHA-512 e link de download).
- `conferir.ps1`: o programa (PowerShell).
- `ConferirMods.bat`: atalho que baixa e roda o `conferir.ps1` mais recente.
