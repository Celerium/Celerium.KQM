function Get-KQMQuoteSection {
<#
    .SYNOPSIS
        Get a list of quote sections / Get a quote section

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection endpoint (Get a list of quote sections)

        Gets a list of QuoteSection objects with optional filtering for only those quote sections that belong to a specific Quote by identifier.

        Parameter set [ ById ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection/{id} endpoint (Get a quote section)

        Gets a QuoteSection object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteId
        Returns only the items that belong to the defined quote id

    .PARAMETER Id
        Defines the id of the quote section to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuoteSection

        Returns the first page (100 items) of the /v1/quotesection endpoint

    .EXAMPLE
        Get-KQMQuoteSection -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quotesection endpoint

    .EXAMPLE
        Get-KQMQuoteSection -QuoteId 1 -AllResults

        Returns every item of the /v1/quotesection endpoint that matches the QuoteId filter

    .EXAMPLE
        Get-KQMQuoteSection -Id 1

        Returns the result of the /v1/quotesection/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quotesection
        Returns  : QuoteSectionModel - id (integer/int32), quoteID (integer/int32), type (integer/int32), lineNumber (integer/int32), isMultiChoice (boolean), isSelected (boolean), title (string)
        Endpoint : GET /v1/quotesection/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteSection.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$QuoteId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/quotesection/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quotesection'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteId' = 'quoteID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
