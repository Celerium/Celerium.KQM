<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Celerium.KQM.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Celerium.KQM module manifest file

.DESCRIPTION
    Pester tests for the Celerium.KQM module manifest file & the module import

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.KQM

.PARAMETER Version
    The version of the local module to import

    If the 'BuildTarget' is set to 'built' this parameter is also used to find the built module

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\Celerium.KQM.Tests.ps1

    Runs the tests against the manifest file

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

#Region     [ Parameters ]

#Available in Discovery & Run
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

#EndRegion  [ Parameters ]

#Region     [ Prerequisites ]

#Available in Describe and Context but NOT It
#Can be used in [ It ] with [ -TestCases @{ VariableName = $VariableName } ]
BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
}

#Available inside It but NOT Describe or Context
BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $RootPath       = Get-TestRootPath
    $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $SourcePath     = Join-Path -Path $RootPath -ChildPath $ModuleName

    $ModulePsd1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
    $ModulePsm1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psm1"

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $Module         = Get-Module -Name $ModuleName | Select-Object * -ExcludeProperty Definition
    $Manifest       = Import-PowerShellDataFile -Path $ModulePsd1
    $ModuleFiles    = @(Get-ChildItem -Path $ModulePath -File -Recurse)

    # Every function in the source folders is expected to be exposed when the module is imported
    $SourceFiles        = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Private'), (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -Recurse)
    $SourceFunctions    = @(foreach ($File in $SourceFiles) {
                            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
                            $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] } | ForEach-Object { $_.Name }
                        })

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

