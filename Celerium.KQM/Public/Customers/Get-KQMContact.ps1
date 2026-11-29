function Get-KQMContact {
<#
    .SYNOPSIS
        Get a list of contacts / Get a contact

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMContact cmdlet invokes the GET method of the /v1/contact endpoint (Get a list of contacts)

        Gets a list of Contact objects with optional filtering for only those contacts that belong to a specific Customer and for contacts modified after a specified date.

        Parameter set [ ById ] - The Get-KQMContact cmdlet invokes the GET method of the /v1/contact/{id} endpoint (Get a contact)

        Gets a Contact object.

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
        Defines the id of the contact to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMContact

        Returns the first page (100 items) of the /v1/contact endpoint

    .EXAMPLE
        Get-KQMContact -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/contact endpoint

    .EXAMPLE
        Get-KQMContact -CustomerId 1 -AllResults

        Returns every item of the /v1/contact endpoint that matches the CustomerId filter

    .EXAMPLE
        Get-KQMContact -Id 1

        Returns the result of the /v1/contact/{id} endpoint

    .NOTES
        Endpoint : GET /v1/contact
        Returns  : ContactModel - id (integer/int32), customerID (integer/int32), email (string/email), firstName (string), lastName (string), phone (string), mobile (string), autoSendInvoice (boolean), inviteDate (string/date-time), lastLoginDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/contact/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMContact.html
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
                $ResourceUri = "/v1/contact/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/contact'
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
