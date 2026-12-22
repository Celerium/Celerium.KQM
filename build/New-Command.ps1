<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-Command.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2025-11-01
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Generates the public functions from the KQM OpenAPI spec

.DESCRIPTION
    The New-Command.ps1 script reads the KQM OpenAPI (3.x) json file in the
    docs folder and generates a public function for every resource (tag) in the spec

    - GET endpoints are generated as Get- functions
    - POST endpoints are generated as New- functions
    - PUT & PATCH endpoints are generated as Set- functions
    - DELETE endpoints are generated as Remove- functions
    - An endpoint & its single item endpoint (/v1/customer & /v1/customer/{id}) with the same method
      are combined into one function that uses the parameter sets 'List' & 'ById'

    Every function that is not a read-only GET function is a "write" function. Write functions support
    -WhatIf & -Confirm (ConfirmImpact High). The KQM API is read-only today so no write functions exist

    The script also keeps the following files in sync with the generated functions:
        - Celerium.KQM.psd1 (NestedModules, FunctionsToExport, & AliasesToExport)
        - docs\endpoints.csv (every endpoint in the spec, regardless of method)

    Nothing is deleted. Files in the Public folder that are no longer generated are moved to
    the archive folder (build\Archive\<date>) so nothing is lost. The output is identical on
    every run & platform (ordinal sorting, LF line endings, UTF-8 without BOM)

.PARAMETER ModuleName
    The name of the module to generate functions for

    Example: Celerium.KQM

.PARAMETER JsonSpec
    Path to the KQM OpenAPI json file

    By default the newest KQM-<version>.json file in the docs folder is used

.PARAMETER GithubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.EXAMPLE
    .\New-Command.ps1

    Regenerates every public function, the module manifest entries, & the endpoints.csv file

.EXAMPLE
    .\New-Command.ps1 -WhatIf

    Shows what would be generated without writing any files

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
#Requires -Version 7.0

#Region     [ Parameters ]

[CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ModuleName = 'Celerium.KQM',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$JsonSpec,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$GithubPageUri = 'https://celerium.github.io/Celerium.KQM'
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath       = Split-Path -Path $PSScriptRoot -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path $ModulePath -ChildPath 'Public'
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
$ManifestPath   = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
$DocsPath       = Join-Path -Path $RootPath -ChildPath 'docs'
$CsvPath        = Join-Path -Path $DocsPath -ChildPath 'endpoints.csv'
$ArchivePath    = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')

if (-not $JsonSpec) {
    $JsonSpec = Get-ChildItem -Path $DocsPath -Filter 'KQM-v*.json' -File -ErrorAction SilentlyContinue |
        Sort-Object -Property { [int]($_.BaseName -replace '\D', '') } -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $JsonSpec -or -not (Test-Path -Path $JsonSpec -PathType Leaf)) { throw "The OpenAPI spec was not found in [ $DocsPath ]. Run Get-KQMSpec.ps1 first" }

# Tags (resources) that are grouped into one documentation category, the first match wins
$CategoryMap = @(
    @('^Customer(Address)?$',   'Customers'),
    @('^Contact$',              'Customers'),
    @('^Employee$',             'Employees'),
    @('^PurchaseOrder',         'PurchaseOrders'),
    @('^Quote',                 'Quotes'),
    @('^SalesOrder',            'SalesOrders'),
    @('^(Brand|Category|Product|Supplier|Warehouse)', 'Catalog')
)

# Public functions that are used by the example scripts
$ExampleMap = @{
    'Get-KQMCustomer'           = 'Invoke-CustomerOverviewExample'
    'Get-KQMContact'            = 'Invoke-CustomerOverviewExample'
    'Get-KQMCustomerAddress'    = 'Invoke-CustomerOverviewExample'
    'Get-KQMQuote'              = 'Invoke-QuoteSummaryExample'
    'Get-KQMQuoteSection'       = 'Invoke-QuoteSummaryExample'
    'Get-KQMQuoteLine'          = 'Invoke-QuoteSummaryExample'
    'Get-KQMProduct'            = 'Invoke-ProductCatalogExample'
    'Get-KQMBrand'              = 'Invoke-BrandListExample'
    'Get-KQMCategory'           = 'Invoke-ProductCatalogExample'
    'Get-KQMProductSupplier'    = 'Invoke-ProductCatalogExample'
    'Get-KQMSupplier'           = 'Invoke-ProductCatalogExample'
}

$VerbMap            = @{ GET = 'Get'; POST = 'New'; PUT = 'Set'; PATCH = 'Set'; DELETE = 'Remove' }
$MethodOrder        = @('GET', 'POST', 'PUT', 'PATCH', 'DELETE')

$CommonParameters   = 'Verbose','Debug','ErrorAction','WarningAction','InformationAction','ErrorVariable','WarningVariable','InformationVariable','OutVariable','OutBuffer','PipelineVariable','ProgressAction','WhatIf','Confirm','AllResults'
$AutomaticVariables = 'Input','Args','This','Error','Host','Home','Pid','Pwd','Event','Sender','Matches','Profile','ForEach','Switch','PSItem','Null','True','False','Headers','Data'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function ConvertTo-PascalCase {
    # customerID -> CustomerId, pageSize -> PageSize, order_number -> OrderNumber
    param ([string]$Text)

    $Parts  = $Text -split '[^A-Za-z0-9]+' | Where-Object { $_ }
    $Pascal = -join ($Parts | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) })

    return ($Pascal -creplace 'ID(?=$|[A-Z])', 'Id')
}

