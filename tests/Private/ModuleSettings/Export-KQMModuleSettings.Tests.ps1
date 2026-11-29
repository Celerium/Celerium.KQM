<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Export-KQMModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Export-KQMModuleSettings function

.DESCRIPTION
    Pester tests for the Export-KQMModuleSettings function

    The settings are only written to the TestDrive, the config file of the current user is never touched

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
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName    = $PesterTestName -replace '.Tests.ps1', ''
    $IsWindowsHost  = Test-IsWindowsPlatform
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
        Add-KQMBaseURI -BaseUri 'https://export.example.test'
        Add-KQMAPIKey -ApiKey 'export-test-key'
        $Global:KQMModuleJSONConversionDepth = 100

        $ConfigPath = Join-Path -Path $TestDrive -ChildPath ("config-" + [guid]::NewGuid().ToString('N'))
    }

    Context "[ $CommandName ] exported config file" {

        It "Creates the config folder & file" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            $ConfigPath | Should -Exist
            Join-Path -Path $ConfigPath -ChildPath 'config.psd1' | Should -Exist
        }

        It "Writes a valid PowerShell data file with the module settings" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1')

            $Config.Keys.Count | Should -Be 4
            $Config.KQMModuleBaseUri | Should -Be 'https://export.example.test'
            $Config.KQMModuleBaseUriComplete | Should -Be 'https://export.example.test/v1'
            $Config.KQMModuleJSONConversionDepth | Should -Be '100'
            $Config.KQMModuleApiSecretKey | Should -Not -BeNullOrEmpty
        }

        It "Does not store the API key as plain text" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            Get-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Raw | Should -Not -Match 'export-test-key'
        }

        It "Writes an API key that can be read again" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1')
            $Secure = ConvertTo-SecureString -String $Config.KQMModuleApiSecretKey
            [System.Net.NetworkCredential]::new('', $Secure).Password | Should -BeExactly 'export-test-key'
        }

        It "Uses the defined file name" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -KQMConfigFile 'custom.psd1' -WarningAction SilentlyContinue

            Join-Path -Path $ConfigPath -ChildPath 'custom.psd1' | Should -Exist
            Join-Path -Path $ConfigPath -ChildPath 'config.psd1' | Should -Not -Exist
        }

        It "Replaces an existing config file" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue
            Add-KQMBaseURI -BaseUri 'https://second.example.test'
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            (Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1')).KQMModuleBaseUri | Should -Be 'https://second.example.test'
        }

        It "Hides the config folder on Windows" -Skip:(-not $IsWindowsHost) {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            ((Get-Item -Path $ConfigPath -Force).Attributes -band [System.IO.FileAttributes]::Hidden) | Should -Be ([System.IO.FileAttributes]::Hidden)
        }

        It "Does not return anything" {
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

    Context "[ $CommandName ] missing settings" {

        It "Throws when the API key is not set & does not write a file" {
            Remove-KQMAPIKey

            { Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue } | Should -Throw '*KQMModuleApiSecretKey*'
            $ConfigPath | Should -Not -Exist
        }

        It "Throws when the base uri is not set & does not write a file" {
            Remove-KQMBaseURI

            { Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue } | Should -Throw '*KQMModuleBaseUri*'
            $ConfigPath | Should -Not -Exist
        }

    }

}
