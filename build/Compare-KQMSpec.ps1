<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Compare-KQMSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2025-11-01
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Compares the local KQM OpenAPI spec with the online version

.DESCRIPTION
    The Compare-KQMSpec.ps1 script compares the local OpenAPI json file in the docs folder
    (such as docs\KQM-v1.json) with the latest online version of the Kaseya Quote Manager spec

    The files are first compared by a hash that ignores line endings. When they differ the
    script lists every added, removed, & changed value (paths, parameters, & schemas)
    so that it is clear what changed in the API

    When the specs differ run Get-KQMSpec.ps1 to download the new version & then
    New-PublicFunctions.ps1 to regenerate the module functions.

    The script works on Windows PowerShell 5.1, PowerShell 7+, Linux, & macOS

.PARAMETER Product
    The product name used as the first part of the file name

    Default value: KQM

.PARAMETER ApiVersion
    The API version used to find the local file & to build the default online uri

    Default value: v1

.PARAMETER LocalPath
    Path to the local OpenAPI json file

    Default value: docs\{Product}-{ApiVersion}.json

.PARAMETER SpecUri
    The uri of the online OpenAPI json file

    Default value: https://api.kaseyaquotemanager.com/docs/{ApiVersion}/swagger.json

.PARAMETER FailOnDifference
    Exit with code 1 when the specs differ, used by GitHub Actions

.EXAMPLE
    .\Compare-KQMSpec.ps1

    Compares docs\KQM-v1.json with the online spec & lists the differences

.EXAMPLE
    .\Compare-KQMSpec.ps1 -FailOnDifference

    Exits with code 1 when the local spec is out of date

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://api.kaseyaquotemanager.com/docs/index.html

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1

#Region     [ Parameters ]

[CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Product = 'KQM',

        [Parameter(Mandatory = $false)]
        [ValidatePattern('^[A-Za-z0-9._-]+$')]
        [string]$ApiVersion = 'v1',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$LocalPath,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$SpecUri = "https://api.kaseyaquotemanager.com/docs/$ApiVersion/swagger.json",

        [Parameter(Mandatory = $false)]
        [switch]$FailOnDifference
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Helper Functions ]

function Get-NormalizedText {
    # Line endings are ignored because git can convert them
    param ([byte[]]$Bytes)

    return ([System.Text.Encoding]::UTF8.GetString($Bytes).TrimStart([char]0xFEFF) -replace "`r`n", "`n").Trim()
}

function Get-TextHash {
    param ([string]$Text)

    $Sha256 = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($Sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text))) -replace '-', '') }
    finally { $Sha256.Dispose() }
}

function ConvertTo-FlatTable {
    # Flattens a json document into a path = value table, such as paths./v1/customer.get.summary
    param (
        $Node,
        [string]$Prefix,
        [hashtable]$Table
    )

    if ($null -eq $Node -or $Node -is [string] -or $Node -is [ValueType]) {
        $Table[$Prefix] = if ($null -eq $Node) { '' } else { ([string]$Node -replace "`r`n", "`n") }
        return
    }

    if ($Node -is [System.Collections.IEnumerable]) {
        $Index = 0
        foreach ($Item in $Node) { ConvertTo-FlatTable -Node $Item -Prefix "$Prefix[$Index]" -Table $Table; $Index++ }
        if ($Index -eq 0) { $Table[$Prefix] = '[]' }
        return
    }

    $Properties = @($Node.PSObject.Properties)
    if ($Properties.Count -eq 0) { $Table[$Prefix] = '{}'; return }

    foreach ($Property in $Properties) {
        $Name = if ($Prefix) { "$Prefix.$($Property.Name)" } else { $Property.Name }
        ConvertTo-FlatTable -Node $Property.Value -Prefix $Name -Table $Table
    }
}

#EndRegion  [ Helper Functions ]

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent
if (-not $LocalPath) { $LocalPath = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath "$Product-$ApiVersion.json" }

# Windows PowerShell does not always negotiate TLS 1.2 by default
if ($PSEdition -eq 'Desktop') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

#EndRegion  [ Prerequisites ]

#Region     [ Compare Spec ]