function ConvertTo-Words {
    # QuoteSection -> quote section
    param ([string]$Text)

    return (($Text -creplace '([a-z0-9])([A-Z])', '$1 $2' -creplace 'ID$', ' id' -replace '[^A-Za-z0-9]+', ' ').Trim().ToLowerInvariant())
}

function ConvertTo-HelpText {
    param ([string]$Text)

    if (-not $Text) { return '' }

    $Text = $Text -replace '(?i)<br\s*/?>', "`n"
    $Text = $Text -replace '(?i)</?(p|li|ul|ol|div|h\d|pre|table|tr|thead|tbody)(\s[^>]*)?/?>', "`n"
    $Text = $Text -replace '(?i)</?(b|i|u|a|span|code|strong|em|td|th)(\s[^>]*)?/?>', ''
    $Text = $Text -replace '&nbsp;', ' ' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&quot;', '"' -replace '&#39;', "'" -replace '&amp;', '&'
    $Text = $Text -replace '`', ''
    $Text = $Text -replace "[\u2018\u2019]", "'" -replace '[\u201C\u201D]', '"' -replace '[\u2013\u2014]', '-' -replace '\u2026', '...'
    $Text = $Text -replace '[^\x00-\x7F]', '?'
    $Text = $Text -replace '#>', '# >' -replace '<#', '< #'
    $Text = $Text -replace "`r", ''

    $Lines = foreach ($Line in ($Text -split "`n")) {
        $Line = $Line.Trim() -replace '\s{2,}', ' '
        # A leading .WORD would be read as a help keyword
        $Line -replace '^\.(?=[A-Za-z])', 'Note: .'
    }

    $Result = [System.Collections.Generic.List[string]]::new()
    foreach ($Line in $Lines) {
        if ($Line -eq '' -and ($Result.Count -eq 0 -or $Result[$Result.Count - 1] -eq '')) { continue }
        $Result.Add($Line)
    }
    while ($Result.Count -gt 0 -and $Result[$Result.Count - 1] -eq '') { $Result.RemoveAt($Result.Count - 1) }

    return ($Result -join "`n")
}

function Format-HelpBlock {
    param ([string]$Text, [int]$Indent = 8)

    $Pad = ' ' * $Indent
    return ((($Text -split "`n") | ForEach-Object { if ($_ -eq '') { '' } else { $Pad + $_ } }) -join "`n")
}

function ConvertTo-CategoryName {
    param ([string]$Tag)

    foreach ($Entry in $CategoryMap) { if ($Tag -match $Entry[0]) { return $Entry[1] } }
    return (ConvertTo-PascalCase -Text $Tag)
}

function Get-OrdinalSortedItem {
    # Culture independent sorting so that Windows, Linux, & macOS generate identical files
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    if ($Items.Count -le 1) { return $Items }

    # The keys & an index array are sorted together, the items are then picked by index
    # (sorting the items directly does not work because PowerShell passes a copy of an object[] to [Array]::Sort)
    $Keys   = [string[]]@($Items | ForEach-Object { "$(& $Key)" })
    $Order  = [int[]]@(0..($Items.Count - 1))
    [System.Array]::Sort($Keys, $Order, [System.StringComparer]::Ordinal)

    return @($Order | ForEach-Object { $Items[$_] })
}

function Resolve-SpecReference {
    param ($Node)

    while ($Node -is [System.Collections.IDictionary] -and $Node.Contains('$ref')) {
        $Target = $Spec
        foreach ($Segment in ($Node['$ref'] -replace '^#/', '' -split '/')) { $Target = $Target[$Segment] }
        $Node = $Target
    }

    return $Node
}

function Get-SampleValue {
    param ($Parameter)

    if ($Parameter.Name -eq 'Data')     { return '@{}' }
    if ($Parameter.Enum.Count -gt 0)    { return "'$($Parameter.Enum[0])'" }

    switch ($Parameter.PsType) {
        '[int]'         { return '1' }
        '[long]'        { return '1' }
        '[double]'      { return '1.5' }
        '[bool]'        { return '$true' }
        '[datetime]'    { return '(Get-Date).AddDays(-30)' }
        '[hashtable]'   { return '@{}' }
        '[object]'      { return '@{}' }
    }

    return "'Example'"
}

function Get-ParameterDescription {
    param (
        $Parameter,
        [string]$Tag
    )

    $Text = ConvertTo-HelpText -Text $Parameter.description
    if ($Text) { return $Text }

    switch -Regex ($Parameter.name) {
        '^page$'            { return "Defines the page number to return, the first page is 1`n`nDefault value: 1" }
        '^pageSize$'        { return "Defines the number of items to return per page`n`nThe maximum value is 100, larger values are treated as 100 by KQM`n`nDefault value: 100" }
        '^modifiedAfter$'   { return "Returns only the items that were modified after the defined date`n`nDates are converted to UTC before they are sent to KQM" }
    }

    $Words = ConvertTo-Words -Text $Parameter.name

    if ($Parameter.in -eq 'path') { return "Defines the $Words of the $(ConvertTo-Words -Text $Tag) to get" }
    if ($Parameter.name -cmatch 'ID$') { return "Returns only the items that belong to the defined $Words" }

    return "Returns only the items that match the defined $Words"
}

