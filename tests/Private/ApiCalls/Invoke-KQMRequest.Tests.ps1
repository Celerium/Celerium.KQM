<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-KQMRequest.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Invoke-KQMRequest function

.DESCRIPTION
    Pester tests for the Invoke-KQMRequest function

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

    $TestApiKey = 'test-key-123'
    Add-KQMBaseURI -BaseUri 'https://example.test'
    Add-KQMAPIKey -ApiKey $TestApiKey

    Mock Start-Sleep -ModuleName $ModuleName { }

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {

    Context "[ $CommandName ] request building" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[{"id":1},{"id":2}]' }
        }

        It "Exposes every method" {
            $Attribute = (Get-Command -Name Invoke-KQMRequest).Parameters['Method'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
            $Attribute.ValidValues | Should -Be @('GET', 'POST', 'PUT', 'PATCH', 'DELETE')
        }

        It "Does not expose the parameters of the template module" {
            $Parameters = (Get-Command -Name Invoke-KQMRequest).Parameters.Keys
            foreach ($Name in 'Raw', 'MultiValueParameter', 'Destructive') { $Parameters | Should -Not -Contain $Name }
        }

        It "Throws when the API key is not set" {
            Remove-KQMAPIKey
            try     { { Invoke-KQMRequest -ResourceUri '/v1/brand' } | Should -Throw '*Add-KQMAPIKey*' }
            finally { Add-KQMAPIKey -ApiKey $TestApiKey }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Throws when the base uri is not set" {
            Remove-KQMBaseURI
            try     { { Invoke-KQMRequest -ResourceUri '/v1/brand' } | Should -Throw '*Add-KQMBaseURI*' }
            finally { Add-KQMBaseURI -BaseUri 'https://example.test' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Sends a GET request by default with the sorted query string" {
            Invoke-KQMRequest -ResourceUri '/v1/contact' -UriFilter @{ pageSize = 5; customerID = 12; page = 2 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri.AbsoluteUri -eq 'https://example.test/v1/contact?customerID=12&page=2&pageSize=5'
            }
        }

        It "Does not add a question mark without a query string" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand' }
        }

        It "Sends the apiKey header, not an Authorization header" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['apiKey'] -eq 'test-key-123' -and $Headers['Accept'] -eq 'application/json' -and -not $Headers.ContainsKey('Authorization')
            }
        }

        It "Sends the module user agent" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UserAgent -like 'Celerium.KQM/*' }
        }

        It "Adds a missing leading slash to the resource uri" {
            Invoke-KQMRequest -ResourceUri 'v1/brand' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand' }
        }

        It "Sends additional headers but never overwrites the apiKey header" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' -Headers @{ 'X-Custom' = 'yes'; 'apiKey' = 'bad' } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['X-Custom'] -eq 'yes' -and $Headers['apiKey'] -eq 'test-key-123'
            }
        }

        It "Does not change the headers of the caller" {
            $Custom = @{ 'X-Custom' = 'yes' }
            Invoke-KQMRequest -ResourceUri '/v1/brand' -Headers $Custom > $null
            $Custom.Count | Should -Be 1
        }

        It "Does not send a body without the Data parameter" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $Body }
        }

        It "Sends the Data parameter as a JSON body" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' -Data @{ a = 1 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Body -eq '{"a":1}' -and $ContentType -like 'application/json*'
            }
        }

        It "Sends a JSON string body as is" {
            Invoke-KQMRequest -Method PUT -ResourceUri '/v1/brand' -Data '{"x":[1,2]}' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Body -eq '{"x":[1,2]}' }
        }

        It "Does not store the API key in the debug variable" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ page = 1 } > $null

            $Global:Invoke_KQMRequest_Parameters.Headers['apiKey'] | Should -Be '*******'
            $Global:Invoke_KQMRequest_Parameters.Uri | Should -Be 'https://example.test/v1/brand?page=1'
            ($Global:Invoke_KQMRequest_Parameters | ConvertTo-Json -Depth 4) | Should -Not -Match $TestApiKey
        }

        It "Does not change the API key when the debug variable is created" {
            Invoke-KQMRequest -ResourceUri '/v1/brand' > $null
            Get-KQMAPIKey -AsPlainText | Should -Be $TestApiKey
        }

    }

    Context "[ $CommandName ] write requests" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '{"affected":1}' }
        }

        It "Sends the [ <_> ] method with the body & query string" -ForEach 'POST', 'PUT', 'PATCH', 'DELETE' {
            $Verb = $_
            Invoke-KQMRequest -Method $Verb -ResourceUri '/v1/example' -UriFilter @{ page = 1 } -Data @{ a = 1 } > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $Verb -and $Uri.AbsoluteUri -eq 'https://example.test/v1/example?page=1' -and $Body -eq '{"a":1}'
            }
        }

        It "Never retries a [ <Status> ] response for a write request" -ForEach @(
            @{ Status = 429 }, @{ Status = 503 }
        ) {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode $Status -Message 'failure') }

            $Failure = try { Invoke-KQMRequest -Method POST -ResourceUri '/v1/example' -WarningAction SilentlyContinue } catch { $_ }

            $Failure.Exception.Message | Should -BeLike ('Invoke-KQMRequest : `[ ' + $Status + ' `]*')
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Never retries a request without a status code for a write request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'connection lost' }
            { Invoke-KQMRequest -Method DELETE -ResourceUri '/v1/example' -WarningAction SilentlyContinue } | Should -Throw
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Ignores -AllResults for a write request" {
            Invoke-KQMRequest -Method POST -ResourceUri '/v1/example' -AllResults > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/example' }
        }

    }

    Context "[ $CommandName ] response handling" {

        It "Returns every item of a JSON array" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[{"id":1,"name":"a"},{"id":2,"name":"b"}]' }

            $Result = @(Invoke-KQMRequest -ResourceUri '/v1/brand')
            $Result.Count | Should -Be 2
            $Result[0].id | Should -Be 1
            $Result[1].name | Should -Be 'b'
        }

        It "Returns nothing for an empty JSON array" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[]' }

            @(Invoke-KQMRequest -ResourceUri '/v1/brand' | Where-Object { $null -ne $_ }).Count | Should -Be 0
        }

        It "Returns a JSON object" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '{"id":7,"name":"seven","active":true}' }

            $Result = Invoke-KQMRequest -ResourceUri '/v1/brand/7'
            $Result.id | Should -Be 7
            $Result.name | Should -Be 'seven'
            $Result.active | Should -BeTrue
        }

        It "Returns nothing for an empty response body" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '' -StatusCode 204 }

            Invoke-KQMRequest -ResourceUri '/v1/brand/7' | Should -BeNullOrEmpty
        }

        It "Parses JSON that is not sent with a JSON content type" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '{"id":9}' -ContentType 'text/plain' }

            (Invoke-KQMRequest -ResourceUri '/v1/brand/9').id | Should -Be 9
        }

        It "Returns text responses as a string" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body 'plain text' -ContentType 'text/plain' }

            $Result = Invoke-KQMRequest -ResourceUri '/v1/brand'
            $Result | Should -BeOfType [string]
            $Result | Should -Be 'plain text'
        }

        It "Decodes non ASCII characters as UTF-8" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body ('{"name":"Caf' + [char]0x00E9 + '"}') }

            (Invoke-KQMRequest -ResourceUri '/v1/brand/1').name | Should -Be ('Caf' + [char]0x00E9)
        }

    }

    Context "[ $CommandName ] pagination" {

        BeforeEach {
            # The pages are selected by the page query parameter, a page size of 2 is used by most tests
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[{"id":1},{"id":2}]' }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.AbsoluteUri -match '[?&]page=2(&|$)' } { New-FakeWebResponse -Body '[{"id":3},{"id":4}]' }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.AbsoluteUri -match '[?&]page=3(&|$)' } { New-FakeWebResponse -Body '[{"id":5}]' }
        }

        It "Returns only the requested page without -AllResults" {
            @(Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 2 }).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?pageSize=2' }
        }

        It "Requests every page with -AllResults until a page is not full" {
            $Result = @(Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 2 } -AllResults)

            $Result.Count | Should -Be 5
            ($Result.id -join ',') | Should -Be '1,2,3,4,5'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?page=1&pageSize=2' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?page=3&pageSize=2' }
        }

        It "Requests one more page when the last page is full & stops at the empty page" {
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.AbsoluteUri -match '[?&]page=3(&|$)' } { New-FakeWebResponse -Body '[]' }

            $Result = @(Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 2 } -AllResults)

            $Result.Count | Should -Be 4
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Makes a single request when the first page is not full" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[{"id":1}]' }

            @(Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 2 } -AllResults).Count | Should -Be 1
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Returns nothing when the first page is empty" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[]' }

            @(Invoke-KQMRequest -ResourceUri '/v1/brand' -AllResults).Count | Should -Be 0
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Uses a page size of 100 by default" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[]' }

            Invoke-KQMRequest -ResourceUri '/v1/brand' -AllResults > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?page=1&pageSize=100' }
        }

        It "Caps the page size at 100" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[]' }

            Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 500 } -AllResults > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -match 'pageSize=100' }
        }

        It "Starts at the page of the filter & keeps the other filters on every page" {
            $Result = @(Invoke-KQMRequest -ResourceUri '/v1/contact' -UriFilter @{ page = 3; pageSize = 2; customerID = 9 } -AllResults)

            $Result.Count | Should -Be 1
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -eq 'https://example.test/v1/contact?customerID=9&page=3&pageSize=2' }
        }

        It "Does not change the filter of the caller" {
            $Filter = @{ pageSize = 2 }
            Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter $Filter -AllResults > $null
            $Filter.Count | Should -Be 1
            $Filter.Keys | Should -Not -Contain 'page'
        }

    }

    Context "[ $CommandName ] error handling" {

        It "Does not retry a [ <Status> ] response & uses a clear message" -ForEach @(
            @{ Status = 400; Message = 'Invoke-KQMRequest : `[ 400 `] Bad request*' }
            @{ Status = 401; Message = 'Invoke-KQMRequest : `[ 401 `] Unauthorized*' }
            @{ Status = 404; Message = 'Invoke-KQMRequest : `[ 404 `] URI not found*' }
            @{ Status = 403; Message = 'Invoke-KQMRequest : `[ 403 `] *' }
            @{ Status = 500; Message = 'Invoke-KQMRequest : `[ 500 `] *' }
        ) {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode $Status -Message 'failure') }

            $Failure = try { Invoke-KQMRequest -ResourceUri '/v1/brand/1' -WarningAction SilentlyContinue } catch { $_ }

            $Failure.Exception.Message | Should -BeLike $Message
            $Failure.Exception.Message | Should -BeLike '* - `[ /v1/brand/1 `]'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not leak the API key in the error message" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode 401 -Message 'failure') }

            $Failure = try { Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue } catch { $_ }
            $Failure.Exception.Message | Should -Not -Match $TestApiKey
        }

        It "Uses the API error detail in the message of an unknown status" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Record = [System.Management.Automation.ErrorRecord]::new((New-FakeHttpException -StatusCode 422 -Message 'failure'), 'ApiError', [System.Management.Automation.ErrorCategory]::InvalidOperation, $null)
                $Record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('{"message":"pageSize is not valid"}')
                throw $Record
            }

            $Failure = try { Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue } catch { $_ }
            $Failure.Exception.Message | Should -BeLike '*`[ 422 `] *pageSize is not valid*'
        }

        It "Retries a [ <Status> ] response & then succeeds" -ForEach @(
            @{ Status = 429 }, @{ Status = 502 }, @{ Status = 503 }, @{ Status = 504 }
        ) {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -lt 3) { throw (New-FakeHttpException -StatusCode $Status -Message 'unavailable') }
                New-FakeWebResponse -Body '{"ok":true}'
            }

            (Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue).ok | Should -BeTrue
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Retries a request without a status code" {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -lt 2) { throw 'The connection was closed unexpectedly' }
                New-FakeWebResponse -Body '{"ok":true}'
            }

            (Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue).ok | Should -BeTrue
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Honors the Retry-After header when rate limited" {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -lt 2) { throw (New-FakeHttpException -StatusCode 429 -Message 'rate limited' -Headers @{ 'Retry-After' = '7' }) }
                New-FakeWebResponse -Body '{"ok":true}'
            }

            (Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue).ok | Should -BeTrue
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
        }

        It "Never waits longer than 120 seconds for a Retry-After header" {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -lt 2) { throw (New-FakeHttpException -StatusCode 429 -Message 'rate limited' -Headers @{ 'Retry-After' = '3600' }) }
                New-FakeWebResponse -Body '{"ok":true}'
            }

            Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue > $null
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -eq 120 }
        }

        It "Waits with an increasing backoff without a Retry-After header" {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -lt 2) { throw (New-FakeHttpException -StatusCode 503 -Message 'unavailable') }
                New-FakeWebResponse -Body '{"ok":true}'
            }

            Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue > $null
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -ge 4 -and $Seconds -le 60 }
        }

        It "Stops after the maximum number of attempts" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode 429 -Message 'rate limited' -Headers @{ 'Retry-After' = '1' }) }

            { Invoke-KQMRequest -ResourceUri '/v1/brand' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 6 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 5 -Exactly
        }

        It "Retries every page of -AllResults on its own" {
            $State = @{ Calls = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $State.Calls++
                if ($State.Calls -eq 2) { throw (New-FakeHttpException -StatusCode 503 -Message 'unavailable') }
                if ($Uri.AbsoluteUri -match '[?&]page=2(&|$)') { return (New-FakeWebResponse -Body '[{"id":3}]') }
                New-FakeWebResponse -Body '[{"id":1},{"id":2}]'
            }

            $Result = @(Invoke-KQMRequest -ResourceUri '/v1/brand' -UriFilter @{ pageSize = 2 } -AllResults -WarningAction SilentlyContinue)
            $Result.Count | Should -Be 3
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

    }

}
