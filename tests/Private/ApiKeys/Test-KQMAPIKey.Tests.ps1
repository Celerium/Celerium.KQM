<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Test-KQMAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Test-KQMAPIKey function

.DESCRIPTION
    Pester tests for the Test-KQMAPIKey function

    No real API calls are made, Invoke-WebRequest is mocked in every test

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

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiKeys') {

    BeforeEach {
        Add-KQMBaseURI -BaseUri 'https://example.test'
        Add-KQMAPIKey -ApiKey 'test-key-123'
    }

    Context "[ $CommandName ] valid API key" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[]' -StatusDescription 'OK' }
        }

        It "Returns the status of the response" {
            $Result = Test-KQMAPIKey

            $Result.StatusCode | Should -Be 200
            $Result.StatusDescription | Should -Be 'OK'
            $Result.URI | Should -Be 'https://example.test/v1/brand?pageSize=1'
        }

        It "Sends a GET request with the apiKey header" {
            Test-KQMAPIKey > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and
                $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?pageSize=1' -and
                $Headers['apiKey'] -eq 'test-key-123' -and
                $Headers['Accept'] -eq 'application/json' -and
                -not $Headers.ContainsKey('Authorization')
            }
        }

        It "Uses the module user agent" {
            Test-KQMAPIKey > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UserAgent -like 'Celerium.KQM/*' }
        }

        It "Uses the defined base uri without a trailing slash" {
            $Result = Test-KQMAPIKey -BaseUri 'https://other.example.test/'

            $Result.URI | Should -Be 'https://other.example.test/v1/brand?pageSize=1'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://other.example.test/v1/brand?pageSize=1' }
        }

        It "Does not return the API key" {
            ((Test-KQMAPIKey | ConvertTo-Json) -match 'test-key-123') | Should -BeFalse
        }

    }

    Context "[ $CommandName ] invalid API key" {

        It "Returns the failed status code & message instead of throwing a [ <Status> ] error" -ForEach @(
            @{ Status = 401 }, @{ Status = 404 }, @{ Status = 500 }
        ) {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode $Status -Message 'The remote server returned an error') }

            $Result = Test-KQMAPIKey

            $Result.StatusCode | Should -Be $Status
            $Result.Method | Should -Be 'GET'
            $Result.Message | Should -Be 'The remote server returned an error'
            $Result.URI | Should -Be 'https://example.test/v1/brand?pageSize=1'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context "[ $CommandName ] missing settings" {

        It "Writes an error without sending a request when the API key is not set" {
            Remove-KQMAPIKey

            { Test-KQMAPIKey -ErrorAction Stop } | Should -Throw '*Add-KQMAPIKey*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Writes an error without sending a request when the base uri is not set" {
            Remove-KQMBaseURI

            { Test-KQMAPIKey -ErrorAction Stop } | Should -Throw '*Add-KQMBaseURI*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

}
