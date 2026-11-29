<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: SpecTools.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build scripts that work with the KQM OpenAPI spec

.DESCRIPTION
    Pester tests that verify the build scripts have no syntax errors, use PascalCase parameters, are documented,
    and that the OpenAPI spec in the docs folder matches the endpoints.csv file

    The 'Online' tests download the spec from the KQM API & are excluded by default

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

    $BuildPath      = Join-Path -Path (Get-TestRootPath) -ChildPath 'build'
    $BuildScripts   = @(Get-ChildItem -Path $BuildPath -Filter '*.ps1' -File | Sort-Object -Property Name | ForEach-Object {
        # Pester only exposes the keys of hashtables as variables in -ForEach tests
        @{ Name = $_.Name; FullName = $_.FullName }
    })

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $RootPath   = Get-TestRootPath
    $BuildPath  = Join-Path -Path $RootPath -ChildPath 'build'
    $SpecPath   = Get-TestSpecPath

}

Describe "Testing the build scripts of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public', 'build') {

    Context "[ <Name> ]" -ForEach $BuildScripts {

        BeforeAll {
            $ParseErrors    = $null
            $Tokens         = $null
            $Ast            = [System.Management.Automation.Language.Parser]::ParseFile($FullName, [ref]$Tokens, [ref]$ParseErrors)

            # Some scripts only contain a function, the parameters & help are then part of that function
            $Function       = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] } | Select-Object -First 1
            $ParamBlock     = if ($Ast.ParamBlock) { $Ast.ParamBlock } elseif ($Function) { $Function.Body.ParamBlock }
            $HelpContent    = $Ast.GetHelpContent()
            if (-not $HelpContent.Synopsis -and $Function) { $HelpContent = $Function.GetHelpContent() }

            $Parameters     = if ($ParamBlock) { @($ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath }) } else { @() }
        }

        It "[ <Name> ] has no syntax errors" {
            @($ParseErrors | ForEach-Object { "$($_.Extent.StartLineNumber): $($_.Message)" }) | Should -BeNullOrEmpty
        }

        It "[ <Name> ] only has parameters that start with an uppercase letter" {
            $Bad = @($Parameters | Where-Object { $_ -cnotmatch '^[A-Z]' })
            $Bad | Should -BeNullOrEmpty -Because "[ $($Bad -join ', ') ] should use PascalCase"
        }

        It "[ <Name> ] has a synopsis & a description" {
            $HelpContent.Synopsis | Should -Not -BeNullOrEmpty
            $HelpContent.Description | Should -Not -BeNullOrEmpty
        }

        It "[ <Name> ] documents every parameter" {
            $Missing = @($Parameters | Where-Object { -not ("$($HelpContent.Parameters[$_.ToUpperInvariant()])".Trim()) })
            $Missing | Should -BeNullOrEmpty -Because "[ $($Missing -join ', ') ] should have a description"
        }

    }

    Context "The spec tools" {

        It "Includes the spec & build scripts" {
            foreach ($Name in 'Get-KQMSpec.ps1', 'Compare-KQMSpec.ps1', 'New-PublicFunctions.ps1', 'Invoke-PesterTests.ps1', 'Invoke-ModuleBuild.ps1') {
                Join-Path -Path $BuildPath -ChildPath $Name | Should -Exist
            }
        }

        It "Uses the parameters that Invoke-PesterTests.ps1 passes to the tests" {
            $Ast        = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path -Path $BuildPath -ChildPath 'Invoke-PesterTests.ps1'), [ref]$null, [ref]$null)
            $Parameters = @($Ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })

            foreach ($Name in 'ModuleName', 'Version', 'BuildTarget', 'IncludeTag', 'ExcludeTag', 'Output') { $Parameters | Should -Contain $Name }
        }

    }

}

