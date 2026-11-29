@echo off
chcp 65001 >nul
title Create: Blood, Sweat ^& Oil - Guncelleme
set "BAT_YOLU=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:BAT_YOLU,[Text.Encoding]::UTF8); iex $s.Substring($s.IndexOf('#PS'+'BASLA#'))"
echo.
pause
exit /b
#PSBASLA#
# ---------------------------------------------------------------------------
#  Create: Blood, Sweat & Oil guncelleyici
#  Bu dosyayi CurseForge profil klasorune koy (profil > sag tik > Open Folder)
#  ve oyunu acmadan once cift tikla. Kendi ayarlarina (tuslar, gorus mesafesi,
#  harita, dunyalar) dokunmaz. Her guncellemeden once kubejs ve config yedeklenir.
# ---------------------------------------------------------------------------
$DEPO = 'TeomanOzbakir/guncelleme_yayin'   # GitHub: kullanici-adi/depo-adi

$ErrorActionPreference = 'Stop'
try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  # raw.githubusercontent.com 'main' adresini ~5 dk onbellekte tutuyor (?t= ise yaramiyor).
  # Bu yuzden once en son commit'in kimligi alinir ve dosyalar o commit'in sabit adresinden indirilir.
  $REF = 'main'
  try {
    $c = Invoke-RestMethod -Uri "https://api.github.com/repos/$DEPO/commits/main" -Headers @{ 'User-Agent' = 'modpack-guncelleyici' } -UseBasicParsing
    if ($c.sha -match '^[0-9a-f]{40}$') { $REF = $c.sha }
  } catch { Write-Host '(GitHub API yanit vermedi, onbellekli adres kullaniliyor)' -ForegroundColor DarkGray }
  $SURUM_URL = "https://raw.githubusercontent.com/$DEPO/$REF/surum.txt"
  $PAKET_URL = "https://raw.githubusercontent.com/$DEPO/$REF/guncelleme.zip"
  $kok = Split-Path -Parent $env:BAT_YOLU
  Write-Host '=== Create: Blood, Sweat & Oil guncelleyici ===' -ForegroundColor Cyan
  if (-not (Test-Path -LiteralPath (Join-Path $kok 'mods')) -or -not (Test-Path -LiteralPath (Join-Path $kok 'config'))) {
    throw 'Bu dosyayi CurseForge profil klasorune koy (icinde mods ve config olan klasor). CurseForge: profil > sag tik > Open Folder.'
  }
  if ($DEPO -like 'BURAYA*') { throw 'Indirme baglantilari henuz ayarlanmamis.' }
  $acik = @()
  try { $acik = @(Get-CimInstance Win32_Process -Filter "Name='javaw.exe' OR Name='java.exe'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($kok) }) } catch { }
  if ($acik.Count -gt 0) {
    Write-Host 'Bu profilin oyunu acik. Once oyunu tamamen kapat, sonra tekrar calistir.' -ForegroundColor Yellow
    return
  }
  # Java çöp toplayıcı (2026-11-25): G1 ile sık çökme görüldü -> profilin Java argümanı boşsa ZGC yazılır.
  # Kendi GC ayarını yazmış olana dokunulmaz. CurseForge açıksa yeniden başlatınca görünür.
  try {
    $inst = Join-Path $kok 'minecraftinstance.json'
    if (Test-Path -LiteralPath $inst) {
      $ham = [IO.File]::ReadAllText($inst)
      $m = [regex]::Match($ham, '"javaArgsOverride"\s*:\s*(null|"((?:[^"\\]|\\.)*)")')
      if ($m.Success) {
        $deger = $m.Groups[2].Value
        if ($deger -match 'UseZGC') { }
        elseif ($deger -match 'Use(G1|Parallel|Serial|Shenandoah)GC') { Write-Host '(Java argumaninda baska bir GC ayari var, ZGC eklenmedi.)' -ForegroundColor DarkGray }
        else {
          $yeniArg = ($deger + ' -XX:+UseZGC -XX:+ZGenerational').Trim()
          $ham = $ham.Substring(0, $m.Index) + '"javaArgsOverride":"' + $yeniArg + '"' + $ham.Substring($m.Index + $m.Length)
          [IO.File]::WriteAllText($inst, $ham, (New-Object Text.UTF8Encoding($false)))
          Write-Host 'Java ayari: ZGC acildi (cokmeleri azaltir). CurseForge aciksa kapatip ac.' -ForegroundColor Green
        }
      }
    }
  } catch { Write-Host ('(ZGC ayari yapilamadi: ' + $_.Exception.Message + ')') -ForegroundColor DarkGray }

  # Oyun dili (2026-11-27): Turkce yama geldi -> oyun dili BIR KEZ Turkce yapilir. Sonra Ingilizceye
  # donen oyuncuya bir daha dokunulmaz (.dil_tr isareti).
  try {
    $dilIsaret = Join-Path $kok '.dil_tr'
    $opt = Join-Path $kok 'options.txt'
    if (-not (Test-Path -LiteralPath $dilIsaret) -and (Test-Path -LiteralPath $opt)) {
      $satirlar = [IO.File]::ReadAllLines($opt)
      $bulundu = $false
      for ($i = 0; $i -lt $satirlar.Length; $i++) { if ($satirlar[$i] -like 'lang:*') { $satirlar[$i] = 'lang:tr_tr'; $bulundu = $true } }
      if (-not $bulundu) { $satirlar += 'lang:tr_tr' }
      [IO.File]::WriteAllLines($opt, $satirlar, (New-Object Text.UTF8Encoding($false)))
      Set-Content -LiteralPath $dilIsaret -Value '1'
      Write-Host 'Oyun dili Turkce yapildi (Ayarlar > Dil ile degistirebilirsin).' -ForegroundColor Green
    }
  } catch { Write-Host ('(Dil ayari yapilamadi: ' + $_.Exception.Message + ')') -ForegroundColor DarkGray }

  $yerelDosya = Join-Path $kok '.guncelleme_surum'
  $yerel = 0
  if (Test-Path -LiteralPath $yerelDosya) { $yerel = [int]((Get-Content -LiteralPath $yerelDosya -Raw).Trim()) }

  $tmp = Join-Path $env:TEMP 'silah_guncelleme'
  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null
  Invoke-WebRequest -Uri $SURUM_URL -OutFile "$tmp\surum.txt" -UseBasicParsing
  $metin = (Get-Content -LiteralPath "$tmp\surum.txt" -Raw).Trim()
  if ($metin -notmatch '^\d+$') { throw 'Surum bilgisi okunamadi (baglanti calismiyor olabilir).' }
  $uzak = [int]$metin

  # Cift modlar (2026-11-29): ayni mod kimligine (mods.toml [[mods]] modId kumesi) sahip birden fazla jar varsa
  # (eski CurseForge kopyasi + paketteki, ya da eski surum kalmis) paketteki tutulur, digerleri cift_mod_yedek'e tasinir.
  # Paket listesi (mods_liste.txt) her calismada indirilir; ikisi de paket disindaysa sadece uyari verilir.
  $ciftTemizle = {
    try {
      $paketListe = @{}
      try {
        Invoke-WebRequest -Uri "https://raw.githubusercontent.com/$DEPO/$REF/mods_liste.txt" -OutFile "$tmp\mods_liste.txt" -UseBasicParsing
        Get-Content -LiteralPath "$tmp\mods_liste.txt" -Encoding UTF8 | ForEach-Object { if ($_.Trim()) { $paketListe[$_.Trim().ToLower()] = 1 } }
      } catch { }
      Add-Type -AssemblyName System.IO.Compression.FileSystem
      $grup = @{}
      foreach ($j in Get-ChildItem -LiteralPath (Join-Path $kok 'mods') -Filter *.jar -File) {
        $ids = @()
        try {
          $z = [IO.Compression.ZipFile]::OpenRead($j.FullName)
          try {
            $e = $z.GetEntry('META-INF/neoforge.mods.toml'); if (-not $e) { $e = $z.GetEntry('META-INF/mods.toml') }
            if ($e) {
              $sr = New-Object IO.StreamReader($e.Open()); $t = $sr.ReadToEnd(); $sr.Close()
              $bolum = ''
              foreach ($sat in ($t -split "`n")) {
                $s2 = $sat.Trim()
                if ($s2 -match '^\[\[?\s*([^\]]+?)\s*\]\]?') { $bolum = $Matches[1]; continue }
                if ($bolum -eq 'mods' -and $s2 -match '^modId\s*=\s*["'']([^"'']+)["'']') { $ids += $Matches[1] }
              }
            }
          } finally { $z.Dispose() }
        } catch { }
        if ($ids.Count -eq 0) { continue }
        $anahtar = (@($ids | Sort-Object -Unique) -join ',')
        if (-not $grup.ContainsKey($anahtar)) { $grup[$anahtar] = New-Object System.Collections.ArrayList }
        [void]$grup[$anahtar].Add($j)
      }
      $ciftKlasor = Join-Path $kok 'cift_mod_yedek'
      foreach ($g in $grup.GetEnumerator()) {
        if ($g.Value.Count -lt 2) { continue }
        $paketteki = @($g.Value | Where-Object { $paketListe.ContainsKey($_.Name.ToLower()) })
        if ($paketteki.Count -eq 0) { Write-Host ('  UYARI: ayni mod iki kez var: ' + (($g.Value | ForEach-Object { $_.Name }) -join ' + ') + ' (birini CurseForge''dan kaldir)') -ForegroundColor Yellow; continue }
        $tut = $paketteki[0]
        foreach ($f in $g.Value) {
          if ($f.FullName -eq $tut.FullName) { continue }
          New-Item -ItemType Directory -Force -Path $ciftKlasor | Out-Null
          Move-Item -LiteralPath $f.FullName -Destination (Join-Path $ciftKlasor $f.Name) -Force
          Write-Host "  cift mod kaldirildi: $($f.Name) (kalan: $($tut.Name))" -ForegroundColor Yellow
        }
      }
    } catch { Write-Host ('(Cift mod kontrolu yapilamadi: ' + $_.Exception.Message + ')') -ForegroundColor DarkGray }
  }

  # Kaynak paketi (2026-11-30): Punchy Moves'un animasyonlari Fluid & Foolish paketinde. Yapimcisi yeniden dagitima izin
  # vermiyor -> paketin icinde degil; her oyuncuda resmi Modrinth adresinden indirilir, SHA1 dogrulanir ve BIR KEZ acilir
  # (.punchy_rp isareti; sonra kapatan oyuncuya dokunulmaz). Punchy Moves kurulu degilse hicbir sey yapmaz.
  $kaynakPaketi = {
    try {
      $rpAd = 'FluidFoolish-1.0.1.zip'
      $rpSha = '45a52f5456bc56686e1587dcc182c3e4601baec8'
      $rpUrl = 'https://cdn.modrinth.com/data/fQdwNxte/versions/UAp4jRDk/Fluid%20%26%20Foolish%201.0.1.zip'
      if (@(Get-ChildItem -LiteralPath (Join-Path $kok 'mods') -Filter 'punchy-moves-*.jar' -File).Count -eq 0) { return }
      $rpKlasor = Join-Path $kok 'resourcepacks'
      $rpYol = Join-Path $rpKlasor $rpAd
      if (-not (Test-Path -LiteralPath $rpYol)) {
        New-Item -ItemType Directory -Force -Path $rpKlasor | Out-Null
        $rpGecici = Join-Path $tmp $rpAd
        Invoke-WebRequest -Uri $rpUrl -OutFile $rpGecici -UseBasicParsing
        if ((Get-FileHash -LiteralPath $rpGecici -Algorithm SHA1).Hash.ToLower() -ne $rpSha) { throw 'indirilen dosya dogrulanamadi' }
        Copy-Item -LiteralPath $rpGecici -Destination $rpYol
        Write-Host 'Kaynak paketi indirildi: Fluid & Foolish (Punchy Moves animasyonlari).' -ForegroundColor Green
      }
      $rpIsaret = Join-Path $kok '.punchy_rp'
      $rpOpt = Join-Path $kok 'options.txt'
      if (-not (Test-Path -LiteralPath $rpIsaret) -and (Test-Path -LiteralPath $rpOpt)) {
        $rpSat = [IO.File]::ReadAllLines($rpOpt)
        $rpOk = $false
        for ($i = 0; $i -lt $rpSat.Length; $i++) {
          if ($rpSat[$i] -notmatch '^resourcePacks:\[(.*)\]\s*$') { continue }
          $rpIc = $Matches[1]
          if (-not $rpIc.Contains($rpAd)) {
            $rpYeni = '"file/' + $rpAd + '"'
            $rpSat[$i] = 'resourcePacks:[' + $(if ($rpIc.Trim()) { $rpIc + ',' + $rpYeni } else { $rpYeni }) + ']'
          }
          $rpOk = $true
        }
        if ($rpOk) {
          [IO.File]::WriteAllLines($rpOpt, $rpSat, (New-Object Text.UTF8Encoding($false)))
          Set-Content -LiteralPath $rpIsaret -Value '1'
          Write-Host 'Kaynak paketi acildi (Ayarlar > Kaynak Paketleri''nden kapatabilirsin).' -ForegroundColor Green
        }
      }
    } catch { Write-Host ('(Kaynak paketi kurulamadi: ' + $_.Exception.Message + ')') -ForegroundColor DarkGray }
  }

  if ($uzak -le $yerel) { & $ciftTemizle; & $kaynakPaketi; Write-Host "Guncelsin (surum $yerel). Oyunu acabilirsin." -ForegroundColor Green; return }

  Write-Host "Yeni surum $uzak indiriliyor (sendeki: $yerel)..."
  Invoke-WebRequest -Uri $PAKET_URL -OutFile "$tmp\paket.zip" -UseBasicParsing
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $ac = "$tmp\paket"
  try { [IO.Compression.ZipFile]::ExtractToDirectory("$tmp\paket.zip", $ac) } catch { throw 'Indirilen paket acilamadi (baglanti calismiyor olabilir).' }
  if (-not (Test-Path -LiteralPath "$ac\kubejs_liste.txt")) { throw 'Indirilen paket eksik.' }

  # Yedek (son 3 yedek tutulur)
  $yedekKok = Join-Path $kok 'guncelleme_yedek'
  $yedek = Join-Path $yedekKok (Get-Date -Format 'yyyyMMdd_HHmmss')
  New-Item -ItemType Directory -Force -Path $yedek | Out-Null
  foreach ($d in 'kubejs','config','defaultconfigs') { $p = Join-Path $kok $d; if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination (Join-Path $yedek $d) -Recurse } }
  Get-ChildItem -LiteralPath $yedekKok -Directory | Sort-Object Name -Descending | Select-Object -Skip 3 | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
  Write-Host "Yedek alindi: $yedek"

  # kubejs: pakette olmayan dosyalari sil (kubejs/config haric)
  $liste = @{}
  Get-Content -LiteralPath "$ac\kubejs_liste.txt" -Encoding UTF8 | ForEach-Object { if ($_.Trim()) { $liste[$_.Trim()] = 1 } }
  $kjs = Join-Path $kok 'kubejs'
  if (Test-Path -LiteralPath $kjs) {
    Get-ChildItem -LiteralPath $kjs -Recurse -File | ForEach-Object {
      $rel = 'kubejs/' + ($_.FullName.Substring($kjs.Length + 1) -replace '\\', '/')
      if ($rel -notlike 'kubejs/config/*' -and -not $liste.ContainsKey($rel)) { Remove-Item -LiteralPath $_.FullName -Force }
    }
  }
  # Yeni dosyalari kopyala
  $adet = 0
  foreach ($d in 'kubejs','config','defaultconfigs','mods') {
    $s = Join-Path $ac $d
    if (-not (Test-Path -LiteralPath $s)) { continue }
    Get-ChildItem -LiteralPath $s -Recurse -File | ForEach-Object {
      $dst = Join-Path (Join-Path $kok $d) $_.FullName.Substring($s.Length + 1)
      $klasor = Split-Path -Parent $dst
      if (-not (Test-Path -LiteralPath $klasor)) { New-Item -ItemType Directory -Force -Path $klasor | Out-Null }
      Copy-Item -LiteralPath $_.FullName -Destination $dst -Force
      $adet++
    }
  }
  # Kaldirilan modlar
  if (Test-Path -LiteralPath "$ac\mods_sil.txt") {
    Get-Content -LiteralPath "$ac\mods_sil.txt" -Encoding UTF8 | Where-Object { $_.Trim() } | ForEach-Object {
      $desen = $_.Trim()
      Get-ChildItem -LiteralPath (Join-Path $kok 'mods') -File | Where-Object { $_.Name -like $desen -and -not (Test-Path -LiteralPath (Join-Path "$ac\mods" $_.Name)) } | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; Write-Host "  mod silindi: $($_.Name)" }
    }
  }
  & $ciftTemizle
  & $kaynakPaketi
  Set-Content -LiteralPath $yerelDosya -Value "$uzak"
  Write-Host "Guncelleme tamam! ($adet dosya)" -ForegroundColor Green
  Get-Content -LiteralPath "$ac\degisiklikler.txt" -Encoding UTF8 | ForEach-Object { Write-Host "  $_" }
  # Guncelleyicinin kendisi: paketteki yeni guncelle.bat eskisinin yerine gecer.
  # (Ilk 8 satir hep ayni kalmali: cmd dosyayi kaldigi yerden okumaya devam eder.)
  $yeniBat = "$ac\guncelle.bat"
  if ((Test-Path -LiteralPath $yeniBat) -and ((Get-FileHash -LiteralPath $yeniBat).Hash -ne (Get-FileHash -LiteralPath $env:BAT_YOLU).Hash)) {
    Copy-Item -LiteralPath $yeniBat -Destination $env:BAT_YOLU -Force
    Write-Host '  guncelleyici de yenilendi.'
  }
  Remove-Item -LiteralPath $tmp -Recurse -Force
} catch {
  Write-Host ('HATA: ' + $_.Exception.Message) -ForegroundColor Red
  Write-Host 'Hicbir dosya bozulmadi ise oyunu acabilirsin; sorun devam ederse bu ekranin goruntusunu gonder.'
}