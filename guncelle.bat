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
  # 2026-12-25: ana menudeki "Guncelle" dugmesi bu dosyayi acip oyunu kapatir; oyunun surec numarasi CBSO_OYUNDAN'da gelir.
  $oyundan = "$env:CBSO_OYUNDAN" -match '^\d+$'
  if ($oyundan) {
    Write-Host 'Oyunun kapanmasi bekleniyor...'
    try { Wait-Process -Id ([int]$env:CBSO_OYUNDAN) -Timeout 120 -ErrorAction Stop } catch { }
  }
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
          # 2026-12-25: CurseForge acikken yazilan ayarin ustune kendi kopyasini yaziyor, ayar kayboluyor (her calismada yeniden denenir)
          if (@(Get-Process -Name 'CurseForge' -ErrorAction SilentlyContinue).Count -gt 0) { Write-Host '(Java ayari ZGC cokmeleri azaltir, ama CurseForge acikken kalici olmuyor. Bir ara CurseForge tamamen kapaliyken bu dosyayi bir kez calistir.)' -ForegroundColor DarkGray }
          else { Write-Host 'Java ayari: ZGC acildi (cokmeleri azaltir).' -ForegroundColor Green }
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
        # 2026-12-02: bizim modlarimiz (sunucu_*) icin liste indirilemezse en yeni surum tutulur
        if ($paketteki.Count -eq 0 -and $g.Key -like 'sunucu_*') { $paketteki = @($g.Value | Sort-Object { try { [version]($_.BaseName -replace '^.*-', '') } catch { [version]'0.0' } } -Descending | Select-Object -First 1) }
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

  # 2026-12-02 (kullanici: eski modlarimiz bazi oyuncularda kaliyordu): paket listesinde olmayan sunucu_bakim/piyasa/zindan jar'lari
  $eskiBizim = {
    try {
      if (-not (Test-Path -LiteralPath "$tmp\mods_liste.txt")) { return }
      $pl = @{}; Get-Content -LiteralPath "$tmp\mods_liste.txt" -Encoding UTF8 | ForEach-Object { if ($_.Trim()) { $pl[$_.Trim().ToLower()] = 1 } }
      if (-not ($pl.Keys | Where-Object { $_ -like 'sunucu_*' })) { return }
      foreach ($f in Get-ChildItem -LiteralPath (Join-Path $kok 'mods') -File | Where-Object { $_.Name -match '^sunucu_(bakim|piyasa|zindan)-.*\.jar' -and -not $pl.ContainsKey($_.Name.ToLower()) }) {
        $aile = ($f.Name -replace '-[^-]*$', '').ToLower()
        $guncel = @($pl.Keys | Where-Object { $_ -like ($aile + '-*.jar') })
        if (-not ($guncel | Where-Object { Test-Path -LiteralPath (Join-Path (Join-Path $kok 'mods') $_) })) {
          Remove-Item -LiteralPath $yerelDosya -Force -ErrorAction SilentlyContinue   # yenisi eksik: bir sonraki calismada tam guncelleme
          Write-Host "  UYARI: $($f.Name) eski, yenisi yok. Guncelleyiciyi bir kez daha calistir." -ForegroundColor Yellow
          $script:yarim = $true
          continue
        }
        $hedef = Join-Path $kok 'cift_mod_yedek'; New-Item -ItemType Directory -Force -Path $hedef | Out-Null
        Move-Item -LiteralPath $f.FullName -Destination (Join-Path $hedef $f.Name) -Force
        Write-Host "  eski mod kaldirildi: $($f.Name)" -ForegroundColor Yellow
      }
    } catch { Write-Host ('(Eski mod temizligi yapilamadi: ' + $_.Exception.Message + ')') -ForegroundColor DarkGray }
  }
  # 2026-12-07 (v133): buyuk mod guncellemeleri zip'e sigmiyor (GitHub 100 MB siniri). Liste (mods_indir.txt) her calismada
  # depodan okunur, jar'lar Modrinth'ten indirilir ve SHA1 ile dogrulanir. Satir: eski1.jar,eski2.jar|yeni.jar|url|sha1.
  # Sadece eskisi (ya da yenisi) olan oyuncuda calisir; yenisi indirilip dogrulanmadan eskisi silinmez. Indirme bozulursa
  # hata verir (surum yazilmaz), bir sonraki calismada tekrar dener. Her calismada da bakildigi icin eski guncelleyiciyle
  # surumu almis oyuncu bir sonraki calistirmada eksiklerini alir.
  $modIndir = {
    $liste = Join-Path $tmp 'mods_indir.txt'
    try { Invoke-WebRequest -Uri "https://raw.githubusercontent.com/$DEPO/$REF/mods_indir.txt" -OutFile $liste -UseBasicParsing } catch { return }
    $modsK = Join-Path $kok 'mods'
    $eskiIlerleme = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'
    try {
      foreach ($sat in (Get-Content -LiteralPath $liste -Encoding UTF8)) {
        $parca = $sat.Trim() -split '\|'
        if ($parca.Count -lt 4) { continue }
        $eskiler = @($parca[0] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $yeniAd = $parca[1].Trim(); $url = $parca[2].Trim(); $sha = $parca[3].Trim().ToLower()
        if ($url -notlike 'https://cdn.modrinth.com/*') { continue }
        $yeniYol = Join-Path $modsK $yeniAd
        $varEski = @($eskiler | Where-Object { $_ -ne $yeniAd -and (Test-Path -LiteralPath (Join-Path $modsK $_)) })
        $yeniVar = Test-Path -LiteralPath $yeniYol
        if (-not $yeniVar -and $varEski.Count -eq 0) { continue }
        if (-not $yeniVar -or (Get-FileHash -LiteralPath $yeniYol -Algorithm SHA1).Hash.ToLower() -ne $sha) {
          Write-Host "  indiriliyor: $yeniAd"
          $inen = Join-Path $tmp $yeniAd
          Invoke-WebRequest -Uri $url -OutFile $inen -UseBasicParsing
          if ((Get-FileHash -LiteralPath $inen -Algorithm SHA1).Hash.ToLower() -ne $sha) { throw "$yeniAd indirildi ama dosya bozuk (SHA1 uymuyor). Guncelleyiciyi tekrar calistir." }
          Move-Item -LiteralPath $inen -Destination $yeniYol -Force
          $script:indirilen++
        }
        foreach ($ea in $varEski) { Remove-Item -LiteralPath (Join-Path $modsK $ea) -Force; Write-Host "  eski surum silindi: $ea" }
      }
    } finally { $ProgressPreference = $eskiIlerleme }
  }
  $script:indirilen = 0
  $script:yarim = $false
  if ($uzak -le $yerel) { & $modIndir; & $ciftTemizle; & $eskiBizim; if ($script:yarim) { Write-Host 'Eksik dosya var: guncelleyiciyi bir kez daha calistir, oyunu sonra ac.' -ForegroundColor Yellow } else { Write-Host "Guncelsin (surum $yerel). Oyunu acabilirsin." -ForegroundColor Green }; return }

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
  & $modIndir
  # Kaldirilan modlar
  if (Test-Path -LiteralPath "$ac\mods_sil.txt") {
    Get-Content -LiteralPath "$ac\mods_sil.txt" -Encoding UTF8 | Where-Object { $_.Trim() } | ForEach-Object {
      $desen = $_.Trim()
      Get-ChildItem -LiteralPath (Join-Path $kok 'mods') -File | Where-Object { $_.Name -like $desen -and -not (Test-Path -LiteralPath (Join-Path "$ac\mods" $_.Name)) } | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; Write-Host "  mod silindi: $($_.Name)" }
    }
  }
  & $ciftTemizle
  & $eskiBizim
  Set-Content -LiteralPath $yerelDosya -Value "$uzak"
  Write-Host "Guncelleme tamam! ($adet dosya)" -ForegroundColor Green
  Get-Content -LiteralPath "$ac\degisiklikler.txt" -Encoding UTF8 | ForEach-Object { Write-Host "  $_" }
  Write-Host "Simdi oyunu CurseForge'dan yeniden acabilirsin." -ForegroundColor Green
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