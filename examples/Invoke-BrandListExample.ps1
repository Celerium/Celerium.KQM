<#
.SYNOPSIS
    Pulls every brand from Kaseya Quote Manager using the Celerium.KQM module

.DESCRIPTION
    The Invoke-BrandListExample script returns all brands by using Get-KQMBrand with the
    AllResults parameter, which requests every page (100 brands per request) for you.
    Only GET requests are used, nothing is created, changed, or deleted.

.PARAMETER Name
    Optional wildcard filter that is applied to the brand name after the brands are downloaded.

.PARAMETER ModifiedAfter
    Optional date. Only brands modified after this date are returned.

.PARAMETER ExportPath
    Optional path of a CSV file the results are also exported to.

.EXAMPLE
    .\Invoke-BrandListExample.ps1

    Returns every brand

.EXAMPLE
    .\Invoke-BrandListExample.ps1 -Name 'Micro*' -ExportPath .\Brands.csv -Verbose

    Returns the brands that start with Micro & exports them to a CSV file

.EXAMPLE
    .\Invoke-BrandListExample.ps1 -ModifiedAfter (Get-Date).AddDays(-30)

    Returns the brands that were modified in the last 30 days

.NOTES
    Requires an API key. Either set the KQM_API_KEY environment variable or run Add-KQMAPIKey first.

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://github.com/Celerium/Celerium.KQM
#>

#Requires -Version 5.1

#Region     [ Parameters ]

    [CmdletBinding()]
    param (
        [Parameter()]
        [string]$Name,

        [Parameter()]
        [datetime]$ModifiedAfter,

        [Parameter()]
        [string]$ExportPath
    )

#EndRegion  [ Parameters ]

    Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
    Write-Verbose " - (0/2) - $(Get-Date -Format MM-dd-HH:mm) - Setting up prerequisites"

#Region     [ Prerequisites ]

    if (-not (Get-Module -Name Celerium.KQM)) {
        Import-Module -Name Celerium.KQM -ErrorAction Stop -Verbose:$false
    }

    if (-not (Get-KQMAPIKey -WarningAction SilentlyContinue)) {
        if ($env:KQM_API_KEY) {
            Add-KQMAPIKey -ApiKey $env:KQM_API_KEY
        }
        else {
            throw 'No KQM API key found. Set the KQM_API_KEY environment variable or run Add-KQMAPIKey before running this script.'
        }
    }

#EndRegion  [ Prerequisites ]

    Write-Verbose " - (1/2) - $(Get-Date -Format MM-dd-HH:mm) - Getting brands"

#Region     [ Brands ]

    $BrandParams = @{ AllResults = $true }
    if ($PSBoundParameters.ContainsKey('ModifiedAfter')) { $BrandParams.ModifiedAfter = $ModifiedAfter }

    $Brands = @(Get-KQMBrand @BrandParams)

    if ($Name) { $Brands = @($Brands | Where-Object { $_.name -like $Name }) }

    Write-Verbose "Found [ $($Brands.Count) ] brand(s)"

    $Results = foreach ($Brand in $Brands) {
        [PSCustomObject]@{
            Id              = $Brand.id
            Name            = $Brand.name
            ImageFilename   = $Brand.imageFilename
            CreateDate      = $Brand.createDate
            ModifiedDate    = $Brand.modifiedDate
        }
    }

#EndRegion  [ Brands ]

    Write-Verbose " - (2/2) - $(Get-Date -Format MM-dd-HH:mm) - Done"

#Region     [ Output ]

    if ($ExportPath -and $Results) {
        $Results | Export-Csv -Path $ExportPath -NoTypeInformation
        Write-Verbose "Exported [ $(@($Results).Count) ] brand(s) to [ $ExportPath ]"
    }

    $Results

#EndRegion  [ Output ]

    Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