Describe "Testing the OpenAPI spec of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public', 'build') {

    BeforeAll {
        $EndpointData   = Get-TestEndpointData
        $Spec           = $EndpointData.Spec
        $Operations     = @(foreach ($PathItem in $Spec.paths.PSObject.Properties) {
                            foreach ($Operation in $PathItem.Value.PSObject.Properties | Where-Object { $_.Name -in 'get', 'post', 'put', 'patch', 'delete' }) {
                                "$($Operation.Name.ToUpperInvariant()) $($PathItem.Name)"
                            }
                        })
        $Tracked        = @($EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' } | ForEach-Object { "$($_.Method) $($_.EndpointUri)" })
    }

    It "Exists in the docs folder" {
        $SpecPath | Should -Not -BeNullOrEmpty
        $SpecPath | Should -Exist
        (Split-Path -Path $SpecPath -Parent) | Should -Be (Join-Path -Path $RootPath -ChildPath 'docs')
    }

    It "Is not part of the module" {
        Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath $ModuleName) -Filter '*.json' -Recurse | Should -BeNullOrEmpty
    }

    It "Is a valid OpenAPI document" {
        "$($Spec.openapi)$($Spec.swagger)" | Should -Not -BeNullOrEmpty
        $Spec.info.title | Should -Not -BeNullOrEmpty
        @($Spec.paths.PSObject.Properties).Count | Should -BeGreaterThan 0
    }

    It "Has one row in endpoints.csv for every path & method" {
        $Operations.Count | Should -BeGreaterThan 0
        $Tracked.Count | Should -Be $Operations.Count
    }

    It "Has the same endpoints as endpoints.csv" {
        @($Operations | Sort-Object) | Should -Be @($Tracked | Sort-Object)
    }

}

Describe "Testing the public function generator of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public', 'build') {

    BeforeAll {
        $CsvPath    = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'endpoints.csv'
        $CsvText    = [System.IO.File]::ReadAllText($CsvPath)
        $Pwsh       = Get-Command -Name 'pwsh' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    }

    It "endpoints.csv uses LF line endings" {
        $CsvText.Contains("`r") | Should -BeFalse
    }

    It "endpoints.csv lists the endpoints in ordinal order" {
        $Order  = @('GET', 'POST', 'PUT', 'PATCH', 'DELETE')
        $Keys   = @($CsvText | ConvertFrom-Csv | Where-Object { $_.Category -ne 'Internal' } | ForEach-Object { "$($_.EndpointUri)|$($Order.IndexOf($_.Method))" })
        $Sorted = [string[]]@($Keys)
        [System.Array]::Sort($Sorted, [System.StringComparer]::Ordinal)

        $Keys | Should -Be $Sorted
    }

    It "Archives files that are no longer generated & creates identical output on every run" -Skip:(-not $Pwsh) {
        # A copy of the repository files that the generator reads & writes
        $Copy = Join-Path -Path $TestDrive -ChildPath 'Generator'
        foreach ($Folder in 'build', 'docs') { New-Item -Path (Join-Path -Path $Copy -ChildPath $Folder) -ItemType Directory -Force > $null }
        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath $ModuleName) -Destination $Copy -Recurse
        Copy-Item -Path (Join-Path -Path $BuildPath -ChildPath 'New-PublicFunctions.ps1') -Destination (Join-Path -Path $Copy -ChildPath 'build')
        Copy-Item -Path $SpecPath, $CsvPath -Destination (Join-Path -Path $Copy -ChildPath 'docs')

        $Stale = Join-Path -Path $Copy -ChildPath "$ModuleName/Public/Old/Get-KQMOldThing.ps1"
        New-Item -Path (Split-Path -Path $Stale -Parent) -ItemType Directory -Force > $null
        Set-Content -Path $Stale -Value 'function Get-KQMOldThing {}'

        $Script = Join-Path -Path $Copy -ChildPath 'build/New-PublicFunctions.ps1'
        & $Pwsh.Source -NoProfile -NonInteractive -File $Script *> $null
        $LASTEXITCODE | Should -Be 0

        $Stale | Should -Not -Exist
        @(Get-ChildItem -Path (Join-Path -Path $Copy -ChildPath 'build/Archive') -Filter 'Get-KQMOldThing.ps1' -Recurse).Count | Should -Be 1

        # The generated files are identical to the committed files
        $Hash = {
            param ($Base)
            Get-ChildItem -Path (Join-Path -Path $Base -ChildPath $ModuleName), (Join-Path -Path $Base -ChildPath 'docs/endpoints.csv') -File -Recurse |
                Sort-Object -Property { $_.FullName.Substring($Base.Length) -replace '\\', '/' } -CaseSensitive |
                ForEach-Object { '{0} {1}' -f ($_.FullName.Substring($Base.Length) -replace '\\', '/'), (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash }
        }
        $Generated  = @(& $Hash $Copy)
        $Committed  = @(& $Hash $RootPath)

        $Generated | Should -Be $Committed -Because 'run ./build/New-PublicFunctions.ps1 & keep the generated files'
    }

    It "The generated functions keep the debug variable out of -WhatIf" {
        $PublicFiles = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath "$ModuleName/Public") -Filter '*.ps1' -Recurse)
        $PublicFiles.Count | Should -BeGreaterThan 0
        foreach ($File in $PublicFiles) {
            Get-Content -Path $File.FullName -Raw | Should -Match 'Set-Variable -Name \$ParameterName .*-Confirm:\$false -WhatIf:\$false'
        }
    }

}

