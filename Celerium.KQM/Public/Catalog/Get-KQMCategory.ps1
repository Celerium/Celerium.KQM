function Get-KQMCategory {
<#
    .SYNOPSIS
        Get a list of categories / Get a category

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category endpoint (Get a list of categories)

        Gets a list of Category objects.

        Parameter set [ ById ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category/{id} endpoint (Get a category)

        Gets a Category object.

    .PARAMETER Id
        Defines the id of the category to get

    .EXAMPLE
        Get-KQMCategory

        Returns the result of the /v1/category endpoint

    .EXAMPLE
        Get-KQMCategory -Id 1

        Returns the result of the /v1/category/{id} endpoint

    .NOTES
        Endpoint : GET /v1/category
        Returns  : CategoryModel - id (integer/int32), parentID (integer/int32), name (string), type (integer/int32), displayOrder (integer/int32), html (string/html), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/category/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMCategory.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/category/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/category'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