function Get-ModelHelp {
    # Lists the properties of the object that an endpoint returns
    param ($Operation)

    $Content = $Operation.responses['200'].content
    if (-not $Content -or -not $Content.Contains('application/json')) { return $null }

    $Schema = Resolve-SpecReference -Node $Content['application/json'].schema
    $Name   = $null

    if ($Schema -and $Schema.type -eq 'array') { $Reference = $Schema.items }
    else { $Reference = $Content['application/json'].schema }

    if ($Reference -is [System.Collections.IDictionary] -and $Reference.Contains('$ref')) { $Name = ($Reference['$ref'] -split '/')[-1] }

    $Model = Resolve-SpecReference -Node $Reference
    if (-not $Model -or -not $Model.properties) { return $null }

    $Properties = foreach ($Property in $Model.properties.Keys) {
        $Type = $Model.properties[$Property].type
        if ($Model.properties[$Property].format) { $Type += "/$($Model.properties[$Property].format)" }
        "$Property ($Type)"
    }

    return [PSCustomObject]@{ Name = $Name; Properties = ($Properties -join ', ') }
}

function Get-ParameterModel {
    param (
        $Operation,
        $PathItem,
        [string]$Path,
        [string]$Tag
    )

    $Parameters = [System.Collections.Generic.List[object]]::new()
    $Declared   = @(@($PathItem.parameters) + @($Operation.parameters) | Where-Object { $_ } | ForEach-Object { Resolve-SpecReference -Node $_ })

    foreach ($Parameter in $Declared) {

        if ($Parameter.in -notin 'path', 'query') { continue }

        $Schema = Resolve-SpecReference -Node $Parameter.schema
        $Type   = $Schema.type
        $Format = $Schema.format
        $Items  = $Schema.items

        $PsType = switch ($Type) {
            'integer'   { if ($Format -eq 'int64') { '[long]' } else { '[int]' } }
            'number'    { '[double]' }
            'boolean'   { '[bool]' }
            'object'    { '[hashtable]' }
            'array'     {
                switch ($Items.type) {
                    'integer'   { '[long[]]' }
                    'number'    { '[double[]]' }
                    'boolean'   { '[bool[]]' }
                    default     { '[string[]]' }
                }
            }
            default     { if ($Format -eq 'date-time' -or $Format -eq 'date') { '[datetime]' } else { '[string]' } }
        }

        $Name = ConvertTo-PascalCase -Text $Parameter.name
        if ($CommonParameters -contains $Name -or $AutomaticVariables -contains $Name) { $Name += 'Value' }

        $Enum = if ($Type -eq 'array') { $Items.enum } else { $Schema.enum }
        $Enum = @($Enum | Where-Object { $null -ne $_ } | ForEach-Object { "$_" } | Select-Object -Unique)

        $Parameters.Add([PSCustomObject]@{
            Name        = $Name
            ApiName     = $Parameter.name
            In          = $Parameter.in
            PsType      = $PsType
            Mandatory   = ($Parameter.in -eq 'path') -or ($Parameter.required -eq $true)
            Enum        = $Enum
            Description = Get-ParameterDescription -Parameter $Parameter -Tag $Tag
        })

    }

    # A path parameter that the spec does not declare
    foreach ($PathName in ([regex]::Matches($Path, '\{([^}]+)\}') | ForEach-Object { $_.Groups[1].Value })) {
        if (-not ($Parameters | Where-Object { $_.In -eq 'path' -and $_.ApiName -eq $PathName })) {
            $Parameters.Add([PSCustomObject]@{
                Name        = ConvertTo-PascalCase -Text $PathName
                ApiName     = $PathName
                In          = 'path'
                PsType      = '[string]'
                Mandatory   = $true
                Enum        = @()
                Description = "Defines the $(ConvertTo-Words -Text $PathName) of the $(ConvertTo-Words -Text $Tag) to get"
            })
        }
    }

    $PathParameters = @($Parameters | Where-Object In -eq 'path')

    # A query parameter that shares its name with a path parameter is renamed
    foreach ($Parameter in ($Parameters | Where-Object { $_.In -ne 'path' })) {
        if ($PathParameters | Where-Object { $_.Name -ieq $Parameter.Name }) { $Parameter.Name += 'Filter' }
    }

    $Body = @()
    if ($Operation.requestBody) {
        $Required = (Resolve-SpecReference -Node $Operation.requestBody).required -eq $true
        $Body     = @([PSCustomObject]@{
            Name        = 'Data'
            ApiName     = 'Data'
            In          = 'body'
            PsType      = '[object]'
            Mandatory   = $Required
            Enum        = @()
            Description = "Defines the request body`n`nAccepts a hashtable, an object, or a JSON string"
        })
    }

    # Parameters are ordered by mandatory first, then by name
    $Query = @(Get-OrdinalSortedItem -Items @($Parameters | Where-Object In -eq 'query') -Key { $_.Name })

    return [PSCustomObject]@{
        PathParameters      = $PathParameters
        BodyParameter       = $Body
        QueryParameters     = $Query
        IsPaged             = [bool](($Query | Where-Object { $_.ApiName -eq 'page' }) -and ($Query | Where-Object { $_.ApiName -eq 'pageSize' }))
        RenamedParameters   = @($Query | Where-Object { $_.Name -cne $_.ApiName })
        OrderedParameters   = @(
                                $PathParameters
                                $Body | Where-Object Mandatory
                                $Query | Where-Object Mandatory
                                $Query | Where-Object { -not $_.Mandatory }
                                $Body | Where-Object { -not $_.Mandatory }
                            ) | Where-Object { $_ }
    }
}