Describe "Testing the online spec tools of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Online') {

    BeforeAll {

        $Engine = (Get-Process -Id $PID).Path

        # A copy of the local spec without the brand endpoints & with another version
        $Spec = Get-Content -Path $SpecPath -Raw | ConvertFrom-Json
        $Spec.info.version = 'v0-test'
        $Spec.paths.PSObject.Properties.Remove('/v1/brand')

        $Modified = Join-Path -Path $TestDrive -ChildPath 'KQM-modified.json'
        $Spec | ConvertTo-Json -Depth 100 | Set-Content -Path $Modified -Encoding UTF8

    }

    It "Compare-KQMSpec.ps1 reports a modified local spec as different" {
        $Script = Join-Path -Path $BuildPath -ChildPath 'Compare-KQMSpec.ps1'
        $Output = & $Engine -NoProfile -NonInteractive -Command "& '$Script' -LocalPath '$Modified' -WarningAction SilentlyContinue | ConvertTo-Json -Depth 4 -Compress" 2>$null
        $Result = ($Output | Where-Object { $_ -like '{*' }) | ConvertFrom-Json

        $Result.IsDifferent | Should -BeTrue
        $Result.LocalVersion | Should -Be 'v0-test'
        @($Result.Added | Where-Object { $_ -like 'paths./v1/brand*' }).Count | Should -BeGreaterThan 0
        @($Result.Changed) | Should -Contain 'info.version'
    }

    It "Compare-KQMSpec.ps1 exits with 1 for a modified local spec with -FailOnDifference" {
        $Script = Join-Path -Path $BuildPath -ChildPath 'Compare-KQMSpec.ps1'

        & $Engine -NoProfile -NonInteractive -File $Script -LocalPath $Modified -FailOnDifference -WarningAction SilentlyContinue *> $null

        $LASTEXITCODE | Should -Be 1
    }

    It "Get-KQMSpec.ps1 reads the online spec & does not save it with -WhatIf" {
        $Script = Join-Path -Path $BuildPath -ChildPath 'Get-KQMSpec.ps1'
        $Output = & $Engine -NoProfile -NonInteractive -Command "& '$Script' -OutputPath '$TestDrive' -WhatIf | ConvertTo-Json -Depth 4 -Compress" 2>$null
        $Result = ($Output | Where-Object { $_ -like '{*' }) | ConvertFrom-Json

        $Result.Product | Should -Be 'KQM'
        $Result.Operations | Should -BeGreaterThan 0
        Get-ChildItem -Path $TestDrive -Filter 'KQM-v*.json' | Should -BeNullOrEmpty
    }

}
