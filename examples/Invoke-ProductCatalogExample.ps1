<#
.SYNOPSIS
    Shows a read-only product catalog overview using the Celerium.KQM module

.DESCRIPTION
    The Invoke-ProductCatalogExample script lists products and resolves their brand & category
    names (Get-KQMBrand, Get-KQMCategory) as well as their suppliers (Get-KQMProductSupplier,
    Get-KQMSupplier). Only GET requests are used, nothing is created, changed, or deleted.

    The brand & supplier lists are downloaded once (100 per request), the categories are
    downloaded in one request, & each product needs one request for its suppliers. The KQM API
    is limited to 60 requests per minute so the number of products that are processed is capped
    by the MaxItems parameter.

.PARAMETER ManufacturerPartNumber
    Optional manufacturer part number. Only products with this part number are returned.

.PARAMETER MaxItems
    The maximum number of products to process. Defaults to 25.

.PARAMETER ExportPath
    Optional path of a CSV file the results are also exported to.

.EXAMPLE
    .\Invoke-ProductCatalogExample.ps1

    Shows the first 25 products with their brand, category, & supplier information

.EXAMPLE
    .\Invoke-ProductCatalogExample.ps1 -ManufacturerPartNumber 'ABC-123' -ExportPath .\Products.csv -Verbose

    Finds the products with the part number ABC-123 & exports them to a CSV file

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
        [string]$ManufacturerPartNumber,

        [Parameter()]
        [ValidateRange(1, 100)]
        [int]$MaxItems = 25,

        [Parameter()]
        [string]$ExportPath
    )

#EndRegion  [ Parameters ]

    Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
    Write-Verbose " - (0/4) - $(Get-Date -Format MM-dd-HH:mm) - Setting up prerequisites"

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

    Write-Verbose " - (1/4) - $(Get-Date -Format MM-dd-HH:mm) - Getting products"

#Region     [ Products ]

    if ($ManufacturerPartNumber) {
        $Products = @(Get-KQMProduct -ManufacturerPartNumber $ManufacturerPartNumber -PageSize $MaxItems | Select-Object -First $MaxItems)
    }
    else {
        $Products = @(Get-KQMProduct -PageSize $MaxItems | Select-Object -First $MaxItems)
    }

    Write-Verbose "Found [ $($Products.Count) ] product(s) to process"

#EndRegion  [ Products ]

    Write-Verbose " - (2/4) - $(Get-Date -Format MM-dd-HH:mm) - Getting brands, categories, & suppliers"

#Region     [ Lookups ]

    $BrandNames     = @{}
    $CategoryNames  = @{}
    $SupplierNames  = @{}

    if ($Products.Count -gt 0) {

        foreach ($Brand in @(Get-KQMBrand -PageSize 100 -AllResults)) {
            $BrandNames[[int]$Brand.id] = $Brand.name
        }

        foreach ($Category in @(Get-KQMCategory)) {
            $CategoryNames[[int]$Category.id] = $Category.name
        }

        foreach ($Supplier in @(Get-KQMSupplier -PageSize 100 -AllResults)) {
            $SupplierNames[[int]$Supplier.id] = $Supplier.name
        }

    }

#EndRegion  [ Lookups ]

    Write-Verbose " - (3/4) - $(Get-Date -Format MM-dd-HH:mm) - Getting product suppliers"

#Region     [ Product Suppliers ]

    $Results = foreach ($Product in $Products) {

        Write-Verbose "Processing product [ $($Product.productNumber) ] ($($Product.id))"

        $ProductSuppliers = @(Get-KQMProductSupplier -ProductId $Product.id -PageSize 100 -AllResults)

        $Suppliers = foreach ($ProductSupplier in $ProductSuppliers) {
            $SupplierName = $SupplierNames[[int]$ProductSupplier.supplierID]
            if ($SupplierName) { $SupplierName } else { "Supplier $($ProductSupplier.supplierID)" }
        }

        $LowestCost = $null
        $TotalStock = 0
        foreach ($ProductSupplier in $ProductSuppliers) {
            if ($null -ne $ProductSupplier.cost -and ($null -eq $LowestCost -or $ProductSupplier.cost -lt $LowestCost)) {
                $LowestCost = $ProductSupplier.cost
            }
            $TotalStock += [int]$ProductSupplier.quantity
        }

        [PSCustomObject]@{
            Id                      = $Product.id
            ProductNumber           = $Product.productNumber
            ManufacturerPartNumber  = $Product.manufacturerPartNumber
            Title                   = $Product.title
            Brand                   = $BrandNames[[int]$Product.brandID]
            Category                = $CategoryNames[[int]$Product.categoryID]
            Price                   = $Product.price
            RetailPrice             = $Product.retailPrice
            IsActive                = $Product.isActive
            SupplierCount           = $ProductSuppliers.Count
            Suppliers               = @($Suppliers) -join '; '
            LowestSupplierCost      = $LowestCost
            TotalSupplierStock      = $TotalStock
        }

    }

#EndRegion  [ Product Suppliers ]

    Write-Verbose " - (4/4) - $(Get-Date -Format MM-dd-HH:mm) - Done"

#Region     [ Output ]

    if ($ExportPath -and $Results) {
        $Results | Export-Csv -Path $ExportPath -NoTypeInformation
        Write-Verbose "Exported [ $(@($Results).Count) ] product(s) to [ $ExportPath ]"
    }

    $Results

#EndRegion  [ Output ]

    Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
