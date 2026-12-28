# Conferidor de mods - All of Create Aeronautics (servidor dos amigos)
# Confere a pasta mods da instancia do CurseForge contra a lista online, baixa o que falta,
# troca versoes erradas e tira o que nao pode ficar. Nada e apagado: o que sai vai para a
# pasta "mods-removidos-conferidor" dentro da instancia.
param(
  [string]$Instancia = '',
  [ValidateSet('perguntar', 'sim', 'nao')][string]$Opcionais = 'perguntar',
  [switch]$SoConferir,
  [string]$ManifestUrl = 'https://raw.githubusercontent.com/Dollyeee/create-aeronautics-mods/main/manifest.json'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color }

function Get-ModId($path) {
  try {
    $z = [IO.Compression.ZipFile]::OpenRead($path)
    try {
      $e = $z.GetEntry('META-INF/neoforge.mods.toml')
      if (-not $e) { return '' }
      $sr = New-Object IO.StreamReader($e.Open())
      $t = $sr.ReadToEnd(); $sr.Close()
      $m = [regex]::Match($t, '(?s)\[\[mods\]\].*?modId\s*=\s*"([^"]+)"')
      if ($m.Success) { return $m.Groups[1].Value }
      return ''
    } finally { $z.Dispose() }
  } catch { return '' }
}

function Get-Sha512($path) { (Get-FileHash -LiteralPath $path -Algorithm SHA512).Hash.ToLower() }

function Find-Instance {
  $roots = @("$env:USERPROFILE\curseforge\minecraft\Instances", "$env:USERPROFILE\Documents\curseforge\minecraft\Instances")
  foreach ($d in [IO.DriveInfo]::GetDrives()) {
    if ($d.DriveType -eq 'Fixed') {
      $roots += (Join-Path $d.Name 'curseforge\minecraft\Instances')
      $roots += (Join-Path $d.Name 'CurseForge\minecraft\Instances')
    }
  }
  $found = @()
  foreach ($r in ($roots | Select-Object -Unique)) {
    if (Test-Path -LiteralPath $r) {
      $found += Get-ChildItem -LiteralPath $r -Directory | Where-Object { $_.Name -like '*Create Aeronautics*' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'mods')) }
    }
  }
  $found = @($found | Sort-Object FullName -Unique)
  if ($found.Count -eq 1) { return $found[0].FullName }
  if ($found.Count -gt 1) {
    Say 'Achei mais de uma instalacao do modpack:' Yellow
    for ($i = 0; $i -lt $found.Count; $i++) { Say ("  [{0}] {1}" -f ($i + 1), $found[$i].FullName) }
    $n = Read-Host 'Digite o numero da que voce usa para jogar no servidor'
    $k = 0
    if ([int]::TryParse($n, [ref]$k) -and $k -ge 1 -and $k -le $found.Count) { return $found[$k - 1].FullName }
    throw 'Numero invalido.'
  }
  Say 'Nao achei a pasta do modpack sozinho.' Yellow
  Say 'No CurseForge: clique com o botao direito no modpack > Open Folder, e copie o caminho da barra de endereco.'
  $p = (Read-Host 'Cole aqui o caminho da pasta do modpack').Trim('"', ' ')
  if (-not (Test-Path -LiteralPath (Join-Path $p 'mods'))) { throw "Essa pasta nao tem uma pasta 'mods' dentro: $p" }
  return $p
}

Say ''
Say '=== Conferidor de mods - All of Create Aeronautics ===' Cyan

# 1. lista online
try {
  if (Test-Path -LiteralPath $ManifestUrl) { $man = Get-Content -LiteralPath $ManifestUrl -Raw -Encoding UTF8 | ConvertFrom-Json }
  else {
  $wc = New-Object Net.WebClient
  $wc.Encoding = [Text.Encoding]::UTF8
  $wc.Headers.Add('User-Agent', 'conferidor-mods/1.0')
  $sep = '?'; if ($ManifestUrl -match '\?') { $sep = '&' }
  $raw = $wc.DownloadString($ManifestUrl + $sep + 't=' + [DateTime]::UtcNow.Ticks)
  $man = $raw | ConvertFrom-Json
  }
} catch {
  Say "Nao consegui baixar a lista de mods. Confira sua internet e tente de novo. ($($_.Exception.Message))" Red
  exit 1
}
Say ("Lista do servidor: {0} mods extras, atualizada em {1}" -f @($man.mods).Count, $man.atualizado)

