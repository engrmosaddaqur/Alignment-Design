<#
.SYNOPSIS
  Registers C:\CAD Tools\Alignment Design in AutoCAD Support File Search Path
  and Trusted Locations for the current Windows user.
.DESCRIPTION
  Safely appends the install directory to ACAD and TRUSTEDPATHS across all
  detected AutoCAD user profiles without overwriting existing entries.
#>
param(
  [string]$InstallDir = "C:\CAD Tools\Alignment Design"
)

$ErrorActionPreference = "SilentlyContinue"
$CleanDir = $InstallDir.TrimEnd('\', '/')
$TrustedEntry = "$CleanDir\..."

if (-not (Test-Path -LiteralPath $CleanDir)) {
  Write-Host "[RAM] Directory not found: $CleanDir" -ForegroundColor Red
  exit 1
}

$AutoCadRoot = "HKCU:\Software\Autodesk\AutoCAD"
if (-not (Test-Path -LiteralPath $AutoCadRoot)) {
  Write-Host "[RAM] No AutoCAD registry entries found for current user."
  Write-Host "[RAM] Add these manually in AutoCAD OPTIONS -> Files:"
  Write-Host "      Support File Search Path : $CleanDir"
  Write-Host "      Trusted Locations        : $TrustedEntry"
  exit 0
}

$UpdatedProfiles = 0
$GeneralKeys = Get-ChildItem -Path $AutoCadRoot -Recurse -ErrorAction SilentlyContinue |
  Where-Object { $_.PSChildName -eq "General" -and $_.PSPath -like "*\Profiles\*\General" }

foreach ($Key in $GeneralKeys) {
  $Path = $Key.PSPath
  $Props = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
  if (-not $Props) { continue }

  $AcadVal = [string]$Props.ACAD
  if ($AcadVal -and ($AcadVal -split ';' | ForEach-Object { $_.Trim().TrimEnd('\') }) -notcontains $CleanDir) {
    Set-ItemProperty -Path $Path -Name "ACAD" -Value "$AcadVal;$CleanDir"
  }

  $TrustedVal = [string]$Props.TRUSTEDPATHS
  $TrustedList = @()
  if ($TrustedVal) {
    $TrustedList = $TrustedVal -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
  }
  if ($TrustedList -notcontains $TrustedEntry) {
    $NewTrusted = if ($TrustedVal) { "$TrustedVal;$TrustedEntry" } else { $TrustedEntry }
    Set-ItemProperty -Path $Path -Name "TRUSTEDPATHS" -Value $NewTrusted
  }

  $UpdatedProfiles++
}

Write-Host "[RAM] Registered '$CleanDir' in $UpdatedProfiles AutoCAD profile(s)." -ForegroundColor Green
Write-Host "[RAM] Next step: Open AutoCAD, run APPLOAD, and load '$CleanDir\RAM_Loader.lsp'."
