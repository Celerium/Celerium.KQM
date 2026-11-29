<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-KQMSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2025-11-01
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Downloads the latest KQM OpenAPI spec to the docs folder

.DESCRIPTION
    The Get-KQMSpec.ps1 script downloads the latest online version of the Kaseya Quote Manager
    OpenAPI json file and saves it in the docs folder using the naming convention:

        {Product}-{Version}.json

    The product defaults to KQM & the version is read from info.version of the downloaded spec,
    such as docs\KQM-v1.json

    When the file already exists & the content changed, the old file is first copied to the archive
    folder (build\Archive\<date>\docs) so nothing is lost. An unchanged spec is not rewritten.

    The same spec is also published at https://api.dattocommerce.com/docs/v1/swagger.json

    After downloading a new spec run New-PublicFunctions.ps1 to regenerate the module functions.

    The script works on Windows PowerShell 5.1, PowerShell 7+, Linux, & macOS

.PARAMETER Product
    The product name used as the first part of the file name

    Default value: KQM

.PARAMETER ApiVersion
    The API version used to build the default download uri

    Default value: v1

.PARAMETER SpecUri
    The uri of the online OpenAPI json file

    Default value: https://api.kaseyaquotemanager.com/docs/{ApiVersion}/swagger.json

.PARAMETER OutputPath
    The folder to save the file in

    Default value: the docs folder of this repository

.EXAMPLE
    .\Get-KQMSpec.ps1

    Downloads the latest spec and saves it as docs\KQM-v1.json

.EXAMPLE
    .\Get-KQMSpec.ps1 -ApiVersion v2 -WhatIf

    Shows where the v2 spec would be saved without downloading it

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

[CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Product = 'KQM',

        [Parameter(Mandatory = $false)]
        [ValidatePattern('^[A-Za-z0-9._-]+$')]
        [string]$ApiVersion = 'v1',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$SpecUri = "https://api.kaseyaquotemanager.com/docs/$ApiVersion/swagger.json",

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OutputPath
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent
if (-not $OutputPath) { $OutputPath = Join-Path -Path $RootPath -ChildPath 'docs' }

# Windows PowerShell does not always negotiate TLS 1.2 by default
if ($PSEdition -eq 'Desktop') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

#EndRegion  [ Prerequisites ]

#Region     [ Download Spec ]

try {

    Write-Verbose " - (1/2) - $(Get-Date -Format MM-dd-HH:mm) - Downloading [ $SpecUri ]"

    $Response   = Invoke-WebRequest -Uri $SpecUri -UseBasicParsing -ErrorAction Stop -Headers @{ Accept = 'application/json' }
    $Bytes      = $Response.RawContentStream.ToArray()
    $Spec       = [System.Text.Encoding]::UTF8.GetString($Bytes).TrimStart([char]0xFEFF) | ConvertFrom-Json

    if (-not $Spec.openapi -and -not $Spec.swagger) { throw "The response from [ $SpecUri ] is not an OpenAPI spec" }
    if (-not $Spec.paths) { throw "The spec from [ $SpecUri ] does not contain any paths" }

    $SpecVersion    = if ($Spec.info.version) { [string]$Spec.info.version } else { $ApiVersion }
    $FileName       = "$Product-$($SpecVersion -replace '[^A-Za-z0-9._-]', '').json"
    $FilePath       = Join-Path -Path $OutputPath -ChildPath $FileName

    Write-Verbose " - (2/2) - $(Get-Date -Format MM-dd-HH:mm) - Saving [ $FilePath ]"

    $Existed = Test-Path -Path $FilePath -PathType Leaf

    # Line endings are ignored because git can convert them
    $Unchanged = $false
    if ($Existed) {
        $OldText    = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($FilePath)).TrimStart([char]0xFEFF) -replace "`r`n", "`n"
        $NewText    = [System.Text.Encoding]::UTF8.GetString($Bytes).TrimStart([char]0xFEFF) -replace "`r`n", "`n"
        $Unchanged  = $OldText.Trim() -ceq $NewText.Trim()
    }

    if ($Existed -and -not $Unchanged) {
        $ArchivePath = Join-Path -Path (Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')) -ChildPath 'docs'
        if ($PSCmdlet.ShouldProcess($FilePath, "Copy the old spec to [ $ArchivePath ]")) {
            New-Item -Path $ArchivePath -ItemType Directory -Force > $null
            Copy-Item -Path $FilePath -Destination $ArchivePath -Force
        }
    }

    if ($Unchanged) { Write-Verbose " -       - The spec has not changed, [ $FilePath ] is not rewritten" }
    elseif ($PSCmdlet.ShouldProcess($FilePath, 'Save the OpenAPI spec')) {
        if (-not (Test-Path -Path $OutputPath -PathType Container)) { New-Item -Path $OutputPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllBytes($FilePath, $Bytes)
    }

    $PathCount      = @($Spec.paths.PSObject.Properties).Count
    $OperationCount = 0
    foreach ($PathItem in $Spec.paths.PSObject.Properties) {
        $OperationCount += @($PathItem.Value.PSObject.Properties | Where-Object { $_.Name -in 'get', 'post', 'put', 'patch', 'delete' }).Count
    }

    [PSCustomObject]@{
        Product         = $Product
        Version         = $SpecVersion
        Path            = $FilePath
        Overwritten     = ($Existed -and -not $Unchanged)
        Unchanged       = $Unchanged
        Paths           = $PathCount
        Operations      = $OperationCount
        SpecUri         = $SpecUri
    }

}
catch {
    Write-Error $_
    exit 1
}

#EndRegion  [ Download Spec ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)
