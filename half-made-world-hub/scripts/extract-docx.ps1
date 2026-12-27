param(
  [Parameter(Mandatory=$true)]
  [string]$DocxPath,
  [string]$OutPath = ""
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $DocxPath)) {
  throw "File not found: $DocxPath"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($DocxPath)
try {
  $entry = $zip.Entries | Where-Object { $_.FullName -eq "word/document.xml" } | Select-Object -First 1
  if (-not $entry) { throw "word/document.xml not found in docx" }
  $stream = $entry.Open()
  $reader = New-Object System.IO.StreamReader($stream)
  $xml = $reader.ReadToEnd()
  $reader.Close()
  $stream.Close()
} finally {
  $zip.Dispose()
}

# Turn paragraph boundaries into newlines, then strip tags.
$text = $xml -replace "</w:p>", "`n"
$text = $text -replace "<[^>]+>", ""
# Decode common XML entities.
$text = $text.Replace("&amp;", "&").Replace("&lt;", "<").Replace("&gt;", ">").Replace("&quot;", '"').Replace("&apos;", "'")
# Collapse excessive blank lines.
$text = ($text -split "`n" | ForEach-Object { $_.Trim() }) -join "`n"
$text = $text -replace "(\r?\n){3,}", "`n`n"

if ($OutPath -eq "") {
  $OutPath = [System.IO.Path]::ChangeExtension($DocxPath, ".txt")
}
[System.IO.File]::WriteAllText($OutPath, $text, [System.Text.Encoding]::UTF8)
Write-Output "Wrote: $OutPath"
Write-Output "----- BEGIN TEXT -----"
Write-Output $text
Write-Output "----- END TEXT -----"