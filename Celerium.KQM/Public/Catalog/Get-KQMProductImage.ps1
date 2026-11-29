function Get-KQMProductImage {
<#
    .SYNOPSIS
        Get a list of products images

    .DESCRIPTION
        The Get-KQMProductImage cmdlet invokes the GET method of the /v1/productimage endpoint (Get a list of products images)

        Gets a list of ProductImage objects with optional filtering for only those product images of a specific Product by identifier.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER ProductId
        Returns only the items that belong to the defined product id

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProductImage

        Returns the first page (100 items) of the /v1/productimage endpoint

    .EXAMPLE
        Get-KQMProductImage -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/productimage endpoint

    .EXAMPLE
        Get-KQMProductImage -ProductId 1 -AllResults

        Returns every item of the /v1/productimage endpoint that matches the ProductId filter

    .NOTES
        Endpoint : GET /v1/productimage
        Returns  : ProductImageModel - productNumber (string), url (string)

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductImage.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [int]$ProductId,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = '/v1/productimage'
        $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'ProductId' = 'productID' }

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
