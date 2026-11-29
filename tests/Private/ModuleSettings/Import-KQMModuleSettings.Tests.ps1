<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Import-KQMModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Import-KQMModuleSettings function

.DESCRIPTION
    Pester tests for the Import-KQMModuleSettings function

    The settings are only read from the TestDrive, the config file of the current user is never touched.
    The KQM_BASE_URI & KQM_API_KEY environment variables are cleared during the tests & restored afterwards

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
        $SavedEnvironment = @{}
        foreach ($Name in 'KQM_BASE_URI', 'KQM_API_KEY') {
            $SavedEnvironment[$Name] = [Environment]::GetEnvironmentVariable($Name)
            [Environment]::SetEnvironmentVariable($Name, $null)
        }

        Remove-TestGlobalVariable
        $ConfigPath = Join-Path -Path $TestDrive -ChildPath ("config-" + [guid]::NewGuid().ToString('N'))
    }

    AfterEach {
        foreach ($Name in $SavedEnvironment.Keys) { [Environment]::SetEnvironmentVariable($Name, $SavedEnvironment[$Name]) }
    }

    Context "[ $CommandName ] without a config file" {

        It "Sets the default base uri" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMBaseURI | Should -BeExactly 'https://api.kaseyaquotemanager.com'
            Get-KQMBaseURI -AndApiUri | Should -BeExactly 'https://api.kaseyaquotemanager.com/v1'
        }

        It "Sets the user agent" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            $Global:KQMModuleUserAgent | Should -Match '^Celerium\.KQM/\d+\.\d+\.\d+ - '
        }

        It "Sets the JSON conversion depth" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            $Global:KQMModuleJSONConversionDepth | Should -Be 100
        }

        It "Does not set an API key" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMAPIKey -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Does not create the config folder" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            $ConfigPath | Should -Not -Exist
        }

    }

    Context "[ $CommandName ] with a config file" {

        BeforeEach {
            Add-KQMBaseURI -BaseUri 'https://config.example.test'
            Add-KQMAPIKey -ApiKey 'config-test-key'
            $Global:KQMModuleJSONConversionDepth = 42
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue

            Remove-TestGlobalVariable
        }

        It "Loads the base uri, API key, & JSON conversion depth" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMBaseURI | Should -BeExactly 'https://config.example.test'
            Get-KQMBaseURI -AndApiUri | Should -BeExactly 'https://config.example.test/v1'
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'config-test-key'
            $Global:KQMModuleJSONConversionDepth | Should -Be 42
            $Global:KQMModuleJSONConversionDepth | Should -BeOfType [int]
        }

        It "Loads the API key as a secure string" {
            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            $Global:KQMModuleApiSecretKey | Should -BeOfType [securestring]
        }

        It "Loads a config file with a custom name" {
            Add-KQMBaseURI -BaseUri 'https://custom.example.test'
            Add-KQMAPIKey -ApiKey 'custom-test-key'
            $Global:KQMModuleJSONConversionDepth = 100
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -KQMConfigFile 'custom.psd1' -WarningAction SilentlyContinue
            Remove-Item -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1')
            Remove-TestGlobalVariable

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath -KQMConfigFile 'custom.psd1'

            Get-KQMBaseURI | Should -BeExactly 'https://custom.example.test'
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'custom-test-key'
        }

        It "Warns & keeps the defaults when the config file is not valid" {
            Set-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Value '@{ this is not valid'

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningVariable Warned -WarningAction SilentlyContinue

            "$Warned" | Should -BeLike '*could not be loaded*'
            Get-KQMBaseURI | Should -BeExactly 'https://api.kaseyaquotemanager.com'
            $Global:KQMModuleJSONConversionDepth | Should -Be 100
            Get-KQMAPIKey -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

    Context "[ $CommandName ] environment variables" {

        It "Uses the KQM_API_KEY environment variable" {
            [Environment]::SetEnvironmentVariable('KQM_API_KEY', 'env-test-key')

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'env-test-key'
        }

        It "Uses the KQM_BASE_URI environment variable" {
            [Environment]::SetEnvironmentVariable('KQM_BASE_URI', 'https://env.example.test/ignored/path')

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMBaseURI | Should -BeExactly 'https://env.example.test'
            Get-KQMBaseURI -AndApiUri | Should -BeExactly 'https://env.example.test/v1'
        }

        It "Takes precedence over the config file" {
            Add-KQMBaseURI -BaseUri 'https://config.example.test'
            Add-KQMAPIKey -ApiKey 'config-test-key'
            $Global:KQMModuleJSONConversionDepth = 100
            Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue
            Remove-TestGlobalVariable

            [Environment]::SetEnvironmentVariable('KQM_BASE_URI', 'https://env.example.test')
            [Environment]::SetEnvironmentVariable('KQM_API_KEY', 'env-test-key')

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath

            Get-KQMBaseURI | Should -BeExactly 'https://env.example.test'
            Get-KQMAPIKey -AsPlainText | Should -BeExactly 'env-test-key'
        }

        It "Warns & keeps the default base uri when KQM_BASE_URI is not valid" {
            [Environment]::SetEnvironmentVariable('KQM_BASE_URI', 'http://insecure.example.test')

            Import-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningVariable Warned -WarningAction SilentlyContinue

            "$Warned" | Should -BeLike '*KQM_BASE_URI*'
            Get-KQMBaseURI | Should -BeExactly 'https://api.kaseyaquotemanager.com'
        }

        It "Configures the module when it is imported" {
            [Environment]::SetEnvironmentVariable('KQM_API_KEY', 'import-env-test-key')
            [Environment]::SetEnvironmentVariable('KQM_BASE_URI', 'https://import.example.test')

            try {
                Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment

                Get-KQMAPIKey -AsPlainText | Should -BeExactly 'import-env-test-key'
                Get-KQMBaseURI | Should -BeExactly 'https://import.example.test'
            }
            finally {
                [Environment]::SetEnvironmentVariable('KQM_API_KEY', $null)
                [Environment]::SetEnvironmentVariable('KQM_BASE_URI', $null)
                Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
            }
        }

    }

}
