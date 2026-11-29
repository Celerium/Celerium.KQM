<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for every generated public function

.DESCRIPTION
    Pester tests that verify every endpoint in the endpoints.csv file has a public function
    and that each function calls the expected endpoint with the expected method & query parameters

    The query parameters of every endpoint are read from the OpenAPI spec in the docs folder

    Invoke-KQMRequest is mocked in the function tests, & Invoke-WebRequest is mocked to throw
    or to return a fake response, so no real API calls are ever made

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

    $EndpointData   = Get-TestEndpointData
    $Functions      = $EndpointData.Functions

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $RootPath       = Get-TestRootPath
    $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData   = Get-TestEndpointData

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] endpoint tracking of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    Context "[ endpoints.csv ] tracking" {

        It "Has a function for every endpoint" {
            $EndpointData.NotImplemented.Count | Should -Be 0
            $EndpointData.Implemented.Count | Should -BeGreaterThan 0
        }

        It "Only tracks endpoints that exist in the OpenAPI spec" {
            $Missing = @($EndpointData.Implemented | Where-Object { -not $_.InSpec } | ForEach-Object { "$($_.HttpMethod) $($_.EndpointUri)" })
            $Missing | Should -BeNullOrEmpty
        }

        It "Tracks every endpoint only once" {
            $Duplicates = @($EndpointData.Implemented | Group-Object -Property { "$($_.HttpMethod) $($_.EndpointUri)" } | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
            $Duplicates | Should -BeNullOrEmpty
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            foreach ($Function in ($EndpointData.Implemented.FunctionName | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Exports every Internal function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            $EndpointData.Internal.Count | Should -BeGreaterThan 0
            foreach ($Function in $EndpointData.Internal.Function) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            $Tracked = $EndpointData.Implemented.FunctionName
            $Other = (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked }
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Uses Get- for GET, New- for POST, Set- for PUT\PATCH, & Remove- for DELETE" {
            $Bad = @($EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function -and -not (
                ($_.Method -eq 'GET'                    -and $_.Function -like 'Get-KQM*') -or
                ($_.Method -eq 'POST'                   -and $_.Function -like 'New-KQM*') -or
                ($_.Method -in 'PUT', 'PATCH'           -and $_.Function -like 'Set-KQM*') -or
                ($_.Method -eq 'DELETE'                 -and $_.Function -like 'Remove-KQM*')
            ) } | ForEach-Object { "$($_.Method) $($_.EndpointUri) = $($_.Function)" })
            $Bad | Should -BeNullOrEmpty
        }

        It "Uses the same verb for every endpoint of a function" {
            $Bad = @($EndpointData.Implemented | Group-Object -Property { $_.FunctionName } | Where-Object { @($_.Group | ForEach-Object { $_.HttpMethod } | Select-Object -Unique).Count -gt 1 } | ForEach-Object { $_.Name })
            $Bad | Should -BeNullOrEmpty
        }

        It "Marks only the write endpoints as write" {
            $Bad = @($EndpointData.Implemented | Where-Object { $_.IsWrite -ne ($_.HttpMethod -ne 'GET') } | ForEach-Object { $_.FunctionName })
            $Bad | Should -BeNullOrEmpty
        }

        It "Stores every public function in the folder of its category" {
            $Files = @(Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath $ModuleName) -ChildPath 'Public') -Filter '*.ps1' -Recurse)
            $Files.Count | Should -Be @($EndpointData.Functions).Count
            foreach ($Function in $EndpointData.Functions) {
                $File = $Files | Where-Object { $_.BaseName -eq $Function.FunctionName }
                $File | Should -Not -BeNullOrEmpty -Because "[ $($Function.FunctionName) ] should have its own file"
                $File.Directory.Name | Should -Be $Function.Category
            }
        }

    }

}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    BeforeAll {
        Mock Invoke-KQMRequest -ModuleName $ModuleName { }
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    Context "[ <FunctionName> ] <HttpMethod>" -ForEach $Functions {

        BeforeAll {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Common     = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
            $ListSet    = $Command.ParameterSets | Where-Object { $_.Name -eq 'List' } | Select-Object -First 1
            if (-not $ListSet) { $ListSet = $Command.ParameterSets | Select-Object -First 1 }
            $ListNames  = @($ListSet.Parameters | Where-Object { $_.Name -notin $Common -and -not ($HasById -and $_.Name -eq 'Id') } | ForEach-Object { $_.Name })
        }

        It "[ <FunctionName> ] is an exported advanced function" {
            $Command | Should -Not -BeNullOrEmpty
            $Command.CommandType | Should -Be 'Function'
            $Command.CmdletBinding | Should -BeTrue
        }

        It "[ <FunctionName> ] uses the verb of the HTTP method" {
            $Expected = switch ($HttpMethod) { 'GET' { 'Get' } 'POST' { 'New' } 'PUT' { 'Set' } 'PATCH' { 'Set' } 'DELETE' { 'Remove' } }
            $Command.Verb | Should -Be $Expected
            $Command.Noun | Should -Match '^KQM'
        }

        It "[ <FunctionName> ] has the List & ById parameter sets of its endpoints" {
            if ($HasList -and $HasById) {
                @($Command.ParameterSets.Name) | Should -Contain 'List'
                @($Command.ParameterSets.Name) | Should -Contain 'ById'
                $Command.DefaultParameterSet | Should -Be 'List'
            }
            elseif ($HasById) { @($Command.ParameterSets.Name) | Should -Contain 'ById' }
            else { @($Command.ParameterSets.Name) | Should -Not -Contain 'ById' }
        }

        It "[ <FunctionName> ] has exactly the query parameters of the endpoint in the List parameter set" -Skip:(-not $HasList) {
            $Expected = @($QueryParameters | ForEach-Object { $_.ApiName.ToLowerInvariant() })
            if ($IsPaged) { $Expected += 'allresults' }

            @($ListNames | ForEach-Object { $_.ToLowerInvariant() } | Sort-Object) | Should -Be @($Expected | Sort-Object)
        }

        It "[ <FunctionName> ] has the mandatory Id parameter in the ById parameter set" -Skip:(-not $HasById) {
            $Parameter  = $Command.Parameters['Id']
            $Attribute  = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'ById' }

            $Parameter.ParameterType | Should -Be ([int])
            $Attribute.Mandatory | Should -BeTrue
            $Attribute.Position | Should -Be 0
            $Attribute.ValueFromPipelineByPropertyName | Should -BeTrue
            $Attribute.ValueFromPipeline | Should -BeFalse

            $ByIdSet = $Command.ParameterSets | Where-Object { $_.Name -eq 'ById' }
            @($ByIdSet.Parameters | Where-Object { $_.Name -notin $Common } | ForEach-Object { $_.Name }) | Should -Be @('Id')
        }

        It "[ <FunctionName> ] only has parameters that start with an uppercase letter" {
            $Bad = @($Command.Parameters.Keys | Where-Object { $_ -cnotmatch '^[A-Z]' })
            $Bad | Should -BeNullOrEmpty
        }

        It "[ <FunctionName> ] lists the endpoint without parameters" -Skip:(-not $HasList) {
            & $FunctionName > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -ceq $HttpMethod -and $ResourceUri -ceq $ListUri -and $UriFilter.Count -eq 0 -and -not $AllResults
            }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "[ <FunctionName> ] sends the [ <ApiName> ] query parameter with that name" -ForEach $QueryParameters -AllowNullOrEmptyForEach {
            $ParamName = @($Command.Parameters.Keys | Where-Object { $_ -ieq $ApiName })
            $ParamName.Count | Should -Be 1 -Because "[ $ApiName ] should be a parameter"

            $Value = switch ($ApiFormat) {
                'date-time' { [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc) }
                default     { if ($ApiType -eq 'integer') { 7 } else { 'abc def' } }
            }

            $Parameters = @{ $ParamName[0] = $Value }
            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -ceq $HttpMethod -and $ResourceUri -ceq $ListUri -and
                $UriFilter.Count -eq 1 -and @($UriFilter.Keys) -ccontains $ApiName -and $UriFilter[$ApiName] -eq $Value
            }
        }

        It "[ <FunctionName> ] sends every query parameter together" -Skip:(-not $HasList -or $QueryParameters.Count -eq 0) {
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName 'List' -All
            $Parameters.Count | Should -Be $QueryParameters.Count

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $UriFilter.Count -eq $QueryParameters.Count -and $AllResults -eq $false
            }
        }

        It "[ <FunctionName> ] passes -AllResults to the request" -Skip:(-not $IsPaged) {
            & $FunctionName -AllResults -PageSize 10 > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $AllResults -eq $true -and $ResourceUri -ceq $ListUri -and $UriFilter.Count -eq 1 -and $UriFilter['pageSize'] -eq 10
            }
        }

        It "[ <FunctionName> ] does not have -AllResults when the endpoint is not paged" -Skip:($IsPaged) {
            $Command.Parameters.Keys | Should -Not -Contain 'AllResults'
        }

        It "[ <FunctionName> ] gets an item by id" -Skip:(-not $HasById) {
            $ExpectedUri = $ByIdUri -replace '\{id\}', '123'

            & $FunctionName -Id 123 > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -ceq $HttpMethod -and $ResourceUri -ceq $ExpectedUri -and $UriFilter.Count -eq 0 -and -not $AllResults
            }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "[ <FunctionName> ] gets an item by id with the first positional parameter" -Skip:(-not $HasById) {
            $ExpectedUri = $ByIdUri -replace '\{id\}', '77'

            & $FunctionName 77 > $null

            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq $ExpectedUri }
        }

        It "[ <FunctionName> ] only puts a number in the path of the id" -Skip:(-not $HasById) {
            { & $FunctionName -Id 'a/b c' } | Should -Throw
            { & $FunctionName -Id '../../x' } | Should -Throw

            & $FunctionName -Id 2147483647 > $null
            $ExpectedUri = $ByIdUri -replace '\{id\}', '2147483647'
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq $ExpectedUri }
        }

        It "[ <FunctionName> ] accepts the id from the pipeline by property name" -Skip:(-not $HasById) {
            $Objects = @([PSCustomObject]@{ Id = 41; Name = 'first' }, [PSCustomObject]@{ id = 42; Other = 'second' })

            $Objects | & $FunctionName > $null

            $FirstUri   = $ByIdUri -replace '\{id\}', '41'
            $SecondUri  = $ByIdUri -replace '\{id\}', '42'
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 2 -Exactly -ParameterFilter { $UriFilter.Count -eq 0 }
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq $FirstUri }
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq $SecondUri }
        }

        It "[ <FunctionName> ] does not allow the List parameters to be used with an id" -Skip:(-not ($HasList -and $HasById -and $ListNames.Count -gt 0)) {
            foreach ($Name in $ListNames) {
                $Value      = if ($Name -eq 'AllResults') { [switch]$true } else { Get-TestParameterValue -Parameter $Command.Parameters[$Name] }
                $Parameters = @{ Id = 1; $Name = $Value }

                { & $FunctionName @Parameters } | Should -Throw -Because "[ -Id ] cannot be used with [ -$Name ]"
            }
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "[ <FunctionName> ] stores the request parameters in a debug variable" {
            $Parameters = if ($HasList) { @{} } else { @{ Id = 5 } }

            # The variable is named after the name that the function is invoked with, which is not the name when the call operator is used
            & ([scriptblock]::Create("$FunctionName @Parameters")) > $null

            $Variable = Get-Variable -Name (($FunctionName -replace '-', '_') + '_Parameters') -Scope Global -ErrorAction SilentlyContinue
            $Variable | Should -Not -BeNullOrEmpty
            $Variable.Value.Method | Should -BeExactly $HttpMethod
            $Variable.Value.ResourceUri | Should -Match '^/v1/'
        }

        It "[ <FunctionName> ] does not ask for confirmation when it only reads data" -Skip:($HttpMethod -ne 'GET') {
            $Binding = $Command.ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
            $Binding.SupportsShouldProcess | Should -BeFalse
            $Command.Parameters.Keys | Should -Not -Contain 'WhatIf'
            $Command.Parameters.Keys | Should -Not -Contain 'Confirm'
        }

    }

    Context "[ $ModuleName ] write function wiring" {

        BeforeAll {
            $WriteNames = @($EndpointData.Functions | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName })
            $ReadNames  = @($EndpointData.Functions | Where-Object { -not $_.IsWrite } | ForEach-Object { $_.FunctionName })
        }

        It "Only the write functions have the New-, Set-, or Remove- verb" {
            $PublicFunctions = @($EndpointData.Functions | ForEach-Object { $_.FunctionName })
            $WithWriteVerb   = @($PublicFunctions | Where-Object { $_ -match '^(New|Set|Remove)-' })

            @($WithWriteVerb | Sort-Object) | Should -Be @($WriteNames | Sort-Object)
        }

        It "Every write function asks for confirmation (SupportsShouldProcess & ConfirmImpact High)" {
            $Bad = foreach ($Name in $WriteNames) {
                $Binding = (Get-Command -Name $Name -Module $ModuleName).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
                if (-not $Binding.SupportsShouldProcess -or $Binding.ConfirmImpact -ne 'High') { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every write function uses ShouldProcess before it sends a request" {
            $Bad = foreach ($Name in $WriteNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                $Should = $Definition.IndexOf('$PSCmdlet.ShouldProcess(')
                $Send   = $Definition.IndexOf('Invoke-KQMRequest @InvokeParams')
                if ($Should -lt 0 -or $Send -lt $Should) { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every write function does not send anything with -WhatIf" {
            foreach ($Name in $WriteNames) {
                $Command    = Get-Command -Name $Name -Module $ModuleName
                $Parameters = Get-TestParameterSet -Command $Command

                & $Name @Parameters -WhatIf *> $null
            }
            Should -Invoke Invoke-KQMRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Every read function only sends GET requests" {
            $Bad = foreach ($Name in $ReadNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                if ($Definition -notmatch "Method\s*=\s*'GET'" -or $Definition -match "ShouldProcess") { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every function sends the HTTP method of its endpoint" {
            $Bad = foreach ($Function in $EndpointData.Functions) {
                $Definition = (Get-Command -Name $Function.FunctionName -Module $ModuleName).Definition
                $Methods    = @([regex]::Matches($Definition, "Method\s*=\s*'(\w+)'") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
                if ($Methods.Count -ne 1 -or $Methods[0] -ne $Function.HttpMethod) { $Function.FunctionName }
            }
            $Bad | Should -BeNullOrEmpty
        }

    }

}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] without mocking Invoke-KQMRequest with [ $PesterTestName ]" -Tag @('public') {

    BeforeAll {
        Add-KQMBaseURI -BaseUri 'https://example.test'
        Add-KQMAPIKey -ApiKey 'test-key-123'

        Mock Start-Sleep -ModuleName $ModuleName { }

        # Safety net so that a test without its own mock can never make a real request
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    Context "[ $ModuleName ] end to end" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '{"id":12,"name":"brand"}' }
        }

        It "Sends the query parameters with the API names, sorted, & dates in UTC" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)

            Get-KQMBrand -PageSize 2 -Page 3 -ModifiedAfter $Date > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and
                $Uri.AbsoluteUri -eq 'https://example.test/v1/brand?modifiedAfter=2025-01-02T03%3A04%3A05.000Z&page=3&pageSize=2' -and
                $Headers['apiKey'] -eq 'test-key-123'
            }
        }

        It "Sends a filter with the API case of its name" {
            Get-KQMContact -CustomerId 5 > $null
            Get-KQMProductImage -ProductId 6 > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/contact?customerID=5' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/productimage?productID=6' }
        }

        It "Url encodes a string filter" {
            Get-KQMProduct -ManufacturerPartNumber 'A/B C&D' > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/product?manufacturerPartNumber=A%2FB%20C%26D' }
        }

        It "Gets an item by id" {
            $Result = Get-KQMBrand -Id 12

            $Result.id | Should -Be 12
            $Result.name | Should -Be 'brand'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/brand/12' }
        }

        It "Gets every item that is piped in by id" {
            1, 2 | ForEach-Object { [PSCustomObject]@{ id = $_ } } | Get-KQMBrand > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/brand/1' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.AbsoluteUri -ceq 'https://example.test/v1/brand/2' }
        }

        It "Returns every page with -AllResults" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Body '[{"id":1},{"id":2}]' }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.AbsoluteUri -match '[?&]page=2(&|$)' } { New-FakeWebResponse -Body '[{"id":3}]' }

            $Result = @(Get-KQMBrand -AllResults -PageSize 2)

            $Result.Count | Should -Be 3
            ($Result.id -join ',') | Should -Be '1,2,3'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Throws a clear error when the item does not exist" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-FakeHttpException -StatusCode 404) }

            $Failure = try { Get-KQMBrand -Id 999999 -WarningAction SilentlyContinue } catch { $_ }

            $Failure.Exception.Message | Should -BeLike 'Invoke-KQMRequest : `[ 404 `]*'
        }

    }

}

