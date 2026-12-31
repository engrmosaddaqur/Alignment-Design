<#
.SYNOPSIS
  Registers or unregisters C:\CAD Tools\Alignment Design in AutoCAD Support File
  Search Path, Trusted Locations, and HKCU Applications demand-load auto-load key.
#>
param(
  [string]$InstallDir = "C:\CAD Tools\Alignment Design",
  [switch]$Unregister
)

$ErrorActionPreference = "SilentlyContinue"
$CleanDir = $InstallDir.TrimEnd('\', '/')
$TrustedEntry = "$CleanDir\..."
$LoaderPath = "$CleanDir\RAM_Loader.lsp"
$AppKeyName = "RailwayAlignmentMaster"

$AutoCadRoot = "HKCU:\Software\Autodesk\AutoCAD"
if (-not (Test-Path -LiteralPath $AutoCadRoot)) {
  if (-not $Unregister) {
    Write-Host "[RAM] No AutoCAD registry entries found for current user."
    Write-Host "[RAM] Add these manually in AutoCAD OPTIONS -> Files:"
    Write-Host "      Support File Search Path : $CleanDir"
    Write-Host "      Trusted Locations        : $TrustedEntry"
  }
  exit 0
}

$UpdatedProfiles = 0
$GeneralKeys = Get-ChildItem -Path $AutoCadRoot -Recurse -ErrorAction SilentlyContinue |
  Where-Object { $_.PSChildName -eq "General" -and $_.PSPath -like "*\Profiles\*\General" }

foreach ($Key in $GeneralKeys) {
  $Path = $Key.PSPath
  $Props = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
  if (-not $Props) { continue }

  $AcadList = @()
  if ($Props.ACAD) {
    $AcadList = ([string]$Props.ACAD) -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
  }
  $TrustedList = @()
  if ($Props.TRUSTEDPATHS) {
    $TrustedList = ([string]$Props.TRUSTEDPATHS) -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
  }

  if ($Unregister) {
    $NewAcad = ($AcadList | Where-Object { $_.TrimEnd('\') -ne $CleanDir }) -join ';'
    $NewTrusted = ($TrustedList | Where-Object { $_ -ne $TrustedEntry }) -join ';'
    Set-ItemProperty -Path $Path -Name "ACAD" -Value $NewAcad
    Set-ItemProperty -Path $Path -Name "TRUSTEDPATHS" -Value $NewTrusted
  } else {
    if (($AcadList | ForEach-Object { $_.TrimEnd('\') }) -notcontains $CleanDir) {
      $AcadList += $CleanDir
      Set-ItemProperty -Path $Path -Name "ACAD" -Value ($AcadList -join ';')
    }
    if ($TrustedList -notcontains $TrustedEntry) {
      $TrustedList += $TrustedEntry
      Set-ItemProperty -Path $Path -Name "TRUSTEDPATHS" -Value ($TrustedList -join ';')
    }
  }
  $UpdatedProfiles++
}

# Register / Remove HKCU AutoCAD Applications demand-load auto-load entry
$AppParentKeys = Get-ChildItem -Path $AutoCadRoot -Recurse -ErrorAction SilentlyContinue |
  Where-Object { $_.PSChildName -eq "Applications" -and $_.PSPath -match "ACAD-\d+:\d+\\Applications$" }

foreach ($AppsKey in $AppParentKeys) {
  $Target = Join-Path $AppsKey.PSPath $AppKeyName
  if ($Unregister) {
    if (Test-Path -LiteralPath $Target) {
      Remove-Item -LiteralPath $Target -Recurse -Force
    }
  } elseif (Test-Path -LiteralPath $LoaderPath) {
    if (-not (Test-Path -LiteralPath $Target)) {
      New-Item -Path $Target -Force | Out-Null
    }
    Set-ItemProperty -Path $Target -Name "DESCRIPTION" -Value "Railway Alignment Master v1.0"
    Set-ItemProperty -Path $Target -Name "LOADCTRLS" -Value 2 -Type DWord
    Set-ItemProperty -Path $Target -Name "LOADER" -Value $LoaderPath
    Set-ItemProperty -Path $Target -Name "MANAGED" -Value 0 -Type DWord
  }
}

if ($Unregister) {
  # Remove compiled menu cache artifacts created by AutoCAD when loading .mnu/.cuix
  $CacheTargets = @(
    (Join-Path $CleanDir "menu\CAD_Tools_RAM.mnr"),
    (Join-Path $CleanDir "menu\CAD_Tools_RAM_light.mnr"),
    (Join-Path $CleanDir "menu\RAM_Menu.mnr"),
    (Join-Path $CleanDir "menu\RAM_Menu_light.mnr"),
    (Join-Path $CleanDir "menu\RAM_Menu.cuix")
  )
  foreach ($cf in $CacheTargets) {
    if (Test-Path -LiteralPath $cf) {
      Remove-Item -LiteralPath $cf -Force -ErrorAction SilentlyContinue
    }
  }
  Write-Host "[RAM] Unregistered '$CleanDir' and cleaned menu cache across $UpdatedProfiles AutoCAD profile(s)."
} else {
  Write-Host "[RAM] Registered '$CleanDir' & auto-load key in $UpdatedProfiles AutoCAD profile(s)." -ForegroundColor Green
}
