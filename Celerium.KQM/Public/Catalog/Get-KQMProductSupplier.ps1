function Get-KQMProductSupplier {
<#
    .SYNOPSIS
        Get a list of product suppliers / Get a product supplier

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMProductSupplier cmdlet invokes the GET method of the /v1/productsupplier endpoint (Get a list of product suppliers)

        Gets a list of ProductSupplier objects with optional filtering for only those product suppliers that belong to a specific Product identifier and for product suppliers modified after a specified date.

        Parameter set [ ById ] - The Get-KQMProductSupplier cmdlet invokes the GET method of the /v1/productsupplier/{id} endpoint (Get a product supplier)

        Gets a ProductSuplier object.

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

    .PARAMETER ProductId
        Returns only the items that belong to the defined product id

    .PARAMETER Id
        Defines the id of the product supplier to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProductSupplier

        Returns the first page (100 items) of the /v1/productsupplier endpoint

    .EXAMPLE
        Get-KQMProductSupplier -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/productsupplier endpoint

    .EXAMPLE
        Get-KQMProductSupplier -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/productsupplier endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMProductSupplier -Id 1

        Returns the result of the /v1/productsupplier/{id} endpoint

    .NOTES
        Endpoint : GET /v1/productsupplier
        Returns  : ProductSupplierModel - id (integer/int32), productID (integer/int32), supplierID (integer/int32), quantity (integer/int32), cost (number/double), productNumber (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/productsupplier/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductSupplier.html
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
        [int]$ProductId,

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
                $ResourceUri = "/v1/productsupplier/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/productsupplier'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'ProductId' = 'productID' }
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
