function Get-KQMSalesOrderLine {
<#
    .SYNOPSIS
        Get a list of sales order lines / Get a sales order line

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline endpoint (Get a list of sales order lines)

        Gets a list of SalesOrderLine objects with optional filtering for only those sales order lines that belong to a specific SalesOrder by identifier and for sales order lines modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline/{id} endpoint (Get a sales order line)

        Gets a SalesOrderLine object.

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

    .PARAMETER SalesOrderId
        Returns only the items that belong to the defined sales order id

    .PARAMETER Id
        Defines the id of the sales order line to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrderLine

        Returns the first page (100 items) of the /v1/salesorderline endpoint

    .EXAMPLE
        Get-KQMSalesOrderLine -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorderline endpoint

    .EXAMPLE
        Get-KQMSalesOrderLine -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorderline endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrderLine -Id 1

        Returns the result of the /v1/salesorderline/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorderline
        Returns  : SalesOrderLineModel - id (integer/int32), salesOrderID (integer/int32), productID (integer/int32), lineNumber (integer/int32), cost (number/double), price (number/double), tax (number/double), taxRate (number/double), quantity (integer/int32), title (string), description (string), unitWeight (number/double), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), serialNumbers (array), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorderline/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderLine.html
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
        [int]$SalesOrderId,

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
                $ResourceUri = "/v1/salesorderline/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorderline'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'SalesOrderId' = 'salesOrderID' }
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
