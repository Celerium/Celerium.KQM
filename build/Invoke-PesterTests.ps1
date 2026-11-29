<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Invoke-pesterTests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2023-04-1
        EMAIL:   celerium@Celerium.org
        Updated: 2023-09-16

    TODO:
    Add public function testing with secrets

.SYNOPSIS
    Invoke Pester tests against all functions in a module

.DESCRIPTION
    Invoke Pester tests against all functions in a module

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.KQM

.PARAMETER Version
    The version of the local module to import

.PARAMETER IncludeTag
    Tags to run tests against

.PARAMETER ExcludeTag
    Tags associated to test to skip

    Default value: Live, Online

    The 'Live' tests make real, read-only GET requests against the KQM API and require
    the KQM_API_KEY environment variable
    The 'Online' tests require internet access (online OpenAPI spec & GitHub pages documentation)

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.PARAMETER Output
    How detailed should the pester output be

    Default value: Normal

    Allowed values:
        'Detailed', 'Diagnostic', 'Minimal', 'None', 'Normal'


.EXAMPLE
    .\Invoke-PesterTests.ps1 -ModuleName Celerium.KQM -Version 1.2.3

    Runs various pester tests against all functions in the module
    and outputs the results to the console.

    An XML of the tests is also output to the build directory

.EXAMPLE
    .\Invoke-PesterTests.ps1 -Version 1.2.3 -BuildTarget built -IncludeTag Live -ExcludeTag Online

    Runs the live read-only tests against the built module, KQM_API_KEY must be set

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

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
    [string]$ModuleName = 'Celerium.KQM',

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory = $false)]
    [string[]]$IncludeTag = @(),

    [Parameter(Mandatory = $false)]
    [string[]]$ExcludeTag = @('Live', 'Online'),

    [Parameter(Mandatory = $false)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget = 'notBuilt',

    [Parameter(Mandatory = $false)]
    [ValidateSet('Detailed', 'Diagnostic', 'Minimal', 'None', 'Normal')]
    [string]$Output = 'Normal'
)

#EndRegion  [ Parameters ]

#Region     [ Prerequisites ]

try {

    # Not a #Requires statement because that prevents the exit code from reaching the caller when run with -File
    Import-Module -Name Pester -MinimumVersion 6.2.0 -ErrorAction Stop

    $RootPath = Split-Path -Path $PSScriptRoot -Parent

    $TestPath = Join-Path -Path $RootPath -ChildPath 'tests'

}
catch {
    Write-Error $_
    exit 1
}

#EndRegion  [ Prerequisites ]

#Region     [ Pester Configuration ]

$PesterContainerParams = @{
    ModuleName      = $ModuleName
    Version         = $Version
    BuildTarget     = $BuildTarget
}
$PesterContainer = New-PesterContainer -Path $TestPath -Data $PesterContainerParams

$PesterOptions = @{

    Run = @{
        Container = $PesterContainer
        PassThru = $true
    }

    Filter = @{
        Tag = $IncludeTag
        ExcludeTag = $ExcludeTag
    }

    TestResult = @{
        Enabled = $true
        OutputFormat = 'NUnitXml'
        OutputPath = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath "$($ModuleName)_$($BuildTarget)_Results.xml"
        OutputEncoding = 'UTF8'
    }

    Should = @{
        ErrorAction = 'Continue'
    }

    Output = @{
        Verbosity = $Output
    }

}

$PesterConfiguration = New-PesterConfiguration -Hashtable $PesterOptions

#EndRegion  [ Pester Configuration ]

#Region     [ Pester Invoke ]

$PesterResults = Invoke-Pester -Configuration $PesterConfiguration
Set-Variable -Name Invoke_PesterResults -Value $PesterResults -Scope Global -Force

# Fail the calling process (CI) when any test or container fails
if ($PesterResults.FailedCount -gt 0 -or $PesterResults.FailedContainersCount -gt 0 -or $PesterResults.FailedBlocksCount -gt 0) {
    exit 1
}

#EndRegion  [ Pester Invoke ]

