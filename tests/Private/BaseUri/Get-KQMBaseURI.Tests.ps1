<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-KQMBaseURI.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Get-KQMBaseURI function

.DESCRIPTION
    Pester tests for the Get-KQMBaseURI function

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.KQM',

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory = $true)]
    [ValidateSet('built', 'notBuilt')]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName    = $PesterTestName -replace '.Tests.ps1', ''
}

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('baseUri') {

    Context "[ $CommandName ] base uri is set" {

        BeforeAll {
            Add-KQMBaseURI -BaseUri 'https://example.test'
        }

        It "Returns the base uri" {
            Get-KQMBaseURI | Should -BeExactly 'https://example.test'
        }

        It "Returns the base uri with the API version with -AndApiUri" {
            Get-KQMBaseURI -AndApiUri | Should -BeExactly 'https://example.test/v1'
        }

        It "Does not warn" {
            Get-KQMBaseURI -WarningVariable Warned -WarningAction SilentlyContinue > $null
            $Warned | Should -BeNullOrEmpty
        }

    }

    Context "[ $CommandName ] base uri is not set" {

        BeforeAll {
            Remove-Variable -Name 'KQMModuleBaseUri', 'KQMModuleBaseUriComplete' -Scope Global -Force -ErrorAction SilentlyContinue
        }

        It "Warns & returns nothing" {
            $Result = Get-KQMBaseURI -WarningVariable Warned -WarningAction SilentlyContinue
            $Result | Should -BeNullOrEmpty
            "$Warned" | Should -BeLike '*Add-KQMBaseURI*'
        }

        It "Warns & returns nothing with -AndApiUri" {
            $Result = Get-KQMBaseURI -AndApiUri -WarningVariable Warned -WarningAction SilentlyContinue
            $Result | Should -BeNullOrEmpty
            "$Warned" | Should -BeLike '*Add-KQMBaseURI*'
        }

    }

}
