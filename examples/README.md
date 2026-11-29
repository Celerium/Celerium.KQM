# Automation & Samples

A place for KQM's user community to learn ways of automating their documentation

Every example only uses read-only (GET) requests, which is all the KQM API offers. The examples cap the number of per-item lookups (`-MaxItems`, default 25) to stay within the KQM rate limit of 60 requests per minute.

Each script needs an API key. Either set the `KQM_API_KEY` environment variable or run `Add-KQMAPIKey` first. The scripts support Windows PowerShell 5.1 and PowerShell 7+ on Windows, Linux, & macOS.

|Script                              |Description                                                                                             |
|------------------------------------|--------------------------------------------------------------------------------------------------------|
|Invoke-CustomerOverviewExample.ps1  |Lists customers with their contact & address counts (optional `-CustomerName` filter & `-ExportPath` CSV)|
|Invoke-QuoteSummaryExample.ps1      |Summarizes quotes modified in the last `-Days` days with section counts & line totals (optional `-ExportPath` CSV)|
|Invoke-ProductCatalogExample.ps1    |Lists products with brand, category, & supplier details (optional `-ManufacturerPartNumber` filter & `-ExportPath` CSV)|
|Invoke-BrandListExample.ps1         |Pulls every brand using `-AllResults` (optional `-Name` wildcard filter, `-ModifiedAfter`, & `-ExportPath` CSV)|

```posh
$env:KQM_API_KEY = 'your-api-key'
.\Invoke-CustomerOverviewExample.ps1 -MaxItems 10
.\Invoke-QuoteSummaryExample.ps1 -Days 7 -ExportPath .\Quotes.csv
.\Invoke-ProductCatalogExample.ps1 -Verbose
.\Invoke-BrandListExample.ps1 -ExportPath .\Brands.csv
```

KQM API documentation:

- [KQM API documentation](https://api.kaseyaquotemanager.com/docs/index.html)
- [Kaseya Quote Manager help center - API](https://help.quotemanager.kaseya.com/help/Content/2-integrate/api.htm)
