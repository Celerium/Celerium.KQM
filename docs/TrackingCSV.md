---
title: Tracking CSV
parent: Home
nav_order: 2
---

# Tracking CSV

When updating the documentation for this project, the tracking CSV plays a huge part in organizing of the markdown documents. Any new functions or endpoints should be added to the tracking CSV when publishing an updated module or documentation version.

{: .warning }
I recommend downloading the CSV from the link provided rather then viewing the table below.

[Tracking CSV](https://github.com/Celerium/Celerium.KQM/blob/main/docs/endpoints.csv)

---

## CSV markdown table

|Category|EndpointUri|Method|Function|Example|Complete|Notes|
|--------|-----------|------|--------|-------|--------|-----|
|Internal||GET|ConvertTo-KQMQueryString|N/A|Yes||
|Internal||GET|Get-KQMUriParameter|N/A|Yes||
|Internal||GET|Invoke-KQMRequest|N/A|Yes||
|Internal||PUT|Add-KQMAPIKey|N/A|Yes||
|Internal||GET|Get-KQMAPIKey|N/A|Yes||
|Internal||DELETE|Remove-KQMAPIKey|N/A|Yes||
|Internal||GET|Test-KQMAPIKey|N/A|Yes||
|Internal||PUT|Add-KQMBaseURI|N/A|Yes||
|Internal||GET|Get-KQMBaseURI|N/A|Yes||
|Internal||DELETE|Remove-KQMBaseURI|N/A|Yes||
|Internal||PUT|Export-KQMModuleSettings|N/A|Yes||
|Internal||GET|Get-KQMModuleSettings|N/A|Yes||
|Internal||GET|Import-KQMModuleSettings|N/A|Yes||
|Internal||DELETE|Remove-KQMModuleSettings|N/A|Yes||
|Catalog|/v1/brand/{id}|GET|Get-KQMBrand|Invoke-BrandListExample|Yes|Parameter set ById|
|Catalog|/v1/brand|GET|Get-KQMBrand|Invoke-BrandListExample|Yes|Parameter set List|
|Catalog|/v1/category/{id}|GET|Get-KQMCategory|Invoke-ProductCatalogExample|Yes|Parameter set ById|
|Catalog|/v1/category|GET|Get-KQMCategory|Invoke-ProductCatalogExample|Yes|Parameter set List|
|Customers|/v1/contact/{id}|GET|Get-KQMContact|Invoke-CustomerOverviewExample|Yes|Parameter set ById|
|Customers|/v1/contact|GET|Get-KQMContact|Invoke-CustomerOverviewExample|Yes|Parameter set List|
|Customers|/v1/customer/{id}|GET|Get-KQMCustomer|Invoke-CustomerOverviewExample|Yes|Parameter set ById|
|Customers|/v1/customeraddress/{id}|GET|Get-KQMCustomerAddress|Invoke-CustomerOverviewExample|Yes|Parameter set ById|
|Customers|/v1/customeraddress|GET|Get-KQMCustomerAddress|Invoke-CustomerOverviewExample|Yes|Parameter set List|
|Customers|/v1/customer|GET|Get-KQMCustomer|Invoke-CustomerOverviewExample|Yes|Parameter set List|
|Employees|/v1/employee/{id}|GET|Get-KQMEmployee||Yes|Parameter set ById|
|Employees|/v1/employee|GET|Get-KQMEmployee||Yes|Parameter set List|
|Catalog|/v1/product/{id}|GET|Get-KQMProduct|Invoke-ProductCatalogExample|Yes|Parameter set ById|
|Catalog|/v1/productimage|GET|Get-KQMProductImage||Yes||
|Catalog|/v1/productsupplier/{id}|GET|Get-KQMProductSupplier|Invoke-ProductCatalogExample|Yes|Parameter set ById|
|Catalog|/v1/productsupplier|GET|Get-KQMProductSupplier|Invoke-ProductCatalogExample|Yes|Parameter set List|
|Catalog|/v1/product|GET|Get-KQMProduct|Invoke-ProductCatalogExample|Yes|Parameter set List|
|PurchaseOrders|/v1/purchaseorder/{id}|GET|Get-KQMPurchaseOrder||Yes|Parameter set ById|
|PurchaseOrders|/v1/purchaseordercost/{id}|GET|Get-KQMPurchaseOrderCost||Yes|Parameter set ById|
|PurchaseOrders|/v1/purchaseordercost|GET|Get-KQMPurchaseOrderCost||Yes|Parameter set List|
|PurchaseOrders|/v1/purchaseorderline/{id}|GET|Get-KQMPurchaseOrderLine||Yes|Parameter set ById|
|PurchaseOrders|/v1/purchaseorderline|GET|Get-KQMPurchaseOrderLine||Yes|Parameter set List|
|PurchaseOrders|/v1/purchaseorder|GET|Get-KQMPurchaseOrder||Yes|Parameter set List|
|Quotes|/v1/quote/{id}|GET|Get-KQMQuote|Invoke-QuoteSummaryExample|Yes|Parameter set ById|
|Quotes|/v1/quoteline/{id}|GET|Get-KQMQuoteLine|Invoke-QuoteSummaryExample|Yes|Parameter set ById|
|Quotes|/v1/quoteline|GET|Get-KQMQuoteLine|Invoke-QuoteSummaryExample|Yes|Parameter set List|
|Quotes|/v1/quotesection/{id}|GET|Get-KQMQuoteSection|Invoke-QuoteSummaryExample|Yes|Parameter set ById|
|Quotes|/v1/quotesection|GET|Get-KQMQuoteSection|Invoke-QuoteSummaryExample|Yes|Parameter set List|
|Quotes|/v1/quote|GET|Get-KQMQuote|Invoke-QuoteSummaryExample|Yes|Parameter set List|
|SalesOrders|/v1/salesorder/{id}|GET|Get-KQMSalesOrder||Yes|Parameter set ById|
|SalesOrders|/v1/salesorderline/{id}|GET|Get-KQMSalesOrderLine||Yes|Parameter set ById|
|SalesOrders|/v1/salesorderline|GET|Get-KQMSalesOrderLine||Yes|Parameter set List|
|SalesOrders|/v1/salesorderpayment/{id}|GET|Get-KQMSalesOrderPayment||Yes|Parameter set ById|
|SalesOrders|/v1/salesorderpayment|GET|Get-KQMSalesOrderPayment||Yes|Parameter set List|
|SalesOrders|/v1/salesorder|GET|Get-KQMSalesOrder||Yes|Parameter set List|
|Catalog|/v1/supplier/{id}|GET|Get-KQMSupplier|Invoke-ProductCatalogExample|Yes|Parameter set ById|
|Catalog|/v1/supplier|GET|Get-KQMSupplier|Invoke-ProductCatalogExample|Yes|Parameter set List|
|Catalog|/v1/warehouse/{id}|GET|Get-KQMWarehouse||Yes|Parameter set ById|
|Catalog|/v1/warehouse|GET|Get-KQMWarehouse||Yes|Parameter set List|