function Get-MemberCode {
    # Creates the code that builds the request for one endpoint of a function
    param (
        $Member,
        [string]$Pad
    )

    $Model  = $Member.Model
    $Lines  = [System.Collections.Generic.List[string]]::new()

    $UriTemplate = $Member.Path
    foreach ($PathParameter in $Model.PathParameters) {
        $UriTemplate = $UriTemplate.Replace("{$($PathParameter.ApiName)}", "`$([System.Uri]::EscapeDataString([string]`$$($PathParameter.Name)))")
    }
    $Quote = if ($UriTemplate.Contains('$(')) { '"' } else { "'" }
    $Lines.Add("$Pad`$ResourceUri = $Quote$UriTemplate$Quote")

    $ExcludeNames = @($Model.PathParameters + $Model.BodyParameter | ForEach-Object { "'$($_.Name)'" })
    $UriCall = "$Pad`$UriParameters = Get-KQMUriParameter -BoundParameter `$PSBoundParameters"
    if ($ExcludeNames.Count) { $UriCall += " -Exclude $($ExcludeNames -join ', ')" }
    if ($Model.RenamedParameters.Count) {
        $UriCall += " -NameMap @{ $(($Model.RenamedParameters | ForEach-Object { "'$($_.Name)' = '$($_.ApiName)'" }) -join '; ') }"
    }
    $Lines.Add($UriCall)

    if ($Model.BodyParameter.Count) {
        $Lines.Add("${Pad}if (`$PSBoundParameters.ContainsKey('Data')) { `$HasData = `$true; `$RequestData = `$Data }")
    }

    return $Lines
}

#EndRegion  [ Helper Functions ]

#Region     [ Read Spec ]

Write-Verbose " - (1/5) - $(Get-Date -Format MM-dd-HH:mm) - Reading OpenAPI spec [ $(Split-Path -Path $JsonSpec -Leaf) ]"

$Spec = Get-Content -Path $JsonSpec -Raw | ConvertFrom-Json -AsHashtable -Depth 100

# Private functions, they can not be reused as public function names
$PrivateFiles       = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse) -Key { $_.FullName -replace '\\', '/' })
$PrivateFunctions   = foreach ($File in $PrivateFiles) {
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
    $Defined = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }
    foreach ($Function in $Defined) { [PSCustomObject]@{ Name = $Function.Name; File = $File } }
}

$Endpoints = [System.Collections.Generic.List[object]]::new()

foreach ($Path in (Get-OrdinalSortedItem -Items @($Spec.paths.Keys))) {
    foreach ($Method in $MethodOrder) {

        $PathItem   = $Spec.paths[$Path]
        $Operation  = $PathItem[$Method.ToLowerInvariant()]
        if (-not $Operation) { continue }

        $Tag        = if ($Operation.tags) { @($Operation.tags)[0] } else { 'Other' }
        $Summary    = ((ConvertTo-HelpText -Text $Operation.summary) -split "`n")[0]
        $IsWrite    = $Method -ne 'GET'

        $Endpoints.Add([PSCustomObject]@{
            Path        = $Path
            Method      = $Method
            Operation   = $Operation
            Tag         = $Tag
            Category    = ConvertTo-CategoryName -Tag $Tag
            Summary     = $Summary
            IsWrite     = $IsWrite
            Verb        = $VerbMap[$Method]
            Function    = $null
            SetName     = $null
            Model       = Get-ParameterModel -Operation $Operation -PathItem $PathItem -Path $Path -Tag $Tag
        })

    }
}

#EndRegion  [ Read Spec ]

#Region     [ Function Names ]

Write-Verbose " - (2/5) - $(Get-Date -Format MM-dd-HH:mm) - Creating unique function names"

$Reserved = @($PrivateFunctions.Name)

foreach ($Endpoint in $Endpoints) { $Endpoint.Function = "$($Endpoint.Verb)-KQM$(ConvertTo-PascalCase -Text $Endpoint.Tag)" }

# PUT & PATCH of the same resource both use Set-, so the method is added to the name
$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { ($_.Group.Method | Select-Object -Unique).Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    foreach ($Endpoint in $Group.Group) { $Endpoint.Function += (ConvertTo-PascalCase -Text $Endpoint.Method.ToLowerInvariant()) }
}

