function Get-KQMQuoteLine {
<#
    .SYNOPSIS
        Get a list of quote lines / Get a quote line

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline endpoint (Get a list of quote lines)

        Gets a list of QuoteLine objects with optional filtering for only those quote lines that belong to a specific QuoteSection by identifier.

        Parameter set [ ById ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline/{id} endpoint (Get a quote line)

        Gets a QuoteLine object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteSectionId
        Returns only the items that belong to the defined quote section id

    .PARAMETER Id
        Defines the id of the quote line to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuoteLine

        Returns the first page (100 items) of the /v1/quoteline endpoint

    .EXAMPLE
        Get-KQMQuoteLine -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quoteline endpoint

    .EXAMPLE
        Get-KQMQuoteLine -QuoteSectionId 1 -AllResults

        Returns every item of the /v1/quoteline endpoint that matches the QuoteSectionId filter

    .EXAMPLE
        Get-KQMQuoteLine -Id 1

        Returns the result of the /v1/quoteline/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quoteline
        Returns  : QuoteLineModel - id (integer/int32), quoteSectionID (integer/int32), lineNumber (integer/int32), title (string), description (string), productID (integer/int32), productNumber (string), price (number/double), taxRate (number/double), tax (number/double), quantity (integer/int32), isOptional (boolean), isSelected (boolean), isQuantityEditable (boolean), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/quoteline/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteLine.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$QuoteSectionId,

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
                $ResourceUri = "/v1/quoteline/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quoteline'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteSectionId' = 'quoteSectionID' }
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
