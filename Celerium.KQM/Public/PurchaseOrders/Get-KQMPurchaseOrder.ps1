function Get-KQMPurchaseOrder {
<#
    .SYNOPSIS
        Get a list of purchase orders / Get a purchase order

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder endpoint (Get a list of purchase orders)

        Gets a list of PurchaseOrder objects with optional filtering for purchase orders that match a specified OrderNumber and purchase orders that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder/{id} endpoint (Get a purchase order)

        Gets a PurchaseOrder object.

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
        Defines the id of the purchase order to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMPurchaseOrder

        Returns the first page (100 items) of the /v1/purchaseorder endpoint

    .EXAMPLE
        Get-KQMPurchaseOrder -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/purchaseorder endpoint

    .EXAMPLE
        Get-KQMPurchaseOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/purchaseorder endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMPurchaseOrder -Id 1

        Returns the result of the /v1/purchaseorder/{id} endpoint

    .NOTES
        Endpoint : GET /v1/purchaseorder
        Returns  : PurchaseOrderModel - id (integer/int32), orderNumber (string), reference (string), supplierID (integer/int32), warehouseID (integer/int32), salesOrderID (integer/int32), type (integer/int32), status (integer/int32), note (string), dueDate (string/date-time), billingCompany (string), billingContact (string), billingAddress (string), billingCity (string), billingState (string), billingPostalCode (string), billingCountry (string), deliveryCompany (string), deliveryContact (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), orderDate (string/date-time), receivedDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/purchaseorder/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrder.html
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
                $ResourceUri = "/v1/purchaseorder/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/purchaseorder'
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
