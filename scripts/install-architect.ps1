<#
.SYNOPSIS
Installs an Architect Protocol template into a target repository as architect/.

.DESCRIPTION
This installer copies a versioned Architect Protocol template source into a target
repository using the normalized installed path `architect/`.

It supports the registry-based template layout:
  templates/templates.registry.json
  templates/core/architect-v1.0/files/architect/

It also supports transitional layouts while the repository is being reorganized:
  templates/architect/
  templates/architect-v1.0/

Default behavior is a safe merge: create missing files and folders, preserve
existing project state, and record installation provenance.
#>

[CmdletBinding()]
param(
    [string]$Destination,
    [string]$ProtocolRoot,
    [string]$Template = "architect-core",
    [string]$Version = "latest",
    [ValidateSet("new", "merge", "overwrite", "upgrade")]
    [string]$Mode = "merge",
    [string[]]$Overlay = @(),
    [switch]$DryRun,
    [switch]$ListTemplates,
    [switch]$NoGitRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$InstallerName = "install-architect"
$InstallerVersion = "1.0.0"

function Write-Section([string]$Text) {
    Write-Host ""
    Write-Host $Text
}

function Test-Command([string]$Name) {
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Resolve-FullPath([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $null
    }
    $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
}

function Get-RelativePathCompat([string]$BasePath, [string]$ChildPath) {
    $baseFull = Resolve-FullPath $BasePath
    $childFull = Resolve-FullPath $ChildPath

    if (-not $baseFull.EndsWith([System.IO.Path]::DirectorySeparatorChar.ToString())) {
        $baseFull = $baseFull + [System.IO.Path]::DirectorySeparatorChar
    }

    $baseUri = New-Object System.Uri($baseFull)
    $childUri = New-Object System.Uri($childFull)
    $relative = $baseUri.MakeRelativeUri($childUri).ToString()
    $relative = [System.Uri]::UnescapeDataString($relative)
    return $relative.Replace('/', [System.IO.Path]::DirectorySeparatorChar)
}

function Get-JsonValue([object]$Object, [string]$Name, [object]$Fallback) {
    if ($null -eq $Object) { return $Fallback }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) { return $Fallback }
    if ($null -eq $property.Value) { return $Fallback }
    if ($property.Value -is [string] -and [string]::IsNullOrWhiteSpace($property.Value)) { return $Fallback }
    return $property.Value
}

function Find-RepoRoot([string]$StartPath) {
    if ($NoGitRoot -or -not (Test-Command "git")) {
        return (Resolve-FullPath $StartPath)
    }

    try {
        $previous = Get-Location
        Set-Location $StartPath
        $root = (& git rev-parse --show-toplevel 2>$null)
        Set-Location $previous
        if (-not [string]::IsNullOrWhiteSpace($root)) {
            return (Resolve-FullPath $root.Trim())
        }
    }
    catch {
        try { Set-Location $previous } catch {}
    }

    return (Resolve-FullPath $StartPath)
}

function Find-ProtocolRoot([string]$ExplicitRoot) {
    if (-not [string]::IsNullOrWhiteSpace($ExplicitRoot)) {
        $resolved = Resolve-FullPath $ExplicitRoot
        if (-not (Test-Path (Join-Path $resolved "templates"))) {
            throw "ProtocolRoot does not contain a templates/ directory: $resolved"
        }
        return $resolved
    }

    $candidates = @()
    if ($PSScriptRoot) {
        $candidates += (Resolve-FullPath (Join-Path $PSScriptRoot ".."))
        $candidates += (Resolve-FullPath $PSScriptRoot)
    }
    $candidates += (Resolve-FullPath (Get-Location))

    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if ($candidate -and (Test-Path (Join-Path $candidate "templates"))) {
            return $candidate
        }
    }

    throw "Could not locate the Architect Protocol repository root. Run this script from the protocol repo, or pass -ProtocolRoot <path>."
}

function ConvertTo-SemVer([string]$Value) {
    if ([string]::IsNullOrWhiteSpace($Value)) { return [version]"0.0.0" }
    $clean = $Value.Trim()
    if ($clean -match '^v(.+)$') { $clean = $Matches[1] }
    $parts = $clean.Split('.')
    while ($parts.Count -lt 3) { $parts += "0" }
    try { return [version]($parts[0..2] -join '.') } catch { return [version]"0.0.0" }
}