Describe "Testing that nothing in the repository sends a write request automatically with [ $PesterTestName ]" -Tag @('public', 'writeSafety') {

    BeforeAll {

        $WriteFunctions = @($EndpointData.Functions | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName })

        $Scripts = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'examples') -Filter '*.ps1' -File) +
                   @(Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'tests') -ChildPath 'Live') -Filter '*.ps1' -File)

        $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include '*.ps1', '*.psm1' -Recurse)

    }

    It "The example scripts & the live tests exist" {
        $Scripts.Count | Should -BeGreaterThan 2
    }

    It "The example scripts & the live tests do not call a write function" {
        $Calls = foreach ($Script in $Scripts) {
            Get-TestScriptCommand -Path $Script.FullName | Where-Object { $_ -in $WriteFunctions -or $_ -match '^(New|Remove)-KQM' -or $_ -match '^Set-KQM(?!APIKey$|BaseURI$)' }
        }
        $Calls | Should -BeNullOrEmpty
    }

    It "The example scripts & the live tests do not send a request that is not a GET request" {
        $Calls = foreach ($Script in $Scripts) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Script.FullName, [ref]$null, [ref]$null)
            $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -eq 'Invoke-KQMRequest' -and $Node.Extent.Text -match "-Method\s+['""]?(POST|PUT|PATCH|DELETE)" }, $true) | ForEach-Object { $_.Extent.Text }
        }
        $Calls | Should -BeNullOrEmpty
    }

    It "Only the request & test functions call the web cmdlets" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Calls = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'Invoke-WebRequest', 'Invoke-RestMethod', 'Invoke-Expression', 'iex' }, $true)
            if ($Calls) { $File.Name }
        }

        if ($BuildTarget -eq 'built') { @($Callers) | Should -Be @("$ModuleName.psm1") }
        else { @($Callers | Sort-Object) | Should -Be @('Invoke-KQMRequest.ps1', 'Test-KQMAPIKey.ps1') }
    }

    It "The only functions that call the web cmdlets are Invoke-KQMRequest & Test-KQMAPIKey" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Functions = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
            foreach ($Function in $Functions) {
                $Calls = $Function.Body.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'Invoke-WebRequest', 'Invoke-RestMethod' }, $true)
                if ($Calls) { $Function.Name }
            }
        }

        @($Callers | Sort-Object) | Should -Be @('Invoke-KQMRequest', 'Test-KQMAPIKey')
    }

    It "The only function that sends a request that is not a GET request is Invoke-KQMRequest" {
        $Hits = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Hashtables = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.HashtableAst] }, $true)
            foreach ($Hashtable in $Hashtables) {
                foreach ($Pair in $Hashtable.KeyValuePairs) {
                    if ($Pair.Item1.Extent.Text.Trim('"', "'") -eq 'Method') {
                        $Value = $Pair.Item2.Extent.Text.Trim().Trim('"', "'")
                        if ($Value -notin 'GET', 'POST', 'PUT', 'PATCH', 'DELETE', '$Method') { "$($File.Name)=$Value" }
                    }
                }
            }
        }
        $Hits | Should -BeNullOrEmpty
    }

}
