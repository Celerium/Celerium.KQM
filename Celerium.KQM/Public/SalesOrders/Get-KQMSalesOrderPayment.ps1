function Get-KQMSalesOrderPayment {
<#
    .SYNOPSIS
        Get a list of sales order payments / Get a sales order payment

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrderPayment cmdlet invokes the GET method of the /v1/salesorderpayment endpoint (Get a list of sales order payments)

        Gets a list of SalesOrderPayment objects with optional filtering for only those sales order payments that belong to a specific SalesOrder by identifier and for sales order payments modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrderPayment cmdlet invokes the GET method of the /v1/salesorderpayment/{id} endpoint (Get a sales order payment)

        Gets a SalesOrderPayment object.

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
        Defines the id of the sales order payment to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrderPayment

        Returns the first page (100 items) of the /v1/salesorderpayment endpoint

    .EXAMPLE
        Get-KQMSalesOrderPayment -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorderpayment endpoint

    .EXAMPLE
        Get-KQMSalesOrderPayment -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorderpayment endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrderPayment -Id 1

        Returns the result of the /v1/salesorderpayment/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorderpayment
        Returns  : SalesOrderPaymentModel - id (integer/int32), salesOrderID (integer/int32), type (integer/int32), amount (number/double), transactionID (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorderpayment/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderPayment.html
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
                $ResourceUri = "/v1/salesorderpayment/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorderpayment'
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