function New-TemplateObject(
    [string]$Id,
    [string]$TemplateVersion,
    [string]$Path,
    [string]$Kind,
    [string]$Category,
    [string]$Status,
    [bool]$Default,
    [string]$InstallsAs
) {
    [pscustomobject]@{
        id = $Id
        version = $TemplateVersion
        path = $Path
        kind = $Kind
        category = $Category
        status = $Status
        default = $Default
        installsAs = $InstallsAs
    }
}

function Get-Templates([string]$Root) {
    $templatesDir = Join-Path $Root "templates"
    $registryPath = Join-Path $templatesDir "templates.registry.json"
    $templates = @()

    if (Test-Path $registryPath) {
        $registry = Get-Content $registryPath -Raw | ConvertFrom-Json
        $registryTemplates = @(Get-JsonValue $registry "templates" @())
        foreach ($item in $registryTemplates) {
            $templates += $item
        }
    }

    # Transitional discovery: templates/**/architect.template.json
    if (Test-Path $templatesDir) {
        Get-ChildItem $templatesDir -Recurse -Filter "architect.template.json" -File -ErrorAction SilentlyContinue | ForEach-Object {
            $manifestPath = $_.FullName
            $templateRoot = Split-Path $manifestPath -Parent
            $manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
            $relativePath = (Get-RelativePathCompat $Root $templateRoot).Replace('\\', '/')
            $manifestId = Get-JsonValue $manifest "id" "architect-core"
            $manifestVersion = Get-JsonValue $manifest "version" "0.0.0"
            $existing = $templates | Where-Object { (Get-JsonValue $_ "path" "") -eq $relativePath -or ((Get-JsonValue $_ "id" "") -eq $manifestId -and (Get-JsonValue $_ "version" "") -eq $manifestVersion) }
            if (-not $existing) {
                $templates += New-TemplateObject `
                    -Id (Get-JsonValue $manifest "id" "architect-core") `
                    -TemplateVersion (Get-JsonValue $manifest "version" "0.0.0") `
                    -Path $relativePath `
                    -Kind (Get-JsonValue $manifest "kind" "complete-template") `
                    -Category (Get-JsonValue $manifest "category" "custom") `
                    -Status (Get-JsonValue $manifest "status" "discovered") `
                    -Default $false `
                    -InstallsAs (Get-JsonValue $manifest "installsAs" "architect")
            }
        }
    }

    # Legacy fallback: templates/architect
    $legacyArchitect = Join-Path $templatesDir "architect"
    if (Test-Path $legacyArchitect) {
        $existing = $templates | Where-Object { (Get-JsonValue $_ "path" "") -eq "templates/architect" }
        if (-not $existing) {
            $templates += New-TemplateObject -Id "architect-core" -TemplateVersion "legacy" -Path "templates/architect" -Kind "complete-template" -Category "core" -Status "legacy" -Default ($templates.Count -eq 0) -InstallsAs "architect"
        }
    }

    # Transitional fallback: templates/architect-vX.Y
    Get-ChildItem $templatesDir -Directory -Filter "architect-v*" -ErrorAction SilentlyContinue | ForEach-Object {
        $versionText = $_.Name -replace '^architect-v', ''
        $versionText = if ($versionText.Split('.').Count -eq 2) { "$versionText.0" } else { $versionText }
        $relativePath = (Get-RelativePathCompat $Root $_.FullName).Replace('\\', '/')
        $existing = $templates | Where-Object { (Get-JsonValue $_ "path" "") -eq $relativePath }
        if (-not $existing) {
            $templates += New-TemplateObject -Id "architect-core" -TemplateVersion $versionText -Path $relativePath -Kind "complete-template" -Category "core" -Status "transitional" -Default ($templates.Count -eq 0) -InstallsAs "architect"
        }
    }

    return @($templates)
}

