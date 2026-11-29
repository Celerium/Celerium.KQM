<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: HelpComment.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the comment based help of every function

.DESCRIPTION
    Pester tests that verify every private & public function of the module has a synopsis, description,
    example, note, link, & a description for every parameter

    The parameter names of every function must also start with an uppercase letter (PascalCase)

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\HelpComment.Tests.ps1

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

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    # The help link of a function uses the category of the function as the folder, private functions use Internal
    $EndpointData   = Get-TestEndpointData
    $Categories     = @{}
    foreach ($Row in $EndpointData.Rows) { if ($Row.Function) { $Categories[$Row.Function] = $Row.Category } }

    $FunctionCases = @((Get-Module -Name $ModuleName).ExportedFunctions.Keys | Sort-Object | ForEach-Object {
        @{ FunctionName = $_; Category = $Categories[$_] }
    })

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

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('help') {

    It "Has a category for every function" {
        $Exported   = @((Get-Module -Name $ModuleName).ExportedFunctions.Keys)
        $Tracked    = @(Get-TestEndpointData | ForEach-Object { $_.Rows } | ForEach-Object { $_.Function })

        $Exported.Count | Should -BeGreaterThan 0
        $Missing = @($Exported | Where-Object { $_ -notin $Tracked })
        $Missing | Should -BeNullOrEmpty -Because 'every function is tracked in the endpoints.csv file'
    }

    Context "[ <FunctionName> ] help" -ForEach $FunctionCases {

        BeforeAll {

            $Command        = Get-Command -Name $FunctionName -Module $ModuleName
            $Common         = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
            $HelpContent    = $Command.ScriptBlock.Ast.GetHelpContent()
            $Help           = Get-Help -Name $FunctionName -Full

            # ShouldProcess & the common parameters are documented by PowerShell
            $ParameterNames = @($Command.Parameters.Keys | Where-Object { $_ -notin $Common })
            $Documented     = @($HelpContent.Parameters.Keys)

        }

        It "[ <FunctionName> ] contains comment based help" {
            $HelpContent | Should -Not -BeNullOrEmpty
            $Help | Should -Not -BeNullOrEmpty
        }

        It "[ <FunctionName> ] contains a synopsis" {
            $HelpContent.Synopsis | Should -Not -BeNullOrEmpty
            $Help.Synopsis | Should -Not -BeNullOrEmpty
        }

        It "[ <FunctionName> ] contains a description" {
            $HelpContent.Description | Should -Not -BeNullOrEmpty
            $Help.Description | Should -Not -BeNullOrEmpty
        }

        It "[ <FunctionName> ] contains at least one usage example with a description" {
            $Examples = @($Help.Examples.Example)
            $Examples.Count | Should -BeGreaterOrEqual 1

            $Missing = @($Examples | Where-Object { -not $_.code -or -not (($_.remarks.Text -join '').Trim()) } | ForEach-Object { $_.title })
            $Missing | Should -BeNullOrEmpty -Because "[ $($Missing -join ', ') ] should have example code & a description"
        }

        It "[ <FunctionName> ] has an example that uses the function" {
            $Code = @($Help.Examples.Example | ForEach-Object { $_.code }) -join "`n"
            $Code | Should -Match ([regex]::Escape($FunctionName))
        }

        It "[ <FunctionName> ] contains a note" {
            $HelpContent.Notes | Should -Not -BeNullOrEmpty
        }

        It "[ <FunctionName> ] contains a link to the documentation of the function" {
            @($HelpContent.Links).Count | Should -BeGreaterOrEqual 1
            $Expected = "https://celerium.github.io/Celerium.KQM/site/$Category/$FunctionName.html"
            @($HelpContent.Links) | Should -Contain $Expected
            foreach ($Link in @($HelpContent.Links)) { $Link | Should -Match '^https://celerium\.github\.io/Celerium\.KQM/' }
        }

        It "[ <FunctionName> ] link should return 200" -Tag 'Online' {
            foreach ($Uri in @($HelpContent.Links)) {
                $Status = try { (Invoke-WebRequest -Uri $Uri -UseBasicParsing -ErrorAction Stop).StatusCode } catch { [int]$_.Exception.Response.StatusCode }
                $Status | Should -Be 200 -Because "[ $Uri ] should be reachable"
            }
        }

        It "[ <FunctionName> ] - All parameters have a description" {
            $Missing = @($ParameterNames | Where-Object { -not ("$($HelpContent.Parameters[$_.ToUpperInvariant()])".Trim()) })
            $Missing | Should -BeNullOrEmpty -Because "[ $($Missing -join ', ') ] should have a description"
        }

        It "[ <FunctionName> ] - Only existing parameters are documented" {
            $Extra = @($Documented | Where-Object { $_ -notin @($ParameterNames | ForEach-Object { $_.ToUpperInvariant() }) })
            $Extra | Should -BeNullOrEmpty -Because "[ $($Extra -join ', ') ] is not a parameter of the function"
        }

        It "[ <FunctionName> ] - All parameters start with an uppercase letter" {
            $Bad = @($Command.Parameters.Keys | Where-Object { $_ -cnotmatch '^[A-Z]' })
            $Bad | Should -BeNullOrEmpty -Because "[ $($Bad -join ', ') ] should use PascalCase"
        }

    }

}
