function Get-KQMSalesOrder {
<#
    .SYNOPSIS
        Get a list of sales orders / Get a sales order

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder endpoint (Get a list of sales orders)

        Gets a list of SalesOrder objects with optional filtering for sales orders that match a specified OrderNumber and sales orders that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder/{id} endpoint (Get a sales order)

        Gets a SalesOrder object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER OrderNumber
        Returns only the items that match the defined order number

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the sales order to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrder

        Returns the first page (100 items) of the /v1/salesorder endpoint

    .EXAMPLE
        Get-KQMSalesOrder -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorder endpoint

    .EXAMPLE
        Get-KQMSalesOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorder endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrder -Id 1

        Returns the result of the /v1/salesorder/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorder
        Returns  : SalesOrderModel - id (integer/int32), orderNumber (string), reference (string), ownerEmployeeID (integer/int32), customerID (integer/int32), contactFirstName (string), contactLastName (string), contactEmail (string/email), quoteID (integer/int32), status (integer/int32), fulfillmentStatus (integer/int32), entryType (integer/int32), notes (string), deliveryCompany (string), deliveryContact (string), deliveryPhone (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), deliveryAmount (number/double), deliveryTaxRate (number/double), deliveryTax (number/double), paymentSurchargeAmount (number/double), paymentSurchargeTaxRate (number/double), paymentSurchargeTax (number/double), couponDiscount (number/double), ipAddress (string), ipAddressCountry (string), orderDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorder/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrder.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$OrderNumber,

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
                $ResourceUri = "/v1/salesorder/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorder'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'OrderNumber' = 'orderNumber'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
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
