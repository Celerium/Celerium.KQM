---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: PurchaseOrders
HelpUri: https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrder.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMPurchaseOrder
---

# Get-KQMPurchaseOrder

## SYNOPSIS

Get a list of purchase orders / Get a purchase order

## SYNTAX

### List (Default)

```
Get-KQMPurchaseOrder [-ModifiedAfter <datetime>] [-OrderNumber <string>] [-Page <int>]
 [-PageSize <int>] [-AllResults] [<CommonParameters>]
```

### ById

```
Get-KQMPurchaseOrder [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder endpoint (Get a list of purchase orders)

Gets a list of PurchaseOrder objects with optional filtering for purchase orders that match a specified OrderNumber and purchase orders that were modified after a specified date.

Parameter set [ ById ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder/{id} endpoint (Get a purchase order)

Gets a PurchaseOrder object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMPurchaseOrder
```

Returns the first page (100 items) of the /v1/purchaseorder endpoint

### EXAMPLE 2

```powershell
Get-KQMPurchaseOrder -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/purchaseorder endpoint

### EXAMPLE 3

```powershell
Get-KQMPurchaseOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults
```

Returns every item of the /v1/purchaseorder endpoint that matches the ModifiedAfter filter

### EXAMPLE 4

```powershell
Get-KQMPurchaseOrder -Id 1
```

Returns the result of the /v1/purchaseorder/{id} endpoint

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

Defines the id of the purchase order to get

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

Endpoint : GET /v1/purchaseorder
Returns  : PurchaseOrderModel - id (integer/int32), orderNumber (string), reference (string), supplierID (integer/int32), warehouseID (integer/int32), salesOrderID (integer/int32), type (integer/int32), status (integer/int32), note (string), dueDate (string/date-time), billingCompany (string), billingContact (string), billingAddress (string), billingCity (string), billingState (string), billingPostalCode (string), billingCountry (string), deliveryCompany (string), deliveryContact (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), orderDate (string/date-time), receivedDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/purchaseorder/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrder.html)