#EndRegion  [ Function Names ]

#Region     [ Combine Endpoints ]

Write-Verbose " - (3/5) - $(Get-Date -Format MM-dd-HH:mm) - Combining list & single item endpoints"

$Units = [System.Collections.Generic.List[object]]::new()

foreach ($Group in ($Endpoints | Group-Object -Property Function)) {

    $Members    = @($Group.Group)
    $Single     = @($Members | Where-Object { $_.Path -match '\{' })
    $List       = @($Members | Where-Object { $_.Path -notmatch '\{' })

    # Only a list endpoint & its single item endpoint, such as /v1/customer & /v1/customer/{id}, can be combined
    if ($Members.Count -eq 2 -and $Single.Count -eq 1 -and $List.Count -eq 1 -and $Single[0].Path -eq ($List[0].Path + '/{' + $Single[0].Model.PathParameters[0].ApiName + '}')) {
        $List[0].SetName    = 'List'
        $Single[0].SetName  = 'ById'
        $Members            = @($List[0], $Single[0])
    }
    elseif ($Members.Count -gt 1) {
        throw "Unable to create unique function names for [ $($Group.Name) ]"
    }

    $First = $Members[0]
    $Units.Add([PSCustomObject]@{
        Function    = $Group.Name
        Verb        = $First.Verb
        Method      = $First.Method
        Category    = $First.Category
        IsWrite     = $First.IsWrite
        Members     = $Members
    })

}

$Units = @(Get-OrdinalSortedItem -Items @($Units) -Key { "$($_.Category)|$($_.Function)" })

#EndRegion  [ Combine Endpoints ]

#Region     [ Generate Functions ]

Write-Verbose " - (4/5) - $(Get-Date -Format MM-dd-HH:mm) - Generating [ $($Units.Count) ] functions"

if (-not (Test-Path -Path $PublicPath) -and $PSCmdlet.ShouldProcess($PublicPath, 'Create the Public folder')) {
    New-Item -Path $PublicPath -ItemType Directory > $null
}

$GeneratedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Unit in $Units) {

    $FunctionName   = $Unit.Function
    $Members        = $Unit.Members
    $Merged         = $Members.Count -gt 1
    $AnyPaged       = [bool]($Members | Where-Object { $_.Model.IsPaged })
    $AnyBody        = [bool]($Members | Where-Object { $_.Model.BodyParameter.Count })

    #Region     [ Help ]

    $Help = [System.Collections.Generic.List[string]]::new()
    $Help.Add('<#')
    $Help.Add('    .SYNOPSIS')
    $Help.Add((Format-HelpBlock -Text (($Members | ForEach-Object { $_.Summary } | Select-Object -Unique) -join ' / ')))
    $Help.Add('')
    $Help.Add('    .DESCRIPTION')

    foreach ($Member in $Members) {

        $Summary        = if ($Member.Summary) { $Member.Summary } else { "Calls the $($Member.Path) endpoint" }
        $Description    = ConvertTo-HelpText -Text $Member.Operation.description
        if (-not $Description) { $Description = $Summary }

        $Prefix = if ($Merged) { "Parameter set [ $($Member.SetName) ] - " } else { '' }
        $Help.Add((Format-HelpBlock -Text "${Prefix}The $FunctionName cmdlet invokes the $($Member.Method) method of the $($Member.Path) endpoint ($($Summary.TrimEnd('.')))"))
        $Help.Add('')
        $Help.Add((Format-HelpBlock -Text $Description))
        $Help.Add('')

        if ($Member.Operation.deprecated -eq $true) {
            $Help.Add('        This endpoint is deprecated by KQM and may be removed in a future API version')
            $Help.Add('')
        }

    }

    if ($Unit.IsWrite) {
        $Help.Add('        This is a write function. It changes data in KQM. Use -WhatIf to see the request without sending it')
    }
    else { $Help.RemoveAt($Help.Count - 1) }

    $Documented = @{}
    foreach ($Member in $Members) {
        foreach ($Parameter in $Member.Model.OrderedParameters) {

            if ($Documented.ContainsKey($Parameter.Name)) { continue }
            $Documented[$Parameter.Name] = $true

            $Help.Add('')
            $Help.Add("    .PARAMETER $($Parameter.Name)")
            $Help.Add((Format-HelpBlock -Text $Parameter.Description))

            if ($Parameter.Enum.Count -gt 0) {
                $Help.Add('')
                $Help.Add('        Allowed values:')
                $Help.Add("        $(($Parameter.Enum | ForEach-Object { "'$_'" }) -join ', ')")
            }

            if ($Parameter.PsType -like '*[[]]') {
                $Help.Add('')
                $Help.Add('        Accepts multiple values which are sent to the API as a comma separated list')
            }

        }
    }

    if ($AnyPaged) {
        $Help.Add('')
        $Help.Add('    .PARAMETER AllResults')
        $Help.Add('        Returns all items from the endpoint by requesting every page')
        $Help.Add('')
        $Help.Add('        The first page is defined by the Page parameter (default 1) & each page contains the number of items')
        $Help.Add('        defined by the PageSize parameter (default & maximum 100)')
        $Help.Add('')
        $Help.Add('        KQM allows 60 requests per minute, large result sets can take a while to return')
    }

    foreach ($Member in $Members) {

        $Model          = $Member.Model
        $MandatorySplat = ($Model.OrderedParameters | Where-Object Mandatory | ForEach-Object { "-$($_.Name) $(Get-SampleValue -Parameter $_)" }) -join ' '
        $BaseCommand    = (@($FunctionName, $MandatorySplat) | Where-Object { $_ }) -join ' '

        $Help.Add('')
        $Help.Add('    .EXAMPLE')
        $Help.Add("        $BaseCommand$(if ($Member.IsWrite) { ' -WhatIf' })")
        $Help.Add('')

        if ($Member.IsWrite)                { $Help.Add("        Shows the $($Member.Method) request to the $($Member.Path) endpoint without sending it") }
        elseif ($Member.SetName -eq 'ById') { $Help.Add("        Returns the result of the $($Member.Path) endpoint") }
        elseif ($Model.IsPaged)             { $Help.Add("        Returns the first page (100 items) of the $($Member.Path) endpoint") }
        else                                { $Help.Add("        Returns the result of the $($Member.Path) endpoint") }

        if (-not $Member.IsWrite -and $Model.IsPaged) {

            $Filter = @($Model.QueryParameters | Where-Object { $_.ApiName -notin 'page', 'pageSize' -and -not $_.Mandatory } | Select-Object -First 1)
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -PageSize 10 -Page 2")
            $Help.Add('')
            $Help.Add("        Returns the second page of 10 items of the $($Member.Path) endpoint")

            if ($Filter) {
                $Help.Add('')
                $Help.Add('    .EXAMPLE')
                $Help.Add("        $BaseCommand -$($Filter[0].Name) $(Get-SampleValue -Parameter $Filter[0]) -AllResults")
                $Help.Add('')
                $Help.Add("        Returns every item of the $($Member.Path) endpoint that matches the $($Filter[0].Name) filter")
            }
            else {
                $Help.Add('')
                $Help.Add('    .EXAMPLE')
                $Help.Add("        $BaseCommand -AllResults")
                $Help.Add('')
                $Help.Add("        Returns every item from the $($Member.Path) endpoint by requesting every page")
            }

        }

    }

    $Help.Add('')
    $Help.Add('    .NOTES')

    $ShownModels = @{}
    foreach ($Member in $Members) {

        $Help.Add("        Endpoint : $($Member.Method) $($Member.Path)")

        $Model = Get-ModelHelp -Operation $Member.Operation
        if ($Model -and -not $ShownModels.ContainsKey($Model.Name)) {
            $ShownModels[$Model.Name] = $true
            $Help.Add((Format-HelpBlock -Text "Returns  : $($Model.Name) - $($Model.Properties)" -Indent 8))
        }

    }

    $Help.Add('')
    $Help.Add('    .LINK')
    $Help.Add("        $GithubPageUri/site/$($Unit.Category)/$FunctionName.html")
    $Help.Add('#>')

    #EndRegion  [ Help ]

    #Region     [ Code ]

    $Binding = @()
    if ($Merged) { $Binding += "DefaultParameterSetName = 'List'" }
    if ($Unit.IsWrite) { $Binding += 'SupportsShouldProcess = $true'; $Binding += "ConfirmImpact = 'High'" }

    $Code = [System.Collections.Generic.List[string]]::new()
    $Code.Add("function $FunctionName {")
    foreach ($Line in $Help) { $Code.Add($Line) }
    $Code.Add('')
    $Code.Add("    [CmdletBinding($($Binding -join ', '))]")
    $Code.Add('    param (')

    $ParamLines = [System.Collections.Generic.List[string]]::new()

    # A parameter that is in more than one parameter set is only declared once
    $Declared = [ordered]@{}
    foreach ($Member in $Members) {
        $Position = 0
        foreach ($Parameter in $Member.Model.OrderedParameters) {
            $Key = $Parameter.Name.ToLowerInvariant()
            if (-not $Declared.Contains($Key)) { $Declared[$Key] = [System.Collections.Generic.List[object]]::new() }
            $Declared[$Key].Add([PSCustomObject]@{ Member = $Member; Parameter = $Parameter; Position = $(if ($Parameter.In -eq 'path') { $Position++; $Position - 1 }) })
        }
    }

    foreach ($Entries in $Declared.Values) {

        $First  = $Entries[0].Parameter
        $Lines  = [System.Collections.Generic.List[string]]::new()

        foreach ($Entry in $Entries) {

            $SetText = if ($Entry.Member.SetName) { ", ParameterSetName = '$($Entry.Member.SetName)'" } else { '' }

            if ($Entry.Parameter.In -eq 'path') {
                $Lines.Add("        [Parameter(Mandatory = `$true, Position = $($Entry.Position), ValueFromPipelineByPropertyName = `$true$SetText)]")
            }
            else {
                $Lines.Add("        [Parameter(Mandatory = `$$($Entry.Parameter.Mandatory.ToString().ToLower())$SetText)]")
            }

        }

        if ($Entries | Where-Object { $_.Parameter.In -eq 'path' -or ($_.Parameter.Mandatory -and $_.Parameter.PsType -eq '[string]') }) { $Lines.Add('        [ValidateNotNullOrEmpty()]') }
        if ($First.Enum.Count -gt 0) { $Lines.Add("        [ValidateSet($(($First.Enum | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ', '))]") }

        $Lines.Add("        $($First.PsType)`$$($First.Name)")
        $ParamLines.Add(($Lines -join "`n"))

    }

    if ($AnyPaged) {
        $PagedSet = ($Members | Where-Object { $_.Model.IsPaged } | Select-Object -First 1).SetName
        $PagedSetText = if ($PagedSet) { ", ParameterSetName = '$PagedSet'" } else { '' }
        $ParamLines.Add("        [Parameter(Mandatory = `$false$PagedSetText)]`n        [switch]`$AllResults")
    }

    if ($ParamLines.Count -gt 0) { $Code.Add(($ParamLines -join ",`n`n")) }
    $Code.Add('    )')
    $Code.Add('')
    $Code.Add('    begin {')
    $Code.Add('')
    $Code.Add('        $FunctionName   = $MyInvocation.MyCommand.Name')
    $Code.Add('        $ParameterName  = $FunctionName + ''_Parameters'' -replace ''-'',''_''')
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    process {')
    $Code.Add('')
    $Code.Add('        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"')
    $Code.Add('')

    if ($AnyBody) { $Code.Add('        $HasData = $false'); $Code.Add('        $RequestData = $null'); $Code.Add('') }

    if ($Merged) {

        $Code.Add('        switch ($PSCmdlet.ParameterSetName) {')
        foreach ($Member in ($Members | Sort-Object { $_.SetName -ne 'ById' })) {
            $Label = if ($Member.SetName -eq 'List') { 'default' } else { "'$($Member.SetName)'" }
            $Code.Add("            $Label {")
            foreach ($Line in (Get-MemberCode -Member $Member -Pad '                ')) { $Code.Add($Line) }
            $Code.Add('            }')
        }
        $Code.Add('        }')

    }
    else {
        foreach ($Line in (Get-MemberCode -Member $Members[0] -Pad '        ')) { $Code.Add($Line) }
    }

    $Code.Add('')
    $Code.Add('        $InvokeParams = @{')
    $Code.Add("            Method      = '$($Unit.Method)'")
    $Code.Add('            ResourceUri = $ResourceUri')
    $Code.Add('            UriFilter   = $UriParameters')
    if ($AnyPaged) { $Code.Add('            AllResults  = $AllResults') }
    $Code.Add('        }')
    if ($AnyBody)  { $Code.Add('        if ($HasData) { $InvokeParams.Data = $RequestData }') }

    $Code.Add('')
    $Code.Add('        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false')
    $Code.Add('')

    if ($Unit.IsWrite) {
        $Code.Add("        if (`$PSCmdlet.ShouldProcess(`$ResourceUri, `"`$FunctionName ($($Unit.Method))`")) {")
        $Code.Add('            return Invoke-KQMRequest @InvokeParams')
        $Code.Add('        }')
    }
    else {
        $Code.Add('        return Invoke-KQMRequest @InvokeParams')
    }

    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    end {}')
    $Code.Add('')
    $Code.Add('}')

    #EndRegion  [ Code ]

    $FolderPath = Join-Path -Path $PublicPath -ChildPath $Unit.Category
    $FilePath   = Join-Path -Path $FolderPath -ChildPath "$FunctionName.ps1"

    if ($PSCmdlet.ShouldProcess($FilePath, 'Create public function')) {
        if (-not (Test-Path -Path $FolderPath)) { New-Item -Path $FolderPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllText($FilePath, (($Code -join "`n") + "`n"), $Utf8NoBom)
    }

    $GeneratedFiles.Add($FilePath)

}

# Nothing is deleted. Files that are no longer generated (such as functions of an older spec) are moved to the archive folder
# because ModuleBuilder would add every file in the Public folder to the built module
$GeneratedSet = [System.Collections.Generic.HashSet[string]]::new([string[]]@($GeneratedFiles), [System.StringComparer]::OrdinalIgnoreCase)
$StaleFiles   = @(Get-ChildItem -Path $PublicPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object { -not $GeneratedSet.Contains($_.FullName) })

foreach ($StaleFile in $StaleFiles) {

    $ArchiveFile = Join-Path -Path $ArchivePath -ChildPath $StaleFile.FullName.Substring($ModulePath.Length + 1)

    if ($PSCmdlet.ShouldProcess($StaleFile.FullName, "Move to [ $ArchiveFile ]")) {
        New-Item -Path (Split-Path -Path $ArchiveFile -Parent) -ItemType Directory -Force > $null
        Move-Item -Path $StaleFile.FullName -Destination $ArchiveFile -Force
    }

}

if ($StaleFiles.Count) { Write-Verbose " -       - Moved [ $($StaleFiles.Count) ] files that are no longer generated to [ $ArchivePath ]" }

# Folders left empty by the archive step
if (Test-Path -Path $PublicPath) {
    Get-ChildItem -Path $PublicPath -Recurse -Directory | Sort-Object -Property { $_.FullName.Length } -Descending |
        Where-Object { -not (Get-ChildItem -Path $_.FullName -Force) } | ForEach-Object {
            if ($PSCmdlet.ShouldProcess($_.FullName, 'Remove empty folder')) { Remove-Item -Path $_.FullName -Force }
        }
}

#EndRegion  [ Generate Functions ]

#Region     [ Manifest & CSV ]

Write-Verbose " - (5/5) - $(Get-Date -Format MM-dd-HH:mm) - Updating module manifest & endpoints.csv"

$ModuleFileEntries = @(
    foreach ($File in $PrivateFiles) { 'Private/' + (($File.FullName.Substring($ModulePath.Length + 1)) -replace '^Private[\\/]', '' -replace '\\', '/') }
    foreach ($File in (Get-OrdinalSortedItem -Items @($GeneratedFiles) -Key { $_ -replace '\\', '/' })) { 'Public/' + (($File.Substring($PublicPath.Length + 1)) -replace '\\', '/') }
)

$NestedModules      = ($ModuleFileEntries | ForEach-Object { "                    '$_'" }) -join ",`n"
$ExportedFunctions  = (@(Get-OrdinalSortedItem -Items @((@($PrivateFunctions.Name) + @($Units.Function) | Select-Object -Unique))) | ForEach-Object { "        '$_'" }) -join ",`n"

$PrivateAliases = foreach ($File in $PrivateFiles) {
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
    $Defined = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }
    foreach ($Function in $Defined) {
        foreach ($Attribute in $Function.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq 'Alias' }) {
            foreach ($Argument in $Attribute.PositionalArguments) { $Argument.Value }
        }
    }
}

