---
document type: module
Help Version: 1.0.0.0
HelpInfoUri: 
Locale: en-US
Module Guid: c12789c3-8d8a-4e40-a1f1-7ba1fda4db69
Module Name: Celerium.KQM
PlatyPS schema version: 2024-05-01
title: Celerium.KQM Module
parent: Home
---

# Celerium.KQM Module

## Description

This module provides a PowerShell wrapper for the Kaseya Quote Manager (KQM) REST API (v1). Every endpoint in the KQM OpenAPI spec has a function: GET = Get-KQM*, POST = New-KQM*, PUT & PATCH = Set-KQM*, DELETE = Remove-KQM*. The KQM API is currently read-only so only Get-KQM* functions exist

## Celerium.KQM

### [Add-KQMAPIKey](site/Internal/Add-KQMAPIKey.md)

Sets your API key used to authenticate all API calls

### [Add-KQMBaseURI](site/Internal/Add-KQMBaseURI.md)

Sets the base URI for the KQM API connection

### [ConvertTo-KQMQueryString](site/Internal/ConvertTo-KQMQueryString.md)

Converts uri filter parameters into a query string

### [Export-KQMModuleSettings](site/Internal/Export-KQMModuleSettings.md)

Exports the KQM BaseURI, API, & JSON configuration information to file

### [Get-KQMAPIKey](site/Internal/Get-KQMAPIKey.md)

Gets the KQM API key

### [Get-KQMBaseURI](site/Internal/Get-KQMBaseURI.md)

Shows the KQM base URI

### [Get-KQMBrand](site/Catalog/Get-KQMBrand.md)

Get a list of brands / Get a brand

### [Get-KQMCategory](site/Catalog/Get-KQMCategory.md)

Get a list of categories / Get a category

### [Get-KQMContact](site/Customers/Get-KQMContact.md)

Get a list of contacts / Get a contact

### [Get-KQMCustomer](site/Customers/Get-KQMCustomer.md)

Get a list of customers / Get a customer

### [Get-KQMCustomerAddress](site/Customers/Get-KQMCustomerAddress.md)

Get a list of customer addresses / Get a customer address

### [Get-KQMEmployee](site/Employees/Get-KQMEmployee.md)

Get a list of employees / Get an employee

### [Get-KQMModuleSettings](site/Internal/Get-KQMModuleSettings.md)

Gets the saved KQM configuration settings

### [Get-KQMProduct](site/Catalog/Get-KQMProduct.md)

Get a list of products / Get a product

### [Get-KQMProductImage](site/Catalog/Get-KQMProductImage.md)

Get a list of products images

### [Get-KQMProductSupplier](site/Catalog/Get-KQMProductSupplier.md)

Get a list of product suppliers / Get a product supplier

### [Get-KQMPurchaseOrder](site/PurchaseOrders/Get-KQMPurchaseOrder.md)

Get a list of purchase orders / Get a purchase order

### [Get-KQMPurchaseOrderCost](site/PurchaseOrders/Get-KQMPurchaseOrderCost.md)

Get a list of purchase order costs / Get a purchase order cost

### [Get-KQMPurchaseOrderLine](site/PurchaseOrders/Get-KQMPurchaseOrderLine.md)

Get a list of purchase order lines / Get a purchase order line

### [Get-KQMQuote](site/Quotes/Get-KQMQuote.md)

Get a list of quotes / Get a quote

### [Get-KQMQuoteLine](site/Quotes/Get-KQMQuoteLine.md)

Get a list of quote lines / Get a quote line

### [Get-KQMQuoteSection](site/Quotes/Get-KQMQuoteSection.md)

Get a list of quote sections / Get a quote section

### [Get-KQMSalesOrder](site/SalesOrders/Get-KQMSalesOrder.md)

Get a list of sales orders / Get a sales order

### [Get-KQMSalesOrderLine](site/SalesOrders/Get-KQMSalesOrderLine.md)

Get a list of sales order lines / Get a sales order line

### [Get-KQMSalesOrderPayment](site/SalesOrders/Get-KQMSalesOrderPayment.md)

Get a list of sales order payments / Get a sales order payment

### [Get-KQMSupplier](site/Catalog/Get-KQMSupplier.md)

Get a list of suppliers / Get a supplier

### [Get-KQMUriParameter](site/Internal/Get-KQMUriParameter.md)

Gets the query string parameters from a public function

### [Get-KQMWarehouse](site/Catalog/Get-KQMWarehouse.md)

Get a list of warehouses / Get a warehouse

### [Import-KQMModuleSettings](site/Internal/Import-KQMModuleSettings.md)

Imports the KQM BaseURI, API, & JSON configuration information to the current session

### [Invoke-KQMRequest](site/Internal/Invoke-KQMRequest.md)

Makes an API request to Kaseya Quote Manager (KQM)

### [Remove-KQMAPIKey](site/Internal/Remove-KQMAPIKey.md)

Removes the API key from the global variables

### [Remove-KQMBaseURI](site/Internal/Remove-KQMBaseURI.md)

Removes the KQM base URI global variable

### [Remove-KQMModuleSettings](site/Internal/Remove-KQMModuleSettings.md)

Removes the stored KQM configuration folder

### [Test-KQMAPIKey](site/Internal/Test-KQMAPIKey.md)

Test the KQM API key
