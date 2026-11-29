<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: ConvertTo-KQMQueryString.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the ConvertTo-KQMQueryString function

.DESCRIPTION
    Pester tests for the ConvertTo-KQMQueryString function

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

    Context "[ $CommandName ] query string conversion" {

        It "Returns an empty string when there are no parameters" {
            ConvertTo-KQMQueryString -UriFilter @{} | Should -BeExactly ''
            ConvertTo-KQMQueryString | Should -BeExactly ''
        }

        It "Returns an empty string when every value is null or empty" {
            ConvertTo-KQMQueryString -UriFilter @{ a = $null; b = @() } | Should -BeExactly ''
        }

        It "Returns sorted key value pairs" {
            ConvertTo-KQMQueryString -UriFilter @{ pageSize = 10; customerID = 123; page = 2 } | Should -BeExactly 'customerID=123&page=2&pageSize=10'
        }

        It "Sorts the keys ordinally so that the result is the same on every culture" {
            $Filter = [hashtable]::new([System.StringComparer]::Ordinal)
            $Filter['b'] = 1; $Filter['A'] = 2; $Filter['a'] = 3
            ConvertTo-KQMQueryString -UriFilter $Filter | Should -BeExactly 'A=2&a=3&b=1'
        }

        It "Skips null values" {
            ConvertTo-KQMQueryString -UriFilter @{ page = 1; name = $null } | Should -BeExactly 'page=1'
        }

        It "Sends arrays as comma separated lists" {
            ConvertTo-KQMQueryString -UriFilter @{ ids = 1, 2, 3 } | Should -BeExactly 'ids=1,2,3'
        }

        It "Encodes the values of an array but not the separators" {
            ConvertTo-KQMQueryString -UriFilter @{ names = 'a b', 'c,d' } | Should -BeExactly 'names=a%20b,c%2Cd'
        }

        It "Skips null items of an array" {
            ConvertTo-KQMQueryString -UriFilter @{ ids = 1, $null, 3 } | Should -BeExactly 'ids=1,3'
        }

        It "Sends booleans as lowercase values" {
            ConvertTo-KQMQueryString -UriFilter @{ isActive = $true; isDefault = $false } | Should -BeExactly 'isActive=true&isDefault=false'
        }

        It "Converts UTC dates to the KQM date format" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            ConvertTo-KQMQueryString -UriFilter @{ modifiedAfter = $Date } | Should -BeExactly 'modifiedAfter=2025-01-02T03%3A04%3A05.000Z'
        }

        It "Converts local dates to UTC" {
            $Date       = [datetime]::new(2025, 6, 7, 8, 9, 10, 123, [System.DateTimeKind]::Local)
            $Expected   = $Date.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) -replace ':', '%3A'
            ConvertTo-KQMQueryString -UriFilter @{ modifiedAfter = $Date } | Should -BeExactly "modifiedAfter=$Expected"
        }

        It "Url encodes values" {
            ConvertTo-KQMQueryString -UriFilter @{ name = 'GW Tech & Co/Lab' } | Should -BeExactly 'name=GW%20Tech%20%26%20Co%2FLab'
        }

        It "Url encodes keys" {
            ConvertTo-KQMQueryString -UriFilter @{ 'a b' = 1 } | Should -BeExactly 'a%20b=1'
        }

        It "Does not add quotes to string values" {
            ConvertTo-KQMQueryString -UriFilter @{ id = [string[]]'1234567890123456789' } | Should -BeExactly 'id=1234567890123456789'
        }

        It "Sends hashtables as compressed JSON" {
            ConvertTo-KQMQueryString -UriFilter @{ filter = @{ a = 1 } } | Should -BeExactly 'filter=%7B%22a%22%3A1%7D'
        }

        It "Accepts the filter from the pipeline" {
            @{ page = 1 } | ConvertTo-KQMQueryString | Should -BeExactly 'page=1'
        }

        It "Uses the invariant culture for numbers" {
            $Culture = [System.Threading.Thread]::CurrentThread.CurrentCulture
            try {
                [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
                ConvertTo-KQMQueryString -UriFilter @{ ratio = 1.5 } | Should -BeExactly 'ratio=1.5'
            }
            finally { [System.Threading.Thread]::CurrentThread.CurrentCulture = $Culture }
        }

    }

}
