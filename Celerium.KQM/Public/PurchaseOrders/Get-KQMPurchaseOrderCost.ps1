function Get-KQMPurchaseOrderCost {
<#
    .SYNOPSIS
        Get a list of purchase order costs / Get a purchase order cost

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMPurchaseOrderCost cmdlet invokes the GET method of the /v1/purchaseordercost endpoint (Get a list of purchase order costs)

        Gets a list of PurchaseOrderCost objects with optional filtering for only those purchase order costs that belong to a specific PurchaseOrder by identifier and for purchase order costs modified after a specified date.

        Parameter set [ ById ] - The Get-KQMPurchaseOrderCost cmdlet invokes the GET method of the /v1/purchaseordercost/{id} endpoint (Get a purchase order cost)

        Gets a PurchaseOrderCost object.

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

    .PARAMETER PurchaseOrderId
        Returns only the items that belong to the defined purchase order id

    .PARAMETER Id
        Defines the id of the purchase order cost to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMPurchaseOrderCost

        Returns the first page (100 items) of the /v1/purchaseordercost endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderCost -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/purchaseordercost endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderCost -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/purchaseordercost endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMPurchaseOrderCost -Id 1

        Returns the result of the /v1/purchaseordercost/{id} endpoint

    .NOTES
        Endpoint : GET /v1/purchaseordercost
        Returns  : PurchaseOrderCostModel - id (integer/int32), purchaseOrderID (integer/int32), description (string), amount (number/double), tax (number/double), taxRate (number/double), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/purchaseordercost/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrderCost.html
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
        [int]$PurchaseOrderId,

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
                $ResourceUri = "/v1/purchaseordercost/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/purchaseordercost'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'PurchaseOrderId' = 'purchaseOrderID' }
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
