function Get-KQMCustomerAddress {
<#
    .SYNOPSIS
        Get a list of customer addresses / Get a customer address

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCustomerAddress cmdlet invokes the GET method of the /v1/customeraddress endpoint (Get a list of customer addresses)

        Gets a list of CustomerAddress objects with optional filtering for only those customer addresses that belong to a specific Customer and for customer addresses modified after a specified date.

        Parameter set [ ById ] - The Get-KQMCustomerAddress cmdlet invokes the GET method of the /v1/customeraddress/{id} endpoint (Get a customer address)

        Gets a CustomerAddress object.

    .PARAMETER CustomerId
        Returns only the items that belong to the defined customer id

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
        Defines the id of the customer address to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMCustomerAddress

        Returns the first page (100 items) of the /v1/customeraddress endpoint

    .EXAMPLE
        Get-KQMCustomerAddress -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/customeraddress endpoint

    .EXAMPLE
        Get-KQMCustomerAddress -CustomerId 1 -AllResults

        Returns every item of the /v1/customeraddress endpoint that matches the CustomerId filter

    .EXAMPLE
        Get-KQMCustomerAddress -Id 1

        Returns the result of the /v1/customeraddress/{id} endpoint

    .NOTES
        Endpoint : GET /v1/customeraddress
        Returns  : CustomerAddressModel - id (integer/int32), customerID (integer/int32), contactName (string), address (string), city (string), state (string), country (string), postalCode (string), deliveryInstruction (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/customeraddress/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMCustomerAddress.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$CustomerId,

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
                $ResourceUri = "/v1/customeraddress/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/customeraddress'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'CustomerId' = 'customerID'; 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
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
