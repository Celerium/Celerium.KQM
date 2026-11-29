<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-KQMAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Get-KQMAPIKey function

.DESCRIPTION
    Pester tests for the Get-KQMAPIKey function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiKeys') {

    Context "[ $CommandName ] API key is set" {

        BeforeAll {
            Add-KQMAPIKey -ApiKey 'get-test-key'
        }

        It "Returns the API key as a secure string by default" {
            $Result = Get-KQMAPIKey
            $Result | Should -BeOfType [securestring]
        }

        It "Does not expose the API key in the default output" {
            (Get-KQMAPIKey | Out-String) | Should -Not -Match 'get-test-key'
        }

        It "Returns the API key as plain text with -AsPlainText" {
            $Result = Get-KQMAPIKey -AsPlainText
            $Result | Should -BeOfType [string]
            $Result | Should -BeExactly 'get-test-key'
        }

        It "Does not warn" {
            Get-KQMAPIKey -WarningVariable Warned -WarningAction SilentlyContinue > $null
            $Warned | Should -BeNullOrEmpty
        }

    }

    Context "[ $CommandName ] API key is not set" {

        BeforeAll {
            Remove-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -Force -ErrorAction SilentlyContinue
        }

        It "Warns & returns nothing" {
            $Result = Get-KQMAPIKey -WarningVariable Warned -WarningAction SilentlyContinue
            $Result | Should -BeNullOrEmpty
            "$Warned" | Should -BeLike '*Add-KQMAPIKey*'
        }

        It "Warns & returns nothing with -AsPlainText" {
            $Result = Get-KQMAPIKey -AsPlainText -WarningVariable Warned -WarningAction SilentlyContinue
            $Result | Should -BeNullOrEmpty
            "$Warned" | Should -BeLike '*Add-KQMAPIKey*'
        }

    }

}
