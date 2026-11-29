function Get-KQMCustomer {
<#
    .SYNOPSIS
        Get a list of customers / Get a customer

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCustomer cmdlet invokes the GET method of the /v1/customer endpoint (Get a list of customers)

        Gets a list of Customer objects with optional filtering for only those customers modified after a specified date.

        Parameter set [ ById ] - The Get-KQMCustomer cmdlet invokes the GET method of the /v1/customer/{id} endpoint (Get a customer)

        Gets a Customer object.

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
        Defines the id of the customer to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMCustomer

        Returns the first page (100 items) of the /v1/customer endpoint

    .EXAMPLE
        Get-KQMCustomer -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/customer endpoint

    .EXAMPLE
        Get-KQMCustomer -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/customer endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMCustomer -Id 1

        Returns the result of the /v1/customer/{id} endpoint

    .NOTES
        Endpoint : GET /v1/customer
        Returns  : CustomerModel - id (integer/int32), accountNumber (string), name (string), ownerEmployeeID (integer/int32), taxNumber (string), billingAddress (string), billingCity (string), billingState (string), billingCountry (string), billingPostalCode (string), priceGroup (integer/int32), hasCreditLimit (boolean), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/customer/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMCustomer.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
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
                $ResourceUri = "/v1/customer/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/customer'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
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
