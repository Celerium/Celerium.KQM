function Get-KQMQuote {
<#
    .SYNOPSIS
        Get a list of quotes / Get a quote

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuote cmdlet invokes the GET method of the /v1/quote endpoint (Get a list of quotes)

        Gets a list of Quote objects with optional filtering for quotes that match a specified QuoteNumber and quotes that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMQuote cmdlet invokes the GET method of the /v1/quote/{id} endpoint (Get a quote)

        Gets a Quote object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteNumber
        Returns only the items that match the defined quote number

    .PARAMETER Id
        Defines the id of the quote to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuote

        Returns the first page (100 items) of the /v1/quote endpoint

    .EXAMPLE
        Get-KQMQuote -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quote endpoint

    .EXAMPLE
        Get-KQMQuote -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/quote endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMQuote -Id 1

        Returns the result of the /v1/quote/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quote
        Returns  : QuoteModel - id (integer/int32), salesOrderId (integer/int32), code (string), quoteNumber (string), title (string), status (integer/int32), privateNote (string), ownerEmployeeID (integer/int32), customerID (integer/int32), contactName (string), contactEmail (string/email), deliveryType (integer/int32), deliveryCompany (string), deliveryContact (string), deliveryPhone (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), deliveryAmount (number/double), deliveryTax (number/double), deliveryTaxRate (number/double), autotaskQuoteID (integer/int32), autotaskOpportunityID (integer/int32), autotaskOrganizationID (integer/int32), expiryDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/quote/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuote.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$QuoteNumber,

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
                $ResourceUri = "/v1/quote/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quote'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteNumber' = 'quoteNumber' }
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