function Select-Template([object[]]$Templates, [string]$TemplateId, [string]$TemplateVersion) {
    $matches = @($Templates | Where-Object { (Get-JsonValue $_ "id" "") -eq $TemplateId })
    if ($matches.Count -eq 0) {
        throw "Template not found: $TemplateId"
    }

    if ($TemplateVersion -eq "latest") {
        $stable = @($matches | Where-Object { (Get-JsonValue $_ "status" "") -eq "stable" -or (Get-JsonValue $_ "default" $false) -eq $true })
        if ($stable.Count -eq 0) { $stable = $matches }
        return @($stable | Sort-Object @{ Expression = { ConvertTo-SemVer (Get-JsonValue $_ "version" "0.0.0") }; Descending = $true })[0]
    }

    $selected = @($matches | Where-Object { (Get-JsonValue $_ "version" "") -eq $TemplateVersion -or (Get-JsonValue $_ "version" "") -eq (($TemplateVersion -replace '^v','')) })
    if ($selected.Count -eq 0) {
        throw "Template version not found: $TemplateId@$TemplateVersion"
    }

    return $selected[0]
}

function Get-TemplateSource([string]$Root, [object]$TemplateItem) {
    $templateRoot = Join-Path $Root (Get-JsonValue $TemplateItem "path" "")
    if (-not (Test-Path $templateRoot)) {
        throw "Template path does not exist: $templateRoot"
    }

    $manifestPath = Join-Path $templateRoot "architect.template.json"
    $manifest = $null
    if (Test-Path $manifestPath) {
        $manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
    }

    $sourceRoot = $null
    $manifestSourceRoot = Get-JsonValue $manifest "sourceRoot" $null
    if ($manifestSourceRoot) {
        $sourceRoot = Join-Path $templateRoot $manifestSourceRoot
    }
    elseif (Test-Path (Join-Path $templateRoot "files/architect")) {
        $sourceRoot = Join-Path $templateRoot "files/architect"
    }
    elseif (Test-Path (Join-Path $templateRoot "architect")) {
        $sourceRoot = Join-Path $templateRoot "architect"
    }
    else {
        $sourceRoot = $templateRoot
    }

    if (-not (Test-Path $sourceRoot)) {
        throw "Template sourceRoot does not exist: $sourceRoot"
    }

    [pscustomobject]@{
        item = $TemplateItem
        root = $templateRoot
        sourceRoot = (Resolve-FullPath $sourceRoot)
        manifest = $manifest
    }
}

function Test-ProtectedRelativePath([string]$Rel) {
    $normalized = $Rel.Replace('\\', '/')

    if ($normalized -eq "reports/SKILL.md") { return $false }
    if ($normalized -eq "README.md") { return $false }
    if ($normalized -eq ".architect-template.json") { return $false }

    if ($normalized -in @("PROJECT.md", "ASSIGNMENT.md", "HANDOFF.md", "reports/reports.registry.json")) { return $true }
    if ($normalized -match '^(pending|active|resolved|discontinued|archived)/') { return $true }
    if ($normalized -match '^reports/\.cache/') { return $true }
    if ($normalized -match '^reports/.+\.md$') { return $true }

    return $false
}

function New-ReportsRegistryFile([string]$Path) {
    $content = @{
        schemaVersion = 1
        updatedAt = $null
        reports = @()
    } | ConvertTo-Json -Depth 10
    Set-Content -Path $Path -Value ($content + [Environment]::NewLine) -Encoding UTF8
}

function Validate-ReportsRegistry([string]$Path) {
    if (Test-Path $Path) {
        try { $null = Get-Content $Path -Raw | ConvertFrom-Json }
        catch { throw "Invalid JSON in reports registry: $Path" }
    }
}

