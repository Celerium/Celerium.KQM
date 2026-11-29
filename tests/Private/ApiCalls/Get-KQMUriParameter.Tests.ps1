<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-KQMUriParameter.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Get-KQMUriParameter function

.DESCRIPTION
    Pester tests for the Get-KQMUriParameter function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {

    Context "[ $CommandName ] parameter filtering" {

        It "Returns a hashtable" {
            $Result = Get-KQMUriParameter -BoundParameter @{ Page = 1 }
            $Result | Should -BeOfType [hashtable]
        }

        It "Returns an empty hashtable when there are no parameters" {
            $Result = Get-KQMUriParameter -BoundParameter @{}
            $Result | Should -BeOfType [hashtable]
            $Result.Count | Should -Be 0
        }

        It "Keeps the bound parameters with their values" {
            $Date   = Get-Date
            $Result = Get-KQMUriParameter -BoundParameter @{ Page = 2; Name = 'abc'; ModifiedAfter = $Date }
            $Result.Count | Should -Be 3
            $Result['Page'] | Should -Be 2
            $Result['Name'] | Should -Be 'abc'
            $Result['ModifiedAfter'] | Should -Be $Date
        }

        It "Removes the common parameter [ <_> ]" -ForEach @(
            'Verbose', 'Debug', 'ErrorAction', 'ErrorVariable', 'WarningAction', 'WarningVariable', 'InformationAction', 'InformationVariable',
            'OutVariable', 'OutBuffer', 'PipelineVariable', 'ProgressAction', 'WhatIf', 'Confirm'
        ) {
            $Result = Get-KQMUriParameter -BoundParameter @{ Page = 1; $_ = 'x' }
            $Result.Keys | Should -Not -Contain $_
            $Result.Keys | Should -Contain 'Page'
        }

        It "Removes the AllResults switch" {
            $Result = Get-KQMUriParameter -BoundParameter @{ Page = 1; AllResults = [switch]$true }
            $Result.Keys | Should -Not -Contain 'AllResults'
        }

        It "Removes the excluded parameters" {
            $Result = Get-KQMUriParameter -BoundParameter @{ Id = 5; Page = 1; Data = 'x' } -Exclude 'Id', 'Data'
            $Result.Count | Should -Be 1
            $Result.Keys | Should -Contain 'Page'
        }

        It "Renames the parameters that are in the name map" {
            $Result = Get-KQMUriParameter -BoundParameter @{ CustomerId = 5; Page = 1 } -NameMap @{ CustomerId = 'customerID'; Page = 'page' }
            @($Result.Keys) -ccontains 'customerID' | Should -BeTrue
            @($Result.Keys) -ccontains 'CustomerId' | Should -BeFalse -Because 'the original name is replaced'
            $Result['customerID'] | Should -Be 5
            $Result['page'] | Should -Be 1
        }

        It "Applies the case of the name map to the key" {
            $Result = Get-KQMUriParameter -BoundParameter @{ ProductId = 5 } -NameMap @{ ProductId = 'productID' }
            @($Result.Keys).Count | Should -Be 1
            @($Result.Keys)[0] | Should -BeExactly 'productID'
        }

        It "Keeps the name of a parameter that is not in the name map" {
            $Result = Get-KQMUriParameter -BoundParameter @{ Other = 1 } -NameMap @{ Page = 'page' }
            $Result.Keys | Should -Contain 'Other'
        }

        It "Does not change the bound parameters" {
            $Bound = @{ Id = 1; Page = 2 }
            Get-KQMUriParameter -BoundParameter $Bound -Exclude 'Id' -NameMap @{ Page = 'page' } > $null
            $Bound.Count | Should -Be 2
            $Bound.Keys | Should -Contain 'Id'
            $Bound.Keys | Should -Contain 'Page'
        }

        It "Requires the bound parameters" {
            $Attribute = (Get-Command -Name Get-KQMUriParameter).Parameters['BoundParameter'].Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }
            $Attribute.Mandatory | Should -BeTrue
        }

    }

}
