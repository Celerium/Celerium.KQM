<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Add-KQMAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Add-KQMAPIKey function

.DESCRIPTION
    Pester tests for the Add-KQMAPIKey function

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

    Context "[ $CommandName ] plain text API key" {

        It "Stores the API key as a secure string in a global variable" {
            Add-KQMAPIKey -ApiKey 'plain-text-key'

            $Global:KQMModuleApiSecretKey | Should -BeOfType [securestring]
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'plain-text-key'
        }

        It "Does not return anything" {
            Add-KQMAPIKey -ApiKey 'plain-text-key' | Should -BeNullOrEmpty
        }

        It "Accepts the API key from the pipeline" {
            'piped-key' | Add-KQMAPIKey
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'piped-key'
        }

        It "Replaces an existing API key" {
            Add-KQMAPIKey -ApiKey 'first-key'
            Add-KQMAPIKey -ApiKey 'second-key'
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'second-key'
        }

        It "Protects the variable from accidental changes" {
            Add-KQMAPIKey -ApiKey 'plain-text-key'
            (Get-Variable -Name 'KQMModuleApiSecretKey' -Scope Global).Options | Should -Match 'ReadOnly'
        }

        It "Prompts for the API key when it is empty" {
            Mock Read-Host -ModuleName $ModuleName { ConvertTo-SecureString -String 'prompted-key' -AsPlainText -Force }

            Add-KQMAPIKey
            Should -Invoke Read-Host -ModuleName $ModuleName -Times 1 -Exactly
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'prompted-key'
        }

        It "Is also available with the Set-KQMAPIKey alias" {
            (Get-Alias -Name 'Set-KQMAPIKey').ResolvedCommandName | Should -Be 'Add-KQMAPIKey'
            Set-KQMAPIKey -ApiKey 'alias-key'
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'alias-key'
        }

    }

    Context "[ $CommandName ] secure string API key" {

        It "Stores the secure string" {
            $Secure = ConvertTo-SecureString -String 'secure-key' -AsPlainText -Force
            Add-KQMAPIKey -ApiKeySecureString $Secure

            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'secure-key'
        }

        It "Does not accept both parameters" {
            $Secure = ConvertTo-SecureString -String 'secure-key' -AsPlainText -Force
            { Add-KQMAPIKey -ApiKey 'a' -ApiKeySecureString $Secure } | Should -Throw
        }

        It "Does not accept an empty secure string" {
            { Add-KQMAPIKey -ApiKeySecureString $null } | Should -Throw
        }

    }

}