try {

    if (-not (Test-Path -Path $LocalPath -PathType Leaf)) {
        throw "The local spec [ $LocalPath ] was not found. Run Get-KQMSpec.ps1 to download it"
    }

    Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Downloading [ $SpecUri ]"
    $Response   = Invoke-WebRequest -Uri $SpecUri -UseBasicParsing -ErrorAction Stop -Headers @{ Accept = 'application/json' }
    $OnlineText = Get-NormalizedText -Bytes $Response.RawContentStream.ToArray()
    $LocalText  = Get-NormalizedText -Bytes ([System.IO.File]::ReadAllBytes($LocalPath))

    $OnlineHash = Get-TextHash -Text $OnlineText
    $LocalHash  = Get-TextHash -Text $LocalText

    Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Comparing the specs"

    $Added      = [System.Collections.Generic.List[string]]::new()
    $Removed    = [System.Collections.Generic.List[string]]::new()
    $Changed    = [System.Collections.Generic.List[string]]::new()
    $LocalVersion   = $null
    $OnlineVersion  = $null

    $LocalSpec  = $LocalText | ConvertFrom-Json
    $OnlineSpec = $OnlineText | ConvertFrom-Json
    $LocalVersion   = $LocalSpec.info.version
    $OnlineVersion  = $OnlineSpec.info.version

    if ($LocalHash -ne $OnlineHash) {

        $LocalTable     = @{}
        $OnlineTable    = @{}
        ConvertTo-FlatTable -Node $LocalSpec  -Prefix '' -Table $LocalTable
        ConvertTo-FlatTable -Node $OnlineSpec -Prefix '' -Table $OnlineTable

        foreach ($Key in $OnlineTable.Keys) {
            if (-not $LocalTable.ContainsKey($Key)) { $Added.Add($Key) }
            elseif ($LocalTable[$Key] -cne $OnlineTable[$Key]) { $Changed.Add($Key) }
        }
        foreach ($Key in $LocalTable.Keys) {
            if (-not $OnlineTable.ContainsKey($Key)) { $Removed.Add($Key) }
        }

    }

    # Only formatting (whitespace, key order) changed when the hashes differ but no value changed
    $IsDifferent = ($LocalHash -ne $OnlineHash) -and (($Added.Count + $Removed.Count + $Changed.Count) -gt 0)

    Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Reporting"

    $Result = [PSCustomObject]@{
        IsDifferent     = $IsDifferent
        LocalPath       = $LocalPath
        SpecUri         = $SpecUri
        LocalVersion    = $LocalVersion
        OnlineVersion   = $OnlineVersion
        LocalHash       = $LocalHash
        OnlineHash      = $OnlineHash
        Added           = @($Added | Sort-Object)
        Removed         = @($Removed | Sort-Object)
        Changed         = @($Changed | Sort-Object)
    }

    if ($IsDifferent) {

        Write-Warning "The local spec [ $LocalPath ] is out of date, [ $($Added.Count) ] added, [ $($Removed.Count) ] removed, & [ $($Changed.Count) ] changed values. Run Get-KQMSpec.ps1 & New-PublicFunctions.ps1"

        $Summary = [System.Collections.Generic.List[string]]::new()
        $Summary.Add("### The local $Product spec is out of date")
        $Summary.Add('')
        $Summary.Add("- Local version: $LocalVersion")
        $Summary.Add("- Online version: $OnlineVersion")
        $Summary.Add("- Added: $($Added.Count), Removed: $($Removed.Count), Changed: $($Changed.Count)")
        $Summary.Add('')
        foreach ($Entry in @(@('Added', $Result.Added), @('Removed', $Result.Removed), @('Changed', $Result.Changed))) {
            if ($Entry[1].Count -gt 0) {
                $Summary.Add("**$($Entry[0])**")
                $Summary.Add('')
                foreach ($Key in ($Entry[1] | Select-Object -First 50)) { $Summary.Add("- ``$Key``") }
                if ($Entry[1].Count -gt 50) { $Summary.Add("- ... and $($Entry[1].Count - 50) more") }
                $Summary.Add('')
            }
        }

        $Summary | ForEach-Object { Write-Verbose $_ }
        if ($env:GITHUB_STEP_SUMMARY) { Add-Content -Path $env:GITHUB_STEP_SUMMARY -Value ($Summary -join "`n") }

    }
    else {
        Write-Information "The local spec [ $LocalPath ] matches the online spec (version $OnlineVersion)" -InformationAction Continue
    }

    $Result

}
catch {
    Write-Error $_
    exit 1
}

#EndRegion  [ Compare Spec ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

if ($FailOnDifference -and $Result.IsDifferent) { exit 1 }
