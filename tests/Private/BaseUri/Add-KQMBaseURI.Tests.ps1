<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Add-KQMBaseURI.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Add-KQMBaseURI function

.DESCRIPTION
    Pester tests for the Add-KQMBaseURI function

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

    BeforeEach {
        Remove-Variable -Name 'KQMModuleBaseUri', 'KQMModuleBaseUriComplete' -Scope Global -Force -ErrorAction SilentlyContinue
    }

    Context "[ $CommandName ] valid base uri" {

        It "Uses the KQM API as the default base uri" {
            Add-KQMBaseURI

            $Global:KQMModuleBaseUri | Should -BeExactly 'https://api.kaseyaquotemanager.com'
            $Global:KQMModuleBaseUriComplete | Should -BeExactly 'https://api.kaseyaquotemanager.com/v1'
        }

        It "Does not return anything" {
            Add-KQMBaseURI -BaseUri 'https://example.test' | Should -BeNullOrEmpty
        }

        It "Sets the base uri & the base uri with the API version" {
            Add-KQMBaseURI -BaseUri 'https://example.test'

            $Global:KQMModuleBaseUri | Should -BeExactly 'https://example.test'
            $Global:KQMModuleBaseUriComplete | Should -BeExactly 'https://example.test/v1'
        }

        It "Accepts the base uri from the pipeline & by position" {
            'https://piped.example.test' | Add-KQMBaseURI
            $Global:KQMModuleBaseUri | Should -BeExactly 'https://piped.example.test'

            Add-KQMBaseURI 'https://positional.example.test'
            $Global:KQMModuleBaseUri | Should -BeExactly 'https://positional.example.test'
        }

        It "Keeps only the scheme & host of a longer uri" -ForEach @(
            @{ Value = 'https://example.test/';                     Expected = 'https://example.test' }
            @{ Value = 'https://example.test/v1/brand?page=1';      Expected = 'https://example.test' }
            @{ Value = '  https://example.test  ';                  Expected = 'https://example.test' }
            @{ Value = 'HTTPS://Example.TEST';                      Expected = 'https://example.test' }
            @{ Value = 'https://example.test:8443/path';            Expected = 'https://example.test:8443' }
            @{ Value = 'https://example.test:443';                  Expected = 'https://example.test' }
        ) {
            Add-KQMBaseURI -BaseUri $Value

            $Global:KQMModuleBaseUri | Should -BeExactly $Expected
            $Global:KQMModuleBaseUriComplete | Should -BeExactly "$Expected/v1"
        }

        It "Replaces an existing base uri" {
            Add-KQMBaseURI -BaseUri 'https://first.example.test'
            Add-KQMBaseURI -BaseUri 'https://second.example.test'

            $Global:KQMModuleBaseUri | Should -BeExactly 'https://second.example.test'
        }

        It "Protects the variables from accidental changes" {
            Add-KQMBaseURI
            (Get-Variable -Name 'KQMModuleBaseUri' -Scope Global).Options | Should -Match 'ReadOnly'
            (Get-Variable -Name 'KQMModuleBaseUriComplete' -Scope Global).Options | Should -Match 'ReadOnly'
        }

        It "Is also available with the Set-KQMBaseURI alias" {
            (Get-Alias -Name 'Set-KQMBaseURI').ResolvedCommandName | Should -Be 'Add-KQMBaseURI'
            Set-KQMBaseURI -BaseUri 'https://alias.example.test'
            $Global:KQMModuleBaseUri | Should -BeExactly 'https://alias.example.test'
        }

    }

    Context "[ $CommandName ] invalid base uri" {

        It "Does not accept [ <Value> ]" -ForEach @(
            @{ Value = 'http://example.test' }
            @{ Value = 'ftp://example.test' }
            @{ Value = 'example.test' }
            @{ Value = '/v1/brand' }
            @{ Value = 'not a uri' }
        ) {
            { Add-KQMBaseURI -BaseUri $Value } | Should -Throw '*is not valid*'
        }

        It "Does not accept an empty uri" {
            { Add-KQMBaseURI -BaseUri '' } | Should -Throw
        }

        It "Does not change the existing base uri when the new one is not valid" {
            Add-KQMBaseURI -BaseUri 'https://example.test'
            { Add-KQMBaseURI -BaseUri 'http://example.test' } | Should -Throw

            $Global:KQMModuleBaseUri | Should -BeExactly 'https://example.test'
        }

    }

}