$ExportedAliases = (@(Get-OrdinalSortedItem -Items @($PrivateAliases | Select-Object -Unique)) | ForEach-Object { "        '$_'" }) -join ",`n"

if ($PSCmdlet.ShouldProcess($ManifestPath, 'Update NestedModules, FunctionsToExport, & AliasesToExport')) {

    $Manifest = [System.IO.File]::ReadAllText($ManifestPath)

    $Manifest = [regex]::Replace($Manifest, '(?s)    NestedModules = .*?(?=\r?\n\r?\n    # Functions to export)', "    NestedModules = @(`n$NestedModules`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    FunctionsToExport = .*?(?=\r?\n\r?\n    # Cmdlets to export)', "    FunctionsToExport = @(`n$ExportedFunctions`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    AliasesToExport = .*?(?=\r?\n\r?\n    # List of all modules)', "    AliasesToExport = @(`n$ExportedAliases`n    )")

    [System.IO.File]::WriteAllText($ManifestPath, $Manifest, $Utf8NoBom)

}

# endpoints.csv
$CsvRows = [System.Collections.Generic.List[object]]::new()

foreach ($Function in (Get-OrdinalSortedItem -Items @($PrivateFunctions) -Key { $_.File.FullName -replace '\\', '/' })) {

    $Method = switch -Regex ($Function.Name) {
        '^(Get|Test|Invoke|ConvertTo|Import)-'          { 'GET' }
        '^Remove-'                                      { 'DELETE' }
        default                                         { 'PUT' }
    }

    $CsvRows.Add([PSCustomObject]@{ Category = 'Internal'; EndpointUri = ''; Method = $Method; Function = $Function.Name; Example = 'N/A'; Complete = 'Yes'; Notes = '' })

}

foreach ($Endpoint in (Get-OrdinalSortedItem -Items @($Endpoints) -Key { "$($_.Path)|$($MethodOrder.IndexOf($_.Method))" })) {

    $Notes = [System.Collections.Generic.List[string]]::new()

    if ($Endpoint.SetName) { $Notes.Add("Parameter set $($Endpoint.SetName)") }
    if ($Endpoint.IsWrite) { $Notes.Add('Write') }

    $Example = if ($ExampleMap.ContainsKey($Endpoint.Function)) { $ExampleMap[$Endpoint.Function] } else { '' }

    $CsvRows.Add([PSCustomObject]@{ Category = $Endpoint.Category; EndpointUri = $Endpoint.Path; Method = $Endpoint.Method; Function = $Endpoint.Function; Example = $Example; Complete = 'Yes'; Notes = ($Notes -join '; ') })

}

if ($PSCmdlet.ShouldProcess($CsvPath, 'Update endpoints.csv')) {
    # Written with LF line endings on every platform so that the generated file is identical on Windows, Linux, & macOS
    $CsvText = (@($CsvRows | ConvertTo-Csv -NoTypeInformation -UseQuotes AsNeeded) -join "`n") + "`n"
    [System.IO.File]::WriteAllText($CsvPath, $CsvText, $Utf8NoBom)
}

#EndRegion  [ Manifest & CSV ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$MergedCount    = @($Units | Where-Object { $_.Members.Count -gt 1 }).Count
$WriteCount     = @($Units | Where-Object IsWrite).Count

Write-Output "Generated [ $($Units.Count) ] functions ([ $WriteCount ] write, [ $MergedCount ] combined) across [ $(($Units.Category | Select-Object -Unique).Count) ] categories, tracked [ $($Endpoints.Count) ] endpoints"
