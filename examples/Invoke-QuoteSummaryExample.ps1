<#
.SYNOPSIS
    Summarizes recently modified KQM quotes using the Celerium.KQM module

.DESCRIPTION
    The Invoke-QuoteSummaryExample script finds the quotes that were modified in the last N days
    and shows how many sections & lines each quote has together with the total of its lines.
    Only GET requests are used, nothing is created, changed, or deleted.

    Each quote needs one request for its sections plus one request per section for its lines.
    The KQM API is limited to 60 requests per minute so the number of quotes that are
    processed is capped by the MaxItems parameter (the newest quotes are processed first).

    The line total is the sum of price x quantity of the lines that are not optional or that
    are selected. It does not include discounts, tax, or delivery.

.PARAMETER Days
    Only quotes modified in the last number of days are returned. Defaults to 30.

.PARAMETER MaxItems
    The maximum number of quotes to process. Defaults to 25.

.PARAMETER ExportPath
    Optional path of a CSV file the results are also exported to.

.EXAMPLE
    .\Invoke-QuoteSummaryExample.ps1

    Summarizes up to 25 quotes that were modified in the last 30 days

.EXAMPLE
    .\Invoke-QuoteSummaryExample.ps1 -Days 7 -MaxItems 10 -ExportPath .\Quotes.csv -Verbose

    Summarizes up to 10 quotes that were modified in the last 7 days & exports them to a CSV file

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
        [ValidateRange(1, 3650)]
        [int]$Days = 30,

        [Parameter()]
        [ValidateRange(1, 1000)]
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

    Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Getting quotes modified in the last $Days day(s)"

#Region     [ Quotes ]

    $ModifiedAfter  = (Get-Date).AddDays(-$Days)
    $AllQuotes      = @(Get-KQMQuote -ModifiedAfter $ModifiedAfter -PageSize 100 -AllResults)

    # Newest first so the cap keeps the most recent quotes
    $Quotes = @($AllQuotes | Sort-Object -Property { [datetime]$_.modifiedDate } -Descending | Select-Object -First $MaxItems)

    if ($AllQuotes.Count -gt $Quotes.Count) {
        Write-Warning "Found [ $($AllQuotes.Count) ] quotes but only the newest [ $($Quotes.Count) ] are processed. Use -MaxItems to change this."
    }

#EndRegion  [ Quotes ]

    Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Getting sections & lines"

#Region     [ Sections & Lines ]

    $Results = foreach ($Quote in $Quotes) {

        Write-Verbose "Processing quote [ $($Quote.quoteNumber) ] ($($Quote.id))"

        $Sections   = @(Get-KQMQuoteSection -QuoteId $Quote.id -PageSize 100 -AllResults)
        $Lines      = @(foreach ($Section in $Sections) {
            Get-KQMQuoteLine -QuoteSectionId $Section.id -PageSize 100 -AllResults
        })

        $IncludedLines  = @($Lines | Where-Object { -not $_.isOptional -or $_.isSelected })
        $LineTotal      = [decimal]0
        foreach ($Line in $IncludedLines) {
            $LineTotal += [decimal]$Line.price * [decimal]$Line.quantity
        }

        [PSCustomObject]@{
            Id              = $Quote.id
            QuoteNumber     = $Quote.quoteNumber
            Title           = $Quote.title
            Status          = $Quote.status
            CustomerId      = $Quote.customerID
            ContactName     = $Quote.contactName
            ContactEmail    = $Quote.contactEmail
            ExpiryDate      = $Quote.expiryDate
            ModifiedDate    = $Quote.modifiedDate
            SectionCount    = $Sections.Count
            LineCount       = $Lines.Count
            LineTotal       = $LineTotal
            DeliveryAmount  = $Quote.deliveryAmount
        }

    }

#EndRegion  [ Sections & Lines ]

    Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Done"

#Region     [ Output ]

    if ($ExportPath -and $Results) {
        $Results | Export-Csv -Path $ExportPath -NoTypeInformation
        Write-Verbose "Exported [ $(@($Results).Count) ] quote(s) to [ $ExportPath ]"
    }

    $Results

#EndRegion  [ Output ]

    Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
