# Shared helpers for the Celerium.KQM Pester tests
# This file is dot-sourced by each test file & is not a test file itself

function Get-TestRootPath {
    # The tests folder lives directly under the repository root
    return (Split-Path -Path $PSScriptRoot -Parent)
}

function Get-TestModulePath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget
    )

    $RootPath = Get-TestRootPath

    switch ($BuildTarget) {
        'built'     { return Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath $ModuleName) -ChildPath $Version }
        'notBuilt'  { return Join-Path -Path $RootPath -ChildPath $ModuleName }
    }
}

function Remove-TestGlobalVariable {
    # Removes every global variable that the module creates, the API key & base uri variables are read only
    foreach ($Name in 'KQMModuleApiSecretKey', 'KQMModuleBaseUri', 'KQMModuleBaseUriComplete', 'KQMModuleUserAgent', 'KQMModuleJSONConversionDepth', '&_Parameters') {
        Remove-Variable -Name $Name -Scope Global -Force -ErrorAction SilentlyContinue
    }

    # Debug variables such as Invoke_KQMRequest_Parameters & Get_KQMBrand_Parameters
    foreach ($Variable in @(Get-Variable -Scope Global -Name '*_KQM*_Parameters' -ErrorAction SilentlyContinue)) {
        Remove-Variable -Name $Variable.Name -Scope Global -Force -ErrorAction SilentlyContinue
    }
}

function Import-TestModule {
    <#
        Imports the module that is being tested

        Environment variables used to auto configure the module are removed during the import so that
        unit tests always start from a clean state, unless -KeepEnvironment is used (live tests)

        Without -KeepEnvironment the API key that could have been loaded from the config file of the
        current user is also removed & the default base uri is set
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget,

        [switch]$KeepEnvironment
    )

    $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $ModulePsd1 = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }

    $Saved = @{}
    if (-not $KeepEnvironment) {
        foreach ($Name in 'KQM_BASE_URI', 'KQM_API_KEY') {
            $Saved[$Name] = [Environment]::GetEnvironmentVariable($Name)
            [Environment]::SetEnvironmentVariable($Name, $null)
        }
    }

    try     { Import-Module -Name $ModulePsd1 -Force -ErrorAction Stop *> $null }
    finally { foreach ($Name in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Name, $Saved[$Name]) } }

    if (-not $KeepEnvironment) {
        Remove-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -Force -ErrorAction SilentlyContinue
        Add-KQMBaseURI
    }
}

function Remove-TestModule {
    param ([string]$ModuleName)

    Remove-TestGlobalVariable

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }
}

function Add-FakeHttpException {
    # Windows PowerShell & PowerShell Core use different exception types, this type works for both
    if (-not ('FakeHttpException' -as [type])) {
        Add-Type -TypeDefinition @'
public class FakeHttpException : System.Exception
{
    public object Response { get; set; }
    public FakeHttpException(string message) : base(message) { }
}
'@
    }
}

function New-FakeHttpException {
    # Creates the error that Invoke-WebRequest throws for a failed request
    param (
        [Parameter(Mandatory = $true)]
        [int]$StatusCode,

        [string]$Message = 'The remote server returned an error',

        [hashtable]$Headers = @{}
    )

    Add-FakeHttpException

    $Exception          = [FakeHttpException]::new($Message)
    $Exception.Response = [PSCustomObject]@{ StatusCode = $StatusCode; Headers = $Headers }

    return $Exception
}

function New-FakeWebResponse {
    # Creates the response object that Invoke-KQMRequest reads from Invoke-WebRequest
    param (
        [string]$Body = '',

        [int]$StatusCode = 200,

        [string]$ContentType = 'application/json',

        [string]$StatusDescription = 'OK'
    )

    [PSCustomObject]@{
        StatusCode          = $StatusCode
        StatusDescription   = $StatusDescription
        Headers             = @{ 'Content-Type' = $ContentType }
        RawContentStream    = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Body))
    }
}

function Get-TestSpecPath {
    $DocsPath = Join-Path -Path (Get-TestRootPath) -ChildPath 'docs'
    $Spec     = Get-ChildItem -Path $DocsPath -Filter 'KQM-*.json' -File | Sort-Object -Property Name -Descending | Select-Object -First 1
    if ($Spec) { return $Spec.FullName }
}

