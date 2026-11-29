<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: PSScriptAnalyzer.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for PSScriptAnalyzer rules against the module files

.DESCRIPTION
    Pester tests that run PSScriptAnalyzer once against the module folder
    and then verify that every file has no warnings or errors

    The following rules are excluded:
        PSUseSingularNouns
            The module settings functions (Get-KQMModuleSettings, Export-KQMModuleSettings, etc.) manage
            a group of settings, so the plural noun is intended

        PSAvoidUsingConvertToSecureStringWithPlainText
            Add-KQMAPIKey converts the API key that a user provides as plain text into a secure string. A test
            verifies that this is the only function that converts plain text to a secure string

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.KQM

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\PSScriptAnalyzer.Tests.ps1

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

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

BeforeDiscovery {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include *.ps1, *.psm1, *.psd1 -Recurse | ForEach-Object {
        # Pester only exposes the keys of hashtables as variables in -ForEach tests
        @{ Name = $_.Name; FullName = $_.FullName }
    })

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $AnalyzerParams = @{
        Path        = $ModulePath
        Recurse     = $true
        ExcludeRule = 'PSUseSingularNouns', 'PSAvoidUsingConvertToSecureStringWithPlainText'
        Severity    = 'Warning', 'Error'
    }
    $AnalyzerResults = @(Invoke-ScriptAnalyzer @AnalyzerParams)

    $PlainTextConversions = foreach ($File in @(Get-ChildItem -Path $ModulePath -Include *.ps1, *.psm1 -Recurse)) {
        $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
        $Commands = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -eq 'ConvertTo-SecureString' -and $Node.Extent.Text -match '-AsPlainText' }, $true)

        foreach ($Command in $Commands) {
            $Parent = $Command.Parent
            while ($Parent -and $Parent -isnot [System.Management.Automation.Language.FunctionDefinitionAst]) { $Parent = $Parent.Parent }
            if ($Parent) { $Parent.Name } else { $File.Name }
        }
    }

}

#EndRegion  [ Prerequisites ]

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('analyzer') {

    Context "[ $ModuleName ] module PSScriptAnalyzer tests" {

        It "Should have no errors" {
            $Errors = @($AnalyzerResults | Where-Object { $_.Severity -eq 'Error' } | ForEach-Object { "$($_.RuleName) ($($_.ScriptName):$($_.Line)): $($_.Message)" })
            $Errors | Should -BeNullOrEmpty
        }

        It "Should have no findings in [ <Name> ]" -ForEach $ModuleFiles {

            $FileResults = @($AnalyzerResults | Where-Object { $_.ScriptPath -eq $FullName })

            $Summary = ($FileResults | ForEach-Object { "$($_.RuleName) (line $($_.Line)): $($_.Message)" }) -join "`n"
            $FileResults.Count | Should -Be 0 -Because "PSScriptAnalyzer found:`n$Summary"

        }

    }

    Context "[ $ModuleName ] excluded rules" {

        It "Only Add-KQMAPIKey converts plain text into a secure string" {
            @($PlainTextConversions | Select-Object -Unique) | Should -Be @('Add-KQMAPIKey')
        }

    }

}
