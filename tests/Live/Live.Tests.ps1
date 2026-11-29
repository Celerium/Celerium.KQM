<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Live.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests that make real read-only GET requests against the Kaseya Quote Manager API

.DESCRIPTION
    Pester tests that call the real KQM API to verify that the module works end to end

    These tests are tagged 'Live' & are skipped unless the KQM_API_KEY environment variable is set.
    The optional KQM_BASE_URI environment variable can change the base uri.

    Only GET requests are made (write functions are never called). The tests make at most 15 requests,
    each test waits 500 ms before it starts, because the KQM API allows 60 requests per minute.

    The account contains real customer data, so the tests only check the shape of the responses
    (ids, property names, & counts) & never put response values in test names or messages

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    $env:KQM_API_KEY = 'your-api-key'
    .\build\Invoke-PesterTests.ps1 -Version 1.1.0 -IncludeTag Live -ExcludeTag Online

    Runs the live tests with the API key of the current session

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
    $LiveConfigured = [bool]$env:KQM_API_KEY
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    if ($env:KQM_API_KEY) {
        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment
    }

    # Spaces the requests out so that the rate limit (60 requests per minute) is never reached
    function Wait-LiveRequest { Start-Sleep -Milliseconds 500 }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the live read-only functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Live') -Skip:(-not $LiveConfigured) {

    BeforeEach {
        Wait-LiveRequest
    }

    Context "Authentication" {

        # 1 request
        It "The API key is valid" {
            $Result = Test-KQMAPIKey

            $Result.StatusCode | Should -Be 200
            $Result.URI | Should -BeLike '*/v1/brand?pageSize=1'
        }

        # 1 request
        It "Fails with a 401 error when the API key is not valid" {
            $ValidKey = Get-KQMAPIKey
            try {
                Add-KQMAPIKey -ApiKey 'not-a-valid-api-key'

                $Failure = try { Get-KQMBrand -PageSize 1 -WarningAction SilentlyContinue } catch { $_ }
                $Failure.Exception.Message | Should -BeLike 'Invoke-KQMRequest : `[ 401 `]*'
            }
            finally { Add-KQMAPIKey -ApiKeySecureString $ValidKey }
        }

    }

    Context "Catalog" {

        BeforeAll {
            # 1 request
            Wait-LiveRequest
            $Brands = @(Get-KQMBrand -PageSize 2)
        }

        It "Gets a page of brands" {
            $Brands.Count | Should -BeGreaterThan 0 -Because 'the account should have at least one brand'
            $Brands.Count | Should -BeLessOrEqual 2
            $Brands[0].id | Should -BeGreaterThan 0
            $Brands[0].PSObject.Properties.Name | Should -Contain 'name'
        }

        It "Does not store the API key in the debug variable" {
            $Global:Invoke_KQMRequest_Parameters.Headers['apiKey'] | Should -Be '*******'
            $DebugText = $Global:Invoke_KQMRequest_Parameters | ConvertTo-Json -Depth 4
            $DebugText.Contains($env:KQM_API_KEY) | Should -BeFalse
        }

        # 1 request
        It "Gets a brand by id from the pipeline" {
            $Brand = $Brands[0] | Get-KQMBrand

            $Brand.id | Should -Be $Brands[0].id
            $Brand.name | Should -Be $Brands[0].name
        }

        # 1 request
        It "Gets the categories" {
            $Categories = @(Get-KQMCategory)

            $Categories.Count | Should -BeGreaterThan 0
            $Categories[0].id | Should -BeGreaterThan 0
        }

        # 1 request
        It "Accepts a modified after filter" {
            $Future = @(Get-KQMBrand -ModifiedAfter (Get-Date).AddYears(1) -PageSize 5)

            $Future.Count | Should -Be 0
        }

        # 1 request
        It "Throws a 400 error for an item that does not exist" {
            $Failure = try { Get-KQMBrand -Id 2147483647 -WarningAction SilentlyContinue } catch { $_ }

            $Failure.Exception.Message | Should -BeLike 'Invoke-KQMRequest : `[ 400 `]*'
        }

    }

    Context "Paging" {

        BeforeAll {
            # 1 or 2 requests, a list that fits on one page of 100 items is used so that every page can be requested
            $Candidates = [ordered]@{
                'Get-KQMSupplier'   = { Get-KQMSupplier -PageSize 100 }
                'Get-KQMBrand'      = { Get-KQMBrand -PageSize 100 }
            }

            $Selected = $null
            foreach ($Name in $Candidates.Keys) {
                Wait-LiveRequest
                $Items = @(& $Candidates[$Name])
                if ($Items.Count -ge 2 -and $Items.Count -lt 100) { $Selected = @{ Name = $Name; Items = $Items }; break }
            }
        }

        # 2 or 3 requests (pages)
        It "Returns every item with -AllResults when the items span several pages" {
            if (-not $Selected) {
                Set-ItResult -Skipped -Because 'no list with 2 to 99 items was found to test paging with'
                return
            }

            $Expected   = $Selected.Items.Count
            $PageSize   = [int][Math]::Ceiling($Expected / 2)
            $Result     = @(& $Selected.Name -PageSize $PageSize -AllResults)

            $Result.Count | Should -Be $Expected -Because "[ $($Selected.Name) ] items are returned in pages of [ $PageSize ]"
            @($Result.id | Select-Object -Unique).Count | Should -Be $Expected -Because 'paging should not return duplicates'
            @($Result.id | Sort-Object) | Should -Be @($Selected.Items.id | Sort-Object)
        }

    }

    Context "Filters" {

        BeforeAll {
            # 1 request
            Wait-LiveRequest
            $Customers = @(Get-KQMCustomer -PageSize 1)
        }

        # 1 request, skipped instead of listing every contact when there is no customer to scope the request to
        It "Gets the contacts of a customer" {
            if ($Customers.Count -eq 0 -or -not $Customers[0].id) { Set-ItResult -Skipped -Because 'the account has no customers'; return }

            $Contacts = @(Get-KQMContact -CustomerId $Customers[0].id -PageSize 5)

            $Contacts.Count | Should -BeLessOrEqual 5
            foreach ($Contact in $Contacts) { $Contact.customerID | Should -Be $Customers[0].id }
        }

        # 1 request
        It "Gets a customer by id" {
            if ($Customers.Count -eq 0 -or -not $Customers[0].id) { Set-ItResult -Skipped -Because 'the account has no customers'; return }

            (Get-KQMCustomer -Id $Customers[0].id).id | Should -Be $Customers[0].id
        }

    }

}
