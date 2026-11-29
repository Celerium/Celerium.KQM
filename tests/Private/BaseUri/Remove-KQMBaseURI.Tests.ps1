<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Remove-KQMBaseURI.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Remove-KQMBaseURI function

.DESCRIPTION
    Pester tests for the Remove-KQMBaseURI function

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

    It "Removes both base uri variables even though they are read only" {
        Add-KQMBaseURI -BaseUri 'https://example.test'

        Remove-KQMBaseURI

        Get-Variable -Name 'KQMModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Get-Variable -Name 'KQMModuleBaseUriComplete' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Get-KQMBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It "Does not remove the base uri with -WhatIf" {
        Add-KQMBaseURI -BaseUri 'https://example.test'

        Remove-KQMBaseURI -WhatIf *> $null
        Get-KQMBaseURI | Should -BeExactly 'https://example.test'
    }

    It "Does not ask for confirmation" {
        $Binding = (Get-Command -Name Remove-KQMBaseURI).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
        $Binding.SupportsShouldProcess | Should -BeTrue
        $Binding.ConfirmImpact | Should -Be 'None'
    }

    It "Warns when there is no base uri to remove" {
        Remove-Variable -Name 'KQMModuleBaseUri', 'KQMModuleBaseUriComplete' -Scope Global -Force -ErrorAction SilentlyContinue

        Remove-KQMBaseURI -WarningVariable Warned -WarningAction SilentlyContinue

        "$Warned" | Should -BeLike '*Nothing to remove*'
    }

    It "Does not remove the API key" {
        Add-KQMBaseURI -BaseUri 'https://example.test'
        Add-KQMAPIKey -ApiKey 'remove-uri-test-key'

        Remove-KQMBaseURI

        Get-KQMAPIKey -AsPlainText | Should -BeExactly 'remove-uri-test-key'
    }

}
