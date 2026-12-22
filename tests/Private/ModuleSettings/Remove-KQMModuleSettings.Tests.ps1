<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Remove-KQMModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Remove-KQMModuleSettings function

.DESCRIPTION
    Pester tests for the Remove-KQMModuleSettings function

    Only folders in the TestDrive are removed, the config folder of the current user is never touched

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
        Add-KQMBaseURI -BaseUri 'https://remove.example.test'
        Add-KQMAPIKey -ApiKey 'remove-settings-test-key'

        $ConfigPath = Join-Path -Path $TestDrive -ChildPath ("config-" + [guid]::NewGuid().ToString('N'))
        Export-KQMModuleSettings -KQMConfigPath $ConfigPath -WarningAction SilentlyContinue
    }

    It "Removes the config folder" {
        $Result = Remove-KQMModuleSettings -KQMConfigPath $ConfigPath

        $ConfigPath | Should -Not -Exist
        "$Result" | Should -BeLike '*removed successfully*'
    }

    It "Keeps the module variables without -AndVariables" {
        Remove-KQMModuleSettings -KQMConfigPath $ConfigPath > $null

        Get-KQMBaseURI | Should -BeExactly 'https://remove.example.test'
        Get-KQMAPIKey -AsPlainText | Should -BeExactly 'remove-settings-test-key'
    }

    It "Removes the API key & base uri with -AndVariables" {
        Remove-KQMModuleSettings -KQMConfigPath $ConfigPath -AndVariables > $null

        $ConfigPath | Should -Not -Exist
        Get-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Get-Variable -Name 'KQMModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It "Does not remove anything with -WhatIf" {
        Remove-KQMModuleSettings -KQMConfigPath $ConfigPath -AndVariables -WhatIf *> $null

        $ConfigPath | Should -Exist
        Join-Path -Path $ConfigPath -ChildPath 'config.psd1' | Should -Exist
        Get-KQMBaseURI | Should -BeExactly 'https://remove.example.test'
        Get-KQMAPIKey -AsPlainText | Should -BeExactly 'remove-settings-test-key'
    }

    It "Does not remove the folder or call the variable removal functions with -WhatIf & -AndVariables" {
        $WhatIfPath = Join-Path -Path $TestDrive -ChildPath 'WhatIfSettings'
        New-Item -Path $WhatIfPath -ItemType Directory -Force > $null
        Mock Remove-KQMAPIKey -ModuleName $ModuleName { }
        Mock Remove-KQMBaseURI -ModuleName $ModuleName { }

        Remove-KQMModuleSettings -KQMConfigPath $WhatIfPath -AndVariables -WhatIf *> $null

        $WhatIfPath | Should -Exist
        Should -Invoke Remove-KQMAPIKey -ModuleName $ModuleName -Times 0 -Exactly
        Should -Invoke Remove-KQMBaseURI -ModuleName $ModuleName -Times 0 -Exactly
    }

    It "Removes the folder & calls the variable removal functions with -AndVariables" {
        $RemovePath = Join-Path -Path $TestDrive -ChildPath 'RemoveSettings'
        New-Item -Path $RemovePath -ItemType Directory -Force > $null
        Mock Remove-KQMAPIKey -ModuleName $ModuleName { }
        Mock Remove-KQMBaseURI -ModuleName $ModuleName { }

        Remove-KQMModuleSettings -KQMConfigPath $RemovePath -AndVariables | Out-Null

        $RemovePath | Should -Not -Exist
        Should -Invoke Remove-KQMAPIKey -ModuleName $ModuleName -Times 1 -Exactly
        Should -Invoke Remove-KQMBaseURI -ModuleName $ModuleName -Times 1 -Exactly
    }

    It "Warns when the config folder does not exist" {
        $Missing = Join-Path -Path $TestDrive -ChildPath 'does-not-exist'

        Remove-KQMModuleSettings -KQMConfigPath $Missing -WarningVariable Warned -WarningAction SilentlyContinue > $null

        "$Warned" | Should -BeLike '*No configuration folder found*'
    }

    It "Does not ask for confirmation" {
        $Binding = (Get-Command -Name Remove-KQMModuleSettings).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
        $Binding.SupportsShouldProcess | Should -BeTrue
        $Binding.ConfirmImpact | Should -Be 'None'
    }

}