#EndRegion  [ Prerequisites ]

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('manifest') {

    Context "[ $ModuleName.psd1 ] general manifest data" {

        It "Manifest [ RootModule ] has valid data" {
            $Module.RootModule | Should -Be 'Celerium.KQM.psm1'
        }

        It "Manifest [ ModuleVersion ] has valid data" {
            switch ($BuildTarget) {
                'built'     { $Module.Version | Should -Be ([version]$Version) }
                'notBuilt'  { $Module.Version | Should -BeGreaterOrEqual ([version]'1.0.0') }
            }
        }

        It "Manifest [ GUID ] has valid data" {
            $Module.GUID | Should -Be 'c12789c3-8d8a-4e40-a1f1-7ba1fda4db69'
        }

        It "Manifest [ Author ] has valid data" {
            $Module.Author | Should -Be 'David Schulte'
        }

        It "Manifest [ CompanyName ] has valid data" {
            $Module.CompanyName | Should -Be 'Celerium'
        }

        It "Manifest [ Copyright ] has valid data" {
            $Module.Copyright | Should -Be 'https://github.com/Celerium/Celerium.KQM/blob/main/LICENSE'
        }

        It "Manifest [ Description ] is not empty" {
            $Module.Description | Should -Not -BeNullOrEmpty
        }

        It "Manifest [ PowerShellVersion ] has valid data" {
            $Module.PowerShellVersion | Should -Be ([version]'5.1')
        }

        It "Manifest [ NestedModules ] has valid data" {
            switch ($BuildTarget) {
                'built'     { @($Manifest.NestedModules | Where-Object { $_ }).Count | Should -Be 0 }
                'notBuilt'  {
                    @($Manifest.NestedModules).Count | Should -Be $SourceFiles.Count
                    foreach ($File in $SourceFiles) {
                        $Relative = $File.FullName.Substring($SourcePath.Length).TrimStart('\', '/') -replace '\\', '/'
                        ($Manifest.NestedModules -replace '\\', '/') | Should -Contain $Relative
                    }
                }
            }
        }

        It "Manifest [ FunctionsToExport ] exposes every private & public function" {
            $Module.ExportedFunctions.Count | Should -Be $SourceFunctions.Count
            $Module.ExportedFunctions.Keys | Should -Not -Contain $null
            foreach ($Function in $SourceFunctions) {
                $Module.ExportedFunctions.Keys | Should -Contain $Function
            }
        }

        It "Manifest [ FunctionsToExport ] lists every function by name without a wildcard" {
            @($Manifest.FunctionsToExport) | Should -Not -Contain '*'
            @($Manifest.AliasesToExport) | Should -Not -Contain '*'
            @($Manifest.FunctionsToExport).Count | Should -Be $SourceFunctions.Count
            @($Manifest.FunctionsToExport | Sort-Object -Unique).Count | Should -Be $SourceFunctions.Count -Because 'a function should not be listed twice'
            foreach ($Function in @($Manifest.FunctionsToExport)) { $SourceFunctions | Should -Contain $Function }
        }

        It "Manifest [ CmdletsToExport ] is empty" {
            ($Module.ExportedCmdlets).Count | Should -Be 0
        }

        It "Manifest [ VariablesToExport ] is empty" {
            ($Module.ExportedVariables).Count | Should -Be 0
        }

        It "Manifest [ AliasesToExport ] has valid data" {
            @($Manifest.AliasesToExport).Count | Should -Be 2
            $Module.ExportedAliases.Count | Should -Be 2
            $Module.ExportedAliases.Keys | Should -Contain 'Set-KQMAPIKey'
            $Module.ExportedAliases.Keys | Should -Contain 'Set-KQMBaseURI'
        }

        It "The exported aliases point to the Add- functions" {
            $Module.ExportedAliases['Set-KQMAPIKey'].ReferencedCommand.Name | Should -Be 'Add-KQMAPIKey'
            $Module.ExportedAliases['Set-KQMBaseURI'].ReferencedCommand.Name | Should -Be 'Add-KQMBaseURI'
        }

        It "Manifest [ Tags ] has valid data" {
            $Module.PrivateData.PSData.Tags | Should -Contain 'Celerium'
            $Module.PrivateData.PSData.Tags | Should -Contain 'KQM'
            ($Module.PrivateData.PSData.Tags).Count | Should -BeGreaterOrEqual 10
        }

        It "Manifest [ LicenseUri ] has valid data" {
            $Module.LicenseUri | Should -Be 'https://github.com/Celerium/Celerium.KQM/blob/main/LICENSE'
        }

        It "Manifest [ ProjectUri ] has valid data" {
            $Module.ProjectUri | Should -Be 'https://github.com/Celerium/Celerium.KQM'
        }

        It "Manifest [ IconUri ] has valid data" {
            $Module.IconUri | Should -Be 'https://raw.githubusercontent.com/Celerium/Celerium.KQM/refs/heads/main/.github/images/PoSHGallery_Celerium.KQM.png'
        }

        It "Manifest [ ReleaseNotes ] has valid data" {
            $Module.ReleaseNotes | Should -Be 'https://github.com/Celerium/Celerium.KQM/blob/main/README.md'
        }

        It "Manifest [ HelpInfoUri ] is empty" {
            $Module.HelpInfoUri | Should -BeNullOrEmpty
        }

    }

    Context "[ $ModuleName.psd1 ] module import test" {

        It "Module contains only PowerShell files (& the OpenAPI spec when built)" {
            $Allowed = switch ($BuildTarget) {
                'built'     { @('.ps1', '.psm1', '.psd1', '.json') }
                'notBuilt'  { @('.ps1', '.psm1', '.psd1') }
            }
            $Unexpected = @($ModuleFiles | Where-Object { $_.Extension -notin $Allowed } | ForEach-Object { $_.Name })
            $Unexpected | Should -BeNullOrEmpty
        }

        It "The built module contains the OpenAPI spec" -Skip:($BuildTarget -ne 'built') {
            @($ModuleFiles | Where-Object { $_.Name -like 'KQM-*.json' }).Count | Should -Be 1
        }

        It "Module files exist" {
            $ModulePsd1 | Should -Exist
            $ModulePsm1 | Should -Exist
        }

        It "The root module contains the code only when built" {
            $Content = (Get-Content -Path $ModulePsm1 -Raw)
            switch ($BuildTarget) {
                'built'     { $Content | Should -Match 'function Invoke-KQMRequest' }
                'notBuilt'  { "$Content".Trim() | Should -BeNullOrEmpty }
            }
        }

        It "Should pass Test-ModuleManifest" {
            $Result = Test-ModuleManifest -Path $ModulePsd1 -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleManifest
            [bool]$ErrorModuleManifest | Should -Be $false
            $Result.Name | Should -Be $ModuleName
        }

        It "Should import successfully" {
            Import-Module $ModulePsd1 -Force -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleImport
            [bool]$ErrorModuleImport | Should -Be $false
            Get-Module -Name $ModuleName | Should -Not -BeNullOrEmpty
        }

        It "Contains no leftovers of the module template" {
            $Leftovers = @($ModuleFiles | Where-Object { $_.Extension -in '.ps1', '.psm1', '.psd1' } | Select-String -Pattern 'SentinelOne|Get-S1|\bS1\b' -CaseSensitive:$false | ForEach-Object { "$($_.Path):$($_.LineNumber)" })
            $Leftovers | Should -BeNullOrEmpty
        }

    }

    Context "[ $ModuleName ] module settings loaded on import" {

        BeforeAll {
            Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
        }

        It "Sets the default base uri" {
            Get-KQMBaseURI | Should -Be 'https://api.kaseyaquotemanager.com'
            Get-KQMBaseURI -AndApiUri | Should -Be 'https://api.kaseyaquotemanager.com/v1'
        }

        It "Sets the user agent with the module version" {
            $Global:KQMModuleUserAgent | Should -Match ('^Celerium\.KQM/' + [regex]::Escape($Module.Version.ToString()) + ' - ')
        }

        It "Sets the JSON conversion depth" {
            $Global:KQMModuleJSONConversionDepth | Should -Be 100
        }

        It "Does not set an API key without a config file or environment variable" {
            Get-KQMAPIKey -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

}
