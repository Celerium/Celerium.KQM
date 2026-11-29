<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Remove-KQMAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Remove-KQMAPIKey function

.DESCRIPTION
    Pester tests for the Remove-KQMAPIKey function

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

    BeforeEach {
        Remove-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -Force -ErrorAction SilentlyContinue
    }

    It "Removes the API key even though the variable is read only" {
        Add-KQMAPIKey -ApiKey 'remove-test-key'

        Remove-KQMAPIKey

        Get-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Get-KQMAPIKey -WarningAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It "Does not remove the API key with -WhatIf" {
        Add-KQMAPIKey -ApiKey 'remove-test-key'

        Remove-KQMAPIKey -WhatIf *> $null
        Get-KQMAPIKey -AsPlainText | Should -BeExactly 'remove-test-key'
    }

    It "Does not ask for confirmation" {
        $Binding = (Get-Command -Name Remove-KQMAPIKey).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
        $Binding.SupportsShouldProcess | Should -BeTrue
        $Binding.ConfirmImpact | Should -Be 'None'
    }

    It "Warns when there is no API key to remove" {
        Remove-KQMAPIKey -WarningVariable Warned -WarningAction SilentlyContinue

        "$Warned" | Should -BeLike '*Nothing to remove*'
    }

    It "Does not remove the base uri" {
        Add-KQMAPIKey -ApiKey 'remove-test-key'

        Remove-KQMAPIKey

        Get-KQMBaseURI | Should -Not -BeNullOrEmpty
    }

}
