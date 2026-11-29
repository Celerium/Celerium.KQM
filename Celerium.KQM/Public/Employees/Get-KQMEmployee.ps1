function Get-KQMEmployee {
<#
    .SYNOPSIS
        Get a list of employees / Get an employee

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee endpoint (Get a list of employees)

        Gets a list of Employee objects.

        Parameter set [ ById ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee/{id} endpoint (Get an employee)

        Gets an Employee object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the employee to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMEmployee

        Returns the first page (100 items) of the /v1/employee endpoint

    .EXAMPLE
        Get-KQMEmployee -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/employee endpoint

    .EXAMPLE
        Get-KQMEmployee -AllResults

        Returns every item from the /v1/employee endpoint by requesting every page

    .EXAMPLE
        Get-KQMEmployee -Id 1

        Returns the result of the /v1/employee/{id} endpoint

    .NOTES
        Endpoint : GET /v1/employee
        Returns  : EmployeeModel - id (integer/int32), firstName (string), lastName (string), email (string), isActive (boolean), visibility (integer/int32), lastLoginDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/employee/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Employees/Get-KQMEmployee.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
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
                $ResourceUri = "/v1/employee/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/employee'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize' }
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
