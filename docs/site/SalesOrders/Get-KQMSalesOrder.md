---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: SalesOrders
HelpUri: https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrder.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMSalesOrder
---

# Get-KQMSalesOrder

## SYNOPSIS

Get a list of sales orders / Get a sales order

## SYNTAX

### List (Default)

```
Get-KQMSalesOrder [-ModifiedAfter <datetime>] [-OrderNumber <string>] [-Page <int>]
 [-PageSize <int>] [-AllResults] [<CommonParameters>]
```

### ById

```
Get-KQMSalesOrder [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder endpoint (Get a list of sales orders)

Gets a list of SalesOrder objects with optional filtering for sales orders that match a specified OrderNumber and sales orders that were modified after a specified date.

Parameter set [ ById ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder/{id} endpoint (Get a sales order)

Gets a SalesOrder object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMSalesOrder
```

Returns the first page (100 items) of the /v1/salesorder endpoint

### EXAMPLE 2

```powershell
Get-KQMSalesOrder -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/salesorder endpoint

### EXAMPLE 3

```powershell
Get-KQMSalesOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults
```

Returns every item of the /v1/salesorder endpoint that matches the ModifiedAfter filter

### EXAMPLE 4

```powershell
Get-KQMSalesOrder -Id 1
```

Returns the result of the /v1/salesorder/{id} endpoint

## PARAMETERS

### -AllResults

Returns all items from the endpoint by requesting every page

The first page is defined by the Page parameter (default 1) & each page contains the number of items
defined by the PageSize parameter (default & maximum 100)

KQM allows 60 requests per minute, large result sets can take a while to return

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Id

Defines the id of the sales order to get

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ModifiedAfter

Returns only the items that were modified after the defined date

Dates are converted to UTC before they are sent to KQM

```yaml
Type: System.DateTime
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -OrderNumber

Returns only the items that match the defined order number

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Page

Defines the page number to return, the first page is 1

Default value: 1

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PageSize

Defines the number of items to return per page

The maximum value is 100, larger values are treated as 100 by KQM

Default value: 100

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /v1/salesorder
Returns  : SalesOrderModel - id (integer/int32), orderNumber (string), reference (string), ownerEmployeeID (integer/int32), customerID (integer/int32), contactFirstName (string), contactLastName (string), contactEmail (string/email), quoteID (integer/int32), status (integer/int32), fulfillmentStatus (integer/int32), entryType (integer/int32), notes (string), deliveryCompany (string), deliveryContact (string), deliveryPhone (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), deliveryAmount (number/double), deliveryTaxRate (number/double), deliveryTax (number/double), paymentSurchargeAmount (number/double), paymentSurchargeTaxRate (number/double), paymentSurchargeTax (number/double), couponDiscount (number/double), ipAddress (string), ipAddressCountry (string), orderDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/salesorder/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrder.html)