function Copy-TemplateSource([object]$TemplateSource, [string]$TargetArchitectPath, [string]$Mode, [bool]$DryRunFlag, [string]$BackupRoot) {
    $created = New-Object System.Collections.Generic.List[string]
    $updated = New-Object System.Collections.Generic.List[string]
    $preserved = New-Object System.Collections.Generic.List[string]
    $backedUp = New-Object System.Collections.Generic.List[string]

    if ($Mode -eq "new" -and (Test-Path $TargetArchitectPath)) {
        throw "Install path already exists and mode is 'new': $TargetArchitectPath"
    }

    if (-not (Test-Path $TargetArchitectPath) -and -not $DryRunFlag) {
        New-Item -ItemType Directory -Path $TargetArchitectPath -Force | Out-Null
    }

    Get-ChildItem $TemplateSource.sourceRoot -Recurse -Directory -Force | ForEach-Object {
        $rel = Get-RelativePathCompat $TemplateSource.sourceRoot $_.FullName
        if ($rel -eq ".") { return }
        $destDir = Join-Path $TargetArchitectPath $rel
        if (-not (Test-Path $destDir)) {
            $created.Add(("architect/" + $rel.Replace('\\', '/')))
            if (-not $DryRunFlag) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
        }
    }

    Get-ChildItem $TemplateSource.sourceRoot -Recurse -File -Force | ForEach-Object {
        $sourceFile = $_.FullName
        $rel = Get-RelativePathCompat $TemplateSource.sourceRoot $sourceFile
        $relNorm = $rel.Replace('\\', '/')
        $destFile = Join-Path $TargetArchitectPath $rel
        $destDir = Split-Path $destFile -Parent

        if (-not (Test-Path $destFile)) {
            $created.Add("architect/$relNorm")
            if (-not $DryRunFlag) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
                Copy-Item -Path $sourceFile -Destination $destFile -Force
            }
            return
        }

        if ($Mode -eq "merge") {
            $preserved.Add("architect/$relNorm")
            return
        }

        if ((Test-ProtectedRelativePath $relNorm) -and ($Mode -in @("overwrite", "upgrade"))) {
            $preserved.Add("architect/$relNorm")
            return
        }

        if ($Mode -in @("overwrite", "upgrade")) {
            $updated.Add("architect/$relNorm")
            if (-not $DryRunFlag) {
                $backupFile = Join-Path $BackupRoot $rel
                New-Item -ItemType Directory -Path (Split-Path $backupFile -Parent) -Force | Out-Null
                Copy-Item -Path $destFile -Destination $backupFile -Force
                $backedUp.Add("architect/.install-backups/$(Split-Path $BackupRoot -Leaf)/$relNorm")
                Copy-Item -Path $sourceFile -Destination $destFile -Force
            }
            return
        }
    }

    [pscustomobject]@{
        created = @($created)
        updated = @($updated)
        preserved = @($preserved)
        backedUp = @($backedUp)
    }
}

function Merge-Lists([object[]]$PlanParts) {
    [pscustomobject]@{
        created = @($PlanParts | ForEach-Object { $_.created } | Where-Object { $_ } | Select-Object -Unique)
        updated = @($PlanParts | ForEach-Object { $_.updated } | Where-Object { $_ } | Select-Object -Unique)
        preserved = @($PlanParts | ForEach-Object { $_.preserved } | Where-Object { $_ } | Select-Object -Unique)
        backedUp = @($PlanParts | ForEach-Object { $_.backedUp } | Where-Object { $_ } | Select-Object -Unique)
    }
}

function Write-Provenance([string]$TargetArchitectPath, [object]$BaseTemplate, [object[]]$OverlayTemplates, [string]$ProtocolRoot, [bool]$DryRunFlag) {
    $now = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
    $overlayData = @()
    foreach ($overlayTemplate in $OverlayTemplates) {
        $overlayData += [pscustomobject]@{
            templateId = (Get-JsonValue $overlayTemplate.item "id" "")
            templateVersion = (Get-JsonValue $overlayTemplate.item "version" "")
            sourcePath = (Get-JsonValue $overlayTemplate.item "path" "")
        }
    }

    $data = [pscustomobject]@{
        schemaVersion = 1
        installedAs = "architect"
        installedAt = $now
        installedFrom = [pscustomobject]@{
            templateId = (Get-JsonValue $BaseTemplate.item "id" "")
            templateVersion = (Get-JsonValue $BaseTemplate.item "version" "")
            sourcePath = (Get-JsonValue $BaseTemplate.item "path" "")
        }
        overlays = $overlayData
        installer = [pscustomobject]@{
            name = $InstallerName
            version = $InstallerVersion
        }
    }

    $path = Join-Path $TargetArchitectPath ".architect-template.json"
    if (-not $DryRunFlag) {
        $json = $data | ConvertTo-Json -Depth 20
        Set-Content -Path $path -Value ($json + [Environment]::NewLine) -Encoding UTF8
    }
    return "architect/.architect-template.json"
}

function Print-List([string]$Title, [object[]]$Items) {
    if (-not $Items -or $Items.Count -eq 0) { return }
    Write-Host ""
    Write-Host "${Title}:"
    foreach ($item in $Items) { Write-Host "- $item" }
}

$protocolRootResolved = Find-ProtocolRoot $ProtocolRoot
$templates = Get-Templates $protocolRootResolved