function Get-TestEndpointData {
    <#
        Reads the endpoints.csv tracking file used to generate the public functions & documentation
        and the OpenAPI spec to find the query parameters of every endpoint

        Pester only exposes the keys of hashtables as variables in -ForEach tests, so everything is returned as hashtables
    #>
    $CsvPath = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'endpoints.csv'
    $Rows    = @(Import-Csv -Path $CsvPath)
    $Spec    = Get-Content -Path (Get-TestSpecPath) -Raw | ConvertFrom-Json

    $Implemented = @($Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function } | ForEach-Object {

        $SpecPath   = $Spec.paths.PSObject.Properties[$_.EndpointUri]
        $Operation  = if ($SpecPath) { $SpecPath.Value.PSObject.Properties[$_.Method.ToLowerInvariant()] }

        $QueryParameters = @($Operation.Value.parameters | Where-Object { $_ -and $_.in -eq 'query' } | ForEach-Object {
            @{ ApiName = $_.name; ApiType = $_.schema.type; ApiFormat = $_.schema.format }
        })

        @{
            Category            = $_.Category
            FunctionName        = $_.Function
            EndpointUri         = $_.EndpointUri
            HttpMethod          = $_.Method
            IsWrite             = [bool]($_.Notes -like '*Write*')
            ParameterSet        = if ($_.Notes -like '*Parameter set ById*') { 'ById' } elseif ($_.Notes -like '*Parameter set List*') { 'List' } else { '' }
            PathPattern         = '^' + ([regex]::Escape($_.EndpointUri) -replace '\\\{[^}]+\}', '[^/]+') + '$'
            PathParameterCount  = ([regex]::Matches($_.EndpointUri, '\{[^}]+\}')).Count
            QueryParameters     = $QueryParameters
            InSpec              = [bool]$Operation
        }
    })

    # One entry per function, a list endpoint & a by id endpoint are combined into the same function
    $Functions = @($Implemented | Group-Object -Property { $_.FunctionName } | ForEach-Object {

        $List = @($_.Group | Where-Object { $_.ParameterSet -ne 'ById' }) | Select-Object -First 1
        $ById = @($_.Group | Where-Object { $_.ParameterSet -eq 'ById' }) | Select-Object -First 1
        $Main = if ($List) { $List } else { $ById }

        $Paged = @($List.QueryParameters | Where-Object { $_.ApiName -in 'page', 'pageSize' }).Count -eq 2

        @{
            FunctionName        = $_.Name
            Category            = $Main.Category
            HttpMethod          = $Main.HttpMethod
            IsWrite             = [bool]$Main.IsWrite
            HasList             = [bool]$List
            HasById             = [bool]$ById
            ListUri             = $List.EndpointUri
            ByIdUri             = $ById.EndpointUri
            QueryParameters     = @($List.QueryParameters | Where-Object { $_ })
            IsPaged             = $Paged
        }
    })

    [PSCustomObject]@{
        Implemented     = $Implemented
        Functions       = $Functions
        NotImplemented  = @($Rows | Where-Object { $_.Category -ne 'Internal' -and -not $_.Function })
        Internal        = @($Rows | Where-Object { $_.Category -eq 'Internal' })
        Rows            = $Rows
        Spec            = $Spec
    }
}

function Test-IsWindowsPlatform {
    return ($PSEdition -eq 'Desktop' -or $IsWindows)
}

function Get-TestParameterValue {
    # Creates a value that is valid for a function parameter
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ParameterMetadata]$Parameter
    )

    $ValidateSet    = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] } | Select-Object -First 1
    $ValidateRange  = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] } | Select-Object -First 1
    $Type           = $Parameter.ParameterType
    $ElementType    = if ($Type.IsArray) { $Type.GetElementType() } else { $Type }

    $Value = if ($ValidateSet)                                              { $ValidateSet.ValidValues[0] }
             elseif ($ElementType -eq [string])                             { 'abc' }
             elseif ($ElementType -eq [int] -or $ElementType -eq [long])    { if ($ValidateRange) { $ValidateRange.MinRange } else { 5 } }
             elseif ($ElementType -eq [double])                             { 1.5 }
             elseif ($ElementType -eq [bool])                               { $true }
             elseif ($ElementType -eq [datetime])                           { [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc) }
             elseif ($ElementType -eq [hashtable])                          { @{ a = 1 } }
             else                                                           { 'abc' }

    if ($Type.IsArray) { return , @($Value) }
    return $Value
}

function Get-TestParameterSet {
    # Creates a hashtable of values for either the mandatory parameters or every parameter that is not a switch
    # of one parameter set of a command
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.CommandInfo]$Command,

        [string]$ParameterSetName,

        [switch]$All
    )

    $Common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
    $Set    = @{}

    $SetInfo = if ($ParameterSetName -and $Command.ParameterSets.Count -gt 1) { $Command.ParameterSets | Where-Object { $_.Name -eq $ParameterSetName } | Select-Object -First 1 }
               elseif ($Command.DefaultParameterSet) { $Command.ParameterSets | Where-Object { $_.Name -eq $Command.DefaultParameterSet } | Select-Object -First 1 }
               else { $Command.ParameterSets | Select-Object -First 1 }

    foreach ($Parameter in $SetInfo.Parameters) {

        if ($Parameter.Name -in $Common -or $Parameter.ParameterType -eq [switch]) { continue }

        if ($All -or $Parameter.IsMandatory) { $Set[$Parameter.Name] = Get-TestParameterValue -Parameter $Command.Parameters[$Parameter.Name] }

    }

    return $Set
}

function Get-TestScriptCommand {
    # Returns the names of every command that a script file calls
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$null, [ref]$null)
    $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ }
}
