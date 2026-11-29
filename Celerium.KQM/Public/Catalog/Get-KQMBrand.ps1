function Get-KQMBrand {
<#
    .SYNOPSIS
        Get a list of brands / Get a brand

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMBrand cmdlet invokes the GET method of the /v1/brand endpoint (Get a list of brands)

        Gets a list of Brand objects with optional filtering for brands modified after a specified date.

        Parameter set [ ById ] - The Get-KQMBrand cmdlet invokes the GET method of the /v1/brand/{id} endpoint (Get a brand)

        Gets a Brand object.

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
        Defines the id of the brand to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMBrand

        Returns the first page (100 items) of the /v1/brand endpoint

    .EXAMPLE
        Get-KQMBrand -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/brand endpoint

    .EXAMPLE
        Get-KQMBrand -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/brand endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMBrand -Id 1

        Returns the result of the /v1/brand/{id} endpoint

    .NOTES
        Endpoint : GET /v1/brand
        Returns  : BrandModel - id (integer/int32), name (string), imageFilename (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/brand/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMBrand.html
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
                $ResourceUri = "/v1/brand/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/brand'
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
