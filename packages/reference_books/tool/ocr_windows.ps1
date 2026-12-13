# Reads every page of a scanned PDF with Windows' own OCR (Windows.Media.Ocr) and saves
# one UTF-8 text file per page: <Out>\page-NNN.txt.
#
# Run it with Windows PowerShell 5.1 (powershell.exe, not pwsh), which can reach the
# Windows OCR engine:
#
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ocr_windows.ps1 `
#     -Pdf "<book>.pdf" -Out "<book>.text" -Poppler "<folder holding pdftoppm.exe>" [-Dpi 150]
#
# Pages that already have a non-empty file are skipped, so a stopped run can be started
# again. A page that gives fewer than 50 words (-TurnBelow) is turned a quarter clockwise
# and read again, because big tables and some figures are printed sideways; the reading
# with more words is kept, and a turned page is listed in <Out>\turned.txt.
#
# The text is written by the script itself, never through the console, so characters
# such as the degree sign and ohm sign survive.
param(
  [Parameter(Mandatory = $true)][string]$Pdf,
  [Parameter(Mandatory = $true)][string]$Out,
  [Parameter(Mandatory = $true)][string]$Poppler,
  [int]$Dpi = 150,
  [int]$From = 1,
  [int]$To = 0,
  [int]$TurnBelow = 50
)
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Runtime.WindowsRuntime
Add-Type -AssemblyName System.Drawing
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]

# Windows' OCR calls are asynchronous; this waits for one to finish and returns its result.
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Wait-Operation($operation, [type]$type) {
  $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation))
  $task.Wait(-1) | Out-Null
  $task.Result
}

$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if ($null -eq $engine) { throw 'Windows has no OCR language installed for this user.' }

function Read-Picture([string]$path) {
  $file = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
  $stream = Wait-Operation ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) `
    ([Windows.Storage.Streams.IRandomAccessStream])
  try {
    $decoder = Wait-Operation ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) `
      ([Windows.Graphics.Imaging.BitmapDecoder])
    $bitmap = Wait-Operation ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $result = Wait-Operation ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
    return @($result.Lines | ForEach-Object { $_.Text })
  } finally {
    $stream.Dispose()
  }
}

function Measure-Words([string[]]$lines) {
  (($lines -join ' ') -split '\s+' | Where-Object { $_ -ne '' }).Count
}

function Save-Turned([string]$from, [string]$to) {
  $picture = [System.Drawing.Image]::FromFile($from)
  try {
    $picture.RotateFlip([System.Drawing.RotateFlipType]::Rotate90FlipNone)
    $picture.Save($to, [System.Drawing.Imaging.ImageFormat]::Png)
  } finally {
    $picture.Dispose()
  }
}

$Pdf = [IO.Path]::GetFullPath($Pdf)
$Out = [IO.Path]::GetFullPath($Out)
$pdftoppm = Join-Path $Poppler 'pdftoppm.exe'
$pdfinfo = Join-Path $Poppler 'pdfinfo.exe'
if ($To -le 0) {
  $pagesLine = & $pdfinfo $Pdf | Where-Object { $_ -match '^Pages:\s+(\d+)' } | Select-Object -First 1
  $To = [int]($pagesLine -replace '^Pages:\s+', '')
}
New-Item -ItemType Directory -Force $Out | Out-Null
$work = Join-Path ([IO.Path]::GetTempPath()) ('ocr-windows-' + [Guid]::NewGuid())
New-Item -ItemType Directory -Force $work | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false
$turnedList = Join-Path $Out 'turned.txt'

$read = 0; $turned = 0; $nearEmpty = 0
try {
  for ($page = $From; $page -le $To; $page++) {
    $name = 'page-{0:D3}' -f $page
    $target = Join-Path $Out "$name.txt"
    if ((Test-Path $target) -and (Get-Item $target).Length -gt 0) { continue }

    $picture = Join-Path $work "$name.png"
    & $pdftoppm -f $page -l $page -r $Dpi -png -singlefile $Pdf (Join-Path $work $name)
    $lines = Read-Picture $picture
    if ((Measure-Words $lines) -lt $TurnBelow) {
      $turnedPicture = Join-Path $work "$name-turned.png"
      Save-Turned $picture $turnedPicture
      $turnedLines = Read-Picture $turnedPicture
      if ((Measure-Words $turnedLines) -gt (Measure-Words $lines)) {
        $lines = $turnedLines
        $listed = (Test-Path $turnedList) -and ((Get-Content $turnedList) -contains "$page")
        if (-not $listed) { [IO.File]::AppendAllText($turnedList, "$page`n", $utf8) }
        $turned++
      }
      Remove-Item $turnedPicture
    }
    if ((Measure-Words $lines) -lt 10) { $nearEmpty++ }
    [IO.File]::WriteAllText($target, (($lines -join "`n") + "`n"), $utf8)
    Remove-Item $picture
    $read++
  }
} finally {
  Remove-Item -Recurse -Force $work
}
Write-Output "pages: $read, turned: $turned, near-empty: $nearEmpty"
