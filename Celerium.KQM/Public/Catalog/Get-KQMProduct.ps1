function Get-KQMProduct {
<#
    .SYNOPSIS
        Get a list of products / Get a product

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMProduct cmdlet invokes the GET method of the /v1/product endpoint (Get a list of products)

        Gets a list of Product objects with optional filtering for only those products that match a specific manufacturer's part numer and for products modified after a specified date.

        Parameter set [ ById ] - The Get-KQMProduct cmdlet invokes the GET method of the /v1/product/{id} endpoint (Get a product)

        Gets a Product object.

    .PARAMETER ManufacturerPartNumber
        Returns only the items that match the defined manufacturer part number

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

    .PARAMETER Id
        Defines the id of the product to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProduct

        Returns the first page (100 items) of the /v1/product endpoint

    .EXAMPLE
        Get-KQMProduct -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/product endpoint

    .EXAMPLE
        Get-KQMProduct -ManufacturerPartNumber 'Example' -AllResults

        Returns every item of the /v1/product endpoint that matches the ManufacturerPartNumber filter

    .EXAMPLE
        Get-KQMProduct -Id 1

        Returns the result of the /v1/product/{id} endpoint

    .NOTES
        Endpoint : GET /v1/product
        Returns  : ProductModel - id (integer/int32), productNumber (string), manufacturerPartNumber (string), type (integer/Enumeration), title (string), brandID (integer/int32), weight (number/double), categoryID (integer/int32), price (number/double), retailPrice (number/double), isHidden (boolean), isActive (boolean), isRecommended (boolean), isSerialized (boolean), isRecurring (boolean), recurringType (integer/int32), url (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/product/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProduct.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$ManufacturerPartNumber,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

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
                $ResourceUri = "/v1/product/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/product'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ManufacturerPartNumber' = 'manufacturerPartNumber'; 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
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