# 2. pasta do jogo
try {
  if (-not $Instancia) { $Instancia = Find-Instance }
} catch { Say $_.Exception.Message Red; exit 1 }
$modsDir = Join-Path $Instancia 'mods'
if (-not (Test-Path -LiteralPath $modsDir)) { Say "Pasta de mods nao encontrada: $modsDir" Red; exit 1 }
Say "Pasta do jogo: $Instancia"

$running = @(Get-CimInstance Win32_Process -Filter "Name='javaw.exe' OR Name='java.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.ToLower().Contains($Instancia.ToLower()) })
if ($running.Count -gt 0 -and -not $SoConferir) {
  Say 'O Minecraft desse modpack esta aberto. Feche o jogo e rode o conferidor de novo.' Red
  exit 1
}

# 3. o que existe na pasta
$files = @(Get-ChildItem -LiteralPath $modsDir -Filter *.jar -File)
$byName = @{}
foreach ($f in $files) { $byName[$f.Name.ToLower()] = $f }
$baseNames = @{}
foreach ($b in @($man.base)) { $baseNames[$b.ToLower()] = $true }
$manNames = @{}
foreach ($m in @($man.mods)) { $manNames[$m.nome.ToLower()] = $m }

# jars que nao sao da base nem tem nome da lista: descobrir o que sao (id do mod + hash sob demanda)
$unknown = @()
foreach ($f in $files) {
  $k = $f.Name.ToLower()
  if (-not $baseNames.ContainsKey($k) -and -not $manNames.ContainsKey($k)) {
    $unknown += [pscustomobject]@{ File = $f; ModId = (Get-ModId $f.FullName); Hash = $null; Used = $false }
  }
}

$removedDir = Join-Path $Instancia 'mods-removidos-conferidor'
$tmpDir = Join-Path $Instancia 'conferidor-tmp'
$log = New-Object System.Collections.Generic.List[string]
$problems = New-Object System.Collections.Generic.List[string]

function Move-Out($file, $why) {
  if ($SoConferir) { $log.Add("TIRARIA  $($file.Name)  ($why)"); return }
  New-Item -ItemType Directory -Force -Path $removedDir | Out-Null
  Move-Item -LiteralPath $file.FullName -Destination (Join-Path $removedDir $file.Name) -Force
  $log.Add("TIREI    $($file.Name)  ($why)")
}

# 4. mods proibidos
foreach ($r in @($man.remover)) {
  foreach ($u in $unknown) {
    if (-not $u.Used -and $u.ModId -and $u.ModId -eq $r.modid) { Move-Out $u.File $r.motivo; $u.Used = $true }
  }
}

# 5. opcionais: instalar ou nao
$optMissing = @()
foreach ($m in @($man.mods | Where-Object { $_.grupo -eq 'opcionais' })) {
  $has = $byName.ContainsKey($m.nome.ToLower())
  if (-not $has -and $m.modid) { $has = [bool](@($unknown | Where-Object { $_.ModId -eq $m.modid }).Count) }
  $m | Add-Member -NotePropertyName tem -NotePropertyValue $has -Force
  if (-not $has) { $optMissing += $m }
}
$installOpt = $false
if ($optMissing.Count -gt 0) {
  if ($Opcionais -eq 'sim') { $installOpt = $true }
  elseif ($Opcionais -eq 'perguntar') {
    Say ''
    Say 'Mods opcionais (so melhoram o visual, o servidor funciona sem eles):' Yellow
    foreach ($m in $optMissing) { Say ("  - {0}  ({1:N0} MB)" -f $m.nome, ($m.tamanho / 1MB)) }
    $a = Read-Host 'Instalar os opcionais? [S/N]'
    $installOpt = ($a -match '^[sSyY]')
  }
}

# 6. conferir cada mod da lista
$todo = @()
$ok = 0
foreach ($m in @($man.mods)) {
  if ($m.grupo -eq 'opcionais' -and -not $m.tem -and -not $installOpt) { continue }
  $k = $m.nome.ToLower()
  $good = $false
  if ($byName.ContainsKey($k)) {
    if ((Get-Sha512 $byName[$k].FullName) -eq $m.sha512) { $good = $true }
    else { $log.Add("ARQUIVO DIFERENTE  $($m.nome)  (corrompido ou outra versao com o mesmo nome)") }
  }
  # mesmo mod com outro nome de arquivo ou outra versao
  foreach ($u in $unknown) {
    if ($u.Used) { continue }
    $same = $false
    if ($m.modid -and $u.ModId -eq $m.modid) { $same = $true }
    elseif ($u.File.Length -eq $m.tamanho) {
      if (-not $u.Hash) { $u.Hash = Get-Sha512 $u.File.FullName }
      if ($u.Hash -eq $m.sha512) { $same = $true }
    }
    if (-not $same) { continue }
    if (-not $u.Hash) { $u.Hash = Get-Sha512 $u.File.FullName }
    $u.Used = $true
    if ($u.Hash -eq $m.sha512 -and -not $good) { $good = $true; $log.Add("OK (nome diferente)  $($u.File.Name) = $($m.nome)") }
    elseif ($u.Hash -eq $m.sha512) { Move-Out $u.File "copia repetida de $($m.nome)" }
    else { Move-Out $u.File "versao diferente de $($m.nome)" }
  }
  if ($good) { $ok++ } else { $todo += $m }
}

# 7. baixar o que falta
$done = 0
if ($todo.Count -gt 0) {
  $total = ($todo | Measure-Object -Property tamanho -Sum).Sum
  Say ''
  if ($SoConferir) { Say ("Faltam {0} mods ({1:N0} MB). Modo so-conferir: nada foi baixado." -f $todo.Count, ($total / 1MB)) Yellow }
  else { Say ("Baixando {0} mods ({1:N0} MB)..." -f $todo.Count, ($total / 1MB)) Yellow }
  $i = 0
  foreach ($m in $todo) {
    $i++
    if ($SoConferir) { $log.Add("FALTA    $($m.nome)"); continue }
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    $tmp = Join-Path $tmpDir ($m.sha512.Substring(0, 16) + '.part')
    $success = $false
    for ($try = 1; $try -le 2 -and -not $success; $try++) {
      try {
        Write-Host ("  [{0}/{1}] {2} ({3:N1} MB) " -f $i, $todo.Count, $m.nome, ($m.tamanho / 1MB)) -NoNewline
        Invoke-WebRequest -Uri $m.url -OutFile $tmp -UseBasicParsing -UserAgent 'conferidor-mods/1.0'
        if ((Get-Sha512 $tmp) -ne $m.sha512) { throw 'o arquivo baixado veio diferente do esperado' }
        $dest = Join-Path $modsDir $m.nome
        if (Test-Path -LiteralPath $dest) { Move-Out (Get-Item -LiteralPath $dest) 'arquivo corrompido ou versao antiga' }
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        Write-Host 'ok' -ForegroundColor Green
        $success = $true
      } catch {
        Write-Host ("falhou: " + $_.Exception.Message) -ForegroundColor Red
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
      }
    }
    if ($success) { $done++; $log.Add("BAIXEI   $($m.nome)") } else { $problems.Add("Nao consegui baixar $($m.nome)") }
  }
  if (Test-Path -LiteralPath $tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
}

# 8. base do modpack
$missingBase = @(@($man.base) | Where-Object { -not $byName.ContainsKey($_.ToLower()) })
$leftover = @($unknown | Where-Object { -not $_.Used })

# 9. resumo
Say ''
Say '=== Resultado ===' Cyan
foreach ($l in $log) { Say "  $l" }
Say ("Mods extras certos: {0}   baixados agora: {1}" -f $ok, $done)
if ($missingBase.Count -gt 0) {
  Say ''
  if ($missingBase.Count -gt 20) {
    Say ("ATENCAO: faltam {0} mods do proprio modpack. Parece que a versao do modpack e diferente da do servidor ({1}) ou a instalacao esta incompleta." -f $missingBase.Count, $man.versao_pack) Red
    Say 'No CurseForge, confira a versao do All of Create Aeronautics ou reinstale o modpack.' Red
  } else {
    Say ("ATENCAO: faltam {0} mods do proprio modpack (este programa nao baixa esses):" -f $missingBase.Count) Red
    foreach ($b in $missingBase) { Say "  - $b" Red }
    Say 'No CurseForge: botao direito no modpack > Repair Installation.' Red
  }
  $problems.Add("$($missingBase.Count) mods da base do modpack faltando")
}
if ($leftover.Count -gt 0) {
  Say ''
  Say 'Mods a mais na sua pasta (nao mexi neles; se o jogo nao entrar no servidor, tire estes primeiro):' Yellow
  foreach ($u in $leftover) { Say "  - $($u.File.Name)" Yellow }
}
Say ''
if ($problems.Count -eq 0 -and -not $SoConferir) { Say 'TUDO CERTO! Pode abrir o jogo.' Green }
elseif ($problems.Count -eq 0) { if ($todo.Count -eq 0) { Say 'TUDO CERTO! Nada a corrigir.' Green } else { Say 'Ha mods faltando (rode sem o modo so-conferir para baixar).' Yellow } }
else {
  Say 'Ficou pendente:' Red
  foreach ($p in $problems) { Say "  - $p" Red }
  exit 2
}
exit 0
