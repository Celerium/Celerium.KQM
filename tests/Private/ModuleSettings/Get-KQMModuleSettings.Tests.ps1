<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-KQMModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Get-KQMModuleSettings function

.DESCRIPTION
    Pester tests for the Get-KQMModuleSettings function

    The settings are only read from the TestDrive, the config file of the current user is never touched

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('moduleSettings') {

    BeforeEach {
        $ConfigPath = Join-Path -Path $TestDrive -ChildPath ("config-" + [guid]::NewGuid().ToString('N'))
    }

    It "Returns nothing when there is no config file" {
        Get-KQMModuleSettings -KQMConfigPath $ConfigPath | Should -BeNullOrEmpty
    }

    It "Returns the settings of the config file" {
        Add-KQMBaseURI -BaseUri 'https://get.example.test'
        Add-KQMAPIKey -ApiKey 'get-settings-test-key'
        Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

        $Result = Get-KQMModuleSettings -KQMConfigPath $ConfigPath

        $Result | Should -BeOfType [hashtable]
        $Result.KQMModuleBaseUri | Should -Be 'https://get.example.test'
        $Result.KQMModuleBaseUriComplete | Should -Be 'https://get.example.test/v1'
        $Result.KQMModuleApiSecretKey | Should -Not -BeNullOrEmpty
        $Result.KQMModuleJSONConversionDepth | Should -Not -BeNullOrEmpty
    }

    It "Reads the config file with the defined name" {
        Add-KQMBaseURI -BaseUri 'https://custom.example.test'
        Export-KQMModuleSettings -KQMConfigPath $ConfigPath -KQMConfigFile 'custom.psd1' -WarningAction SilentlyContinue

        (Get-KQMModuleSettings -KQMConfigPath $ConfigPath -KQMConfigFile 'custom.psd1').KQMModuleBaseUri | Should -Be 'https://custom.example.test'
        Get-KQMModuleSettings -KQMConfigPath $ConfigPath | Should -BeNullOrEmpty
    }

    It "Does not change the module variables" {
        Add-KQMBaseURI -BaseUri 'https://unchanged.example.test'
        Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue
        Add-KQMBaseURI -BaseUri 'https://current.example.test'

        Get-KQMModuleSettings -KQMConfigPath $ConfigPath > $null

        Get-KQMBaseURI | Should -BeExactly 'https://current.example.test'
    }

    It "Opens the config file with -OpenConfigFile" {
        Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue
        Mock Invoke-Item -ModuleName $ModuleName { }

        Get-KQMModuleSettings -KQMConfigPath $ConfigPath -OpenConfigFile | Should -BeNullOrEmpty

        Should -Invoke Invoke-Item -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Path -eq (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') }
    }

    It "Does not open a config file that does not exist" {
        Mock Invoke-Item -ModuleName $ModuleName { }

        Get-KQMModuleSettings -KQMConfigPath $ConfigPath -OpenConfigFile

        Should -Invoke Invoke-Item -ModuleName $ModuleName -Times 0 -Exactly
    }

}