if ($ListTemplates) {
    if ($templates.Count -eq 0) {
        Write-Host "No Architect templates found under: $protocolRootResolved/templates"
        exit 1
    }

    Write-Host "Architect templates found:"
    foreach ($t in $templates) {
        $defaultText = if ((Get-JsonValue $t "default" $false) -eq $true) { " default" } else { "" }
        $templateIdText = Get-JsonValue $t "id" ""
        $templateVersionText = Get-JsonValue $t "version" ""
        $templateKindText = Get-JsonValue $t "kind" ""
        $templatePathText = Get-JsonValue $t "path" ""
        Write-Host "- ${templateIdText}@${templateVersionText} [${templateKindText}] ${templatePathText}${defaultText}"
    }
    exit 0
}

if ($templates.Count -eq 0) {
    throw "No templates found under: $protocolRootResolved/templates"
}

$destinationStart = if ([string]::IsNullOrWhiteSpace($Destination)) { (Get-Location).Path } else { $Destination }
$destinationRoot = Find-RepoRoot $destinationStart
$targetArchitect = Join-Path $destinationRoot "architect"
$backupStamp = (Get-Date).ToString("yyyy-MM-dd-HHmmss")
$backupRoot = Join-Path $targetArchitect ".install-backups/$backupStamp"

$baseItem = Select-Template $templates $Template $Version
$baseSource = Get-TemplateSource $protocolRootResolved $baseItem

$overlaySources = @()
foreach ($overlayId in $Overlay) {
    $overlayItem = Select-Template $templates $overlayId "latest"
    $overlaySources += Get-TemplateSource $protocolRootResolved $overlayItem
}

$plans = @()
$plans += Copy-TemplateSource $baseSource $targetArchitect $Mode $DryRun.IsPresent $backupRoot
foreach ($overlaySource in $overlaySources) {
    $plans += Copy-TemplateSource $overlaySource $targetArchitect $Mode $DryRun.IsPresent $backupRoot
}
$plan = Merge-Lists $plans

$reportsDir = Join-Path $targetArchitect "reports"
$reportsRegistry = Join-Path $reportsDir "reports.registry.json"

if (-not $DryRun) {
    New-Item -ItemType Directory -Path $reportsDir -Force | Out-Null
    if (-not (Test-Path $reportsRegistry)) {
        New-ReportsRegistryFile $reportsRegistry
        if ($plan.created -notcontains "architect/reports/reports.registry.json") {
            $plan.created += "architect/reports/reports.registry.json"
        }
    }
    Validate-ReportsRegistry $reportsRegistry
}
else {
    if (-not (Test-Path $reportsRegistry)) {
        $plan.created += "architect/reports/reports.registry.json"
    }
}

$provenancePath = Write-Provenance $targetArchitect $baseSource $overlaySources $protocolRootResolved $DryRun.IsPresent
if ($plan.updated -notcontains $provenancePath -and $plan.created -notcontains $provenancePath) {
    if (Test-Path (Join-Path $targetArchitect ".architect-template.json")) { $plan.updated += $provenancePath } else { $plan.created += $provenancePath }
}

Write-Host ""
if ($DryRun) {
    Write-Host "Architect Protocol dry run."
    Write-Host "No files were written."
}
else {
    Write-Host "Architect Protocol install complete."
}

Write-Host ""
Write-Host "Destination: $destinationRoot"
Write-Host "Installed path: $targetArchitect"
$baseTemplateIdText = Get-JsonValue $baseItem "id" ""
$baseTemplateVersionText = Get-JsonValue $baseItem "version" ""
Write-Host "Template: ${baseTemplateIdText}@${baseTemplateVersionText}"
Write-Host "Mode: $Mode"
if ($overlaySources.Count -gt 0) {
    $overlayLabels = @($overlaySources | ForEach-Object {
        $overlayIdText = Get-JsonValue $_.item "id" ""
        $overlayVersionText = Get-JsonValue $_.item "version" ""
        "${overlayIdText}@${overlayVersionText}"
    })
    Write-Host "Overlays: $($overlayLabels -join ', ')"
}

Print-List "Created" $plan.created
Print-List "Updated" $plan.updated
Print-List "Preserved" $plan.preserved
Print-List "Backed up" $plan.backedUp

Write-Host ""
Write-Host "Provenance: architect/.architect-template.json"
