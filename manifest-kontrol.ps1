# AndroidManifest.xml teşhis aracı
# Kullanım (proje kökünde):
#   powershell -ExecutionPolicy Bypass -File manifest-kontrol.ps1
#   powershell -ExecutionPolicy Bypass -File manifest-kontrol.ps1 -Path "export\release\android\bin\app\src\main\AndroidManifest.xml"

param(
    [string]$Path = "export\release\android\bin\app\src\main\AndroidManifest.xml"
)

function Write-Head($t) { Write-Host ""; Write-Host "=== $t ===" -ForegroundColor Cyan }

if (-not (Test-Path $Path)) {
    Write-Host "Dosya bulunamadi: $Path" -ForegroundColor Red
    Write-Host "Once export/gradle calistirilmis olmali (lime build android)." -ForegroundColor Yellow
    exit 1
}

$full = (Resolve-Path $Path).Path
$bytes = [System.IO.File]::ReadAllBytes($full)
$text = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
$lines = [System.IO.File]::ReadAllLines($full, [System.Text.Encoding]::UTF8)

Write-Head "DOSYA"
Write-Host "Yol      : $full"
Write-Host ("Boyut    : {0} bayt, {1} satir" -f $bytes.Length, $lines.Length)
$bom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
Write-Host ("BOM      : {0}" -f $(if ($bom) { "VAR (sorun olabilir)" } else { "yok" }))
Write-Host ("Satir sonu: {0}" -f $(if ($text -match "`r`n") { "CRLF" } else { "LF" }))

Write-Head "XML GECERLILIGI"
$settings = New-Object System.Xml.XmlReaderSettings
$settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
$reader = $null
try {
    $reader = [System.Xml.XmlReader]::Create($full, $settings)
    while ($reader.Read()) { }
    Write-Host "XML GECERLI - parse hatasi yok." -ForegroundColor Green
}
catch [System.Xml.XmlException] {
    $ex = $_.Exception
    Write-Host ("XML HATASI: satir {0}, kolon {1}" -f $ex.LineNumber, $ex.LinePosition) -ForegroundColor Red
    Write-Host ("Mesaj    : {0}" -f $ex.Message) -ForegroundColor Red

    $from = [Math]::Max(0, [int]$ex.LineNumber - 4)
    $to = [Math]::Min($lines.Length - 1, [int]$ex.LineNumber + 3)
    Write-Host ""
    for ($i = $from; $i -le $to; $i++) {
        $mark = $(if (($i + 1) -eq [int]$ex.LineNumber) { ">>" } else { "  " })
        $color = $(if (($i + 1) -eq [int]$ex.LineNumber) { "Red" } else { "Gray" })
        $num = ($i + 1).ToString().PadLeft(4)
        Write-Host ("{0} {1}| {2}" -f $mark, $num, $lines[$i]) -ForegroundColor $color
        if (($i + 1) -eq [int]$ex.LineNumber) {
            $pad = " " * [Math]::Max(0, [int]$ex.LinePosition - 1)
            Write-Host ("      {0}^" -f $pad) -ForegroundColor Yellow
        }
    }
}
finally {
    if ($reader -ne $null) { $reader.Close() }
}

Write-Head "COZULMEMIS LIME SABLON DEGISKENLERI (::TOKEN::)"
$tokens = Select-String -Path $full -Pattern '::[A-Za-z0-9_]+::' -AllMatches
if ($tokens) {
    foreach ($t in $tokens) {
        Write-Host ("satir {0}: {1}" -f $t.LineNumber, $t.Line.Trim()) -ForegroundColor Yellow
    }
    Write-Host "Bu satirlar manifest bozulmasinin klasik sebebidir (bos deger / tanimsiz degisken)." -ForegroundColor Yellow
}
else { Write-Host "Yok." -ForegroundColor Green }

Write-Head "BOZUK ATTRIBUTE / KARAKTER TARAMASI"
$problems = 0
for ($i = 0; $i -lt $lines.Length; $i++) {
    $l = $lines[$i]
    $n = $i + 1
    if ($l -match '=\s*(""|'')') { Write-Host ("satir {0}: BOS attribute -> {1}" -f $n, $l.Trim()) -ForegroundColor Yellow; $problems++ }
    if ($l -match '(^|[^&])&(?![a-zA-Z]+;|#\d+;|#x[0-9a-fA-F]+;)') { Write-Host ("satir {0}: KACISLANMAMIS & -> {1}" -f $n, $l.Trim()) -ForegroundColor Yellow; $problems++ }
    if ($l -match '[\u00C0-\uFFFF]') { Write-Host ("satir {0}: ASCII disi karakter -> {1}" -f $n, $l.Trim()) -ForegroundColor Yellow; $problems++ }
    if (($l -match '<data ') -and ($l -match '\\\.zip')) { }
}
if ($problems -eq 0) { Write-Host "Sorun bulunamadi." -ForegroundColor Green }

Write-Head "ATTRIBUTE TEKRARI (ayni satirda)"
$dup = 0
for ($i = 0; $i -lt $lines.Length; $i++) {
    $l = $lines[$i]
    $names = [regex]::Matches($l, '([A-Za-z_:][A-Za-z0-9_.:-]*)\s*=\s*"') | ForEach-Object { $_.Groups[1].Value }
    $g = $names | Group-Object | Where-Object { $_.Count -gt 1 }
    if ($g) {
        Write-Host ("satir {0}: tekrar eden -> {1}" -f ($i + 1), (($g | ForEach-Object { $_.Name }) -join ", ")) -ForegroundColor Yellow
        $dup++
    }
}
if ($dup -eq 0) { Write-Host "Tekrar yok." -ForegroundColor Green }

Write-Head "OZET"
Write-Host "Parse hatasi varsa: export klasorunu silip yeniden export et (lime build android -release)."
Write-Host "Hata yok ama Gradle yine FAILED diyorsa: AndroidManifest.xml disinda bir sey (gradle cache) ->"
Write-Host "  cd export\release\android\bin" 
Write-Host "  gradlew --stop ve gradlew clean assembleDebug"
