<#
.SYNOPSIS
    Shows a read-only overview of KQM customers using the Celerium.KQM module

.DESCRIPTION
    The Invoke-CustomerOverviewExample script lists customers together with the number
    of contacts and addresses each customer has. Only GET requests are used, nothing
    is created, changed, or deleted.

    Each customer needs two extra requests (contacts & addresses). The KQM API is limited
    to 60 requests per minute so the number of customers that are processed is capped
    by the MaxItems parameter.

.PARAMETER CustomerName
    Optional filter that is applied client side. Only customers whose name contains
    this text are returned (case-insensitive). Without it the first MaxItems customers
    are returned.

    When used, every customer is downloaded (100 per request) before the filter is applied.

.PARAMETER MaxItems
    The maximum number of customers to process. Defaults to 25.

.PARAMETER ExportPath
    Optional path of a CSV file the results are also exported to.

.EXAMPLE
    .\Invoke-CustomerOverviewExample.ps1

    Shows the contact & address count of the first 25 customers using the already configured API key

.EXAMPLE
    .\Invoke-CustomerOverviewExample.ps1 -CustomerName 'Contoso' -MaxItems 10 -ExportPath .\Customers.csv -Verbose

    Finds customers with Contoso in their name, shows the first 10, & exports them to a CSV file

.NOTES
    Requires an API key. Either set the KQM_API_KEY environment variable or run Add-KQMAPIKey first.

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://github.com/Celerium/Celerium.KQM
#>

#Requires -Version 5.1

#Region     [ Parameters ]

    [CmdletBinding()]
    param (
        [Parameter()]
        [string]$CustomerName,

        [Parameter()]
        [ValidateRange(1, 100)]
        [int]$MaxItems = 25,

        [Parameter()]
        [string]$ExportPath
    )

#EndRegion  [ Parameters ]

    Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
    Write-Verbose " - (0/3) - $(Get-Date -Format MM-dd-HH:mm) - Setting up prerequisites"

#Region     [ Prerequisites ]

    if (-not (Get-Module -Name Celerium.KQM)) {
        Import-Module -Name Celerium.KQM -ErrorAction Stop -Verbose:$false
    }

    if (-not (Get-KQMAPIKey -WarningAction SilentlyContinue)) {
        if ($env:KQM_API_KEY) {
            Add-KQMAPIKey -ApiKey $env:KQM_API_KEY
        }
        else {
            throw 'No KQM API key found. Set the KQM_API_KEY environment variable or run Add-KQMAPIKey before running this script.'
        }
    }

#EndRegion  [ Prerequisites ]

    Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Getting customers"

#Region     [ Customers ]

    if ($CustomerName) {
        $NamePattern = '*{0}*' -f [System.Management.Automation.WildcardPattern]::Escape($CustomerName)
        $Customers = @(Get-KQMCustomer -PageSize 100 -AllResults | Where-Object { $_.name -like $NamePattern } | Select-Object -First $MaxItems)
    }
    else {
        $Customers = @(Get-KQMCustomer -PageSize $MaxItems | Select-Object -First $MaxItems)
    }

    Write-Verbose "Found [ $($Customers.Count) ] customer(s) to process"

#EndRegion  [ Customers ]

    Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Counting contacts & addresses"

#Region     [ Contacts & Addresses ]

    $Results = foreach ($Customer in $Customers) {

        Write-Verbose "Processing customer [ $($Customer.name) ] ($($Customer.id))"

        $Contacts   = @(Get-KQMContact -CustomerId $Customer.id -PageSize 100 -AllResults)
        $Addresses  = @(Get-KQMCustomerAddress -CustomerId $Customer.id -PageSize 100 -AllResults)

        [PSCustomObject]@{
            Id              = $Customer.id
            AccountNumber   = $Customer.accountNumber
            Name            = $Customer.name
            BillingCity     = $Customer.billingCity
            BillingState    = $Customer.billingState
            BillingCountry  = $Customer.billingCountry
            ContactCount    = $Contacts.Count
            AddressCount    = $Addresses.Count
            ModifiedDate    = $Customer.modifiedDate
        }

    }

#EndRegion  [ Contacts & Addresses ]

    Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Done"

#Region     [ Output ]

    if ($ExportPath -and $Results) {
        $Results | Export-Csv -Path $ExportPath -NoTypeInformation
        Write-Verbose "Exported [ $(@($Results).Count) ] customer(s) to [ $ExportPath ]"
    }

    $Results

#EndRegion  [ Output ]

    Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
