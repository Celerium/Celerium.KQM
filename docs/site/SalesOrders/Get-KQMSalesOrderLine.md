---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: SalesOrders
HelpUri: https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderLine.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMSalesOrderLine
---

# Get-KQMSalesOrderLine

## SYNOPSIS

Get a list of sales order lines / Get a sales order line

## SYNTAX

### List (Default)

```
Get-KQMSalesOrderLine [-ModifiedAfter <datetime>] [-Page <int>] [-PageSize <int>]
 [-SalesOrderId <int>] [-AllResults] [<CommonParameters>]
```

### ById

```
Get-KQMSalesOrderLine [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline endpoint (Get a list of sales order lines)

Gets a list of SalesOrderLine objects with optional filtering for only those sales order lines that belong to a specific SalesOrder by identifier and for sales order lines modified after a specified date.

Parameter set [ ById ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline/{id} endpoint (Get a sales order line)

Gets a SalesOrderLine object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMSalesOrderLine
```

Returns the first page (100 items) of the /v1/salesorderline endpoint

### EXAMPLE 2

```powershell
Get-KQMSalesOrderLine -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/salesorderline endpoint

### EXAMPLE 3

```powershell
Get-KQMSalesOrderLine -ModifiedAfter (Get-Date).AddDays(-30) -AllResults
```

Returns every item of the /v1/salesorderline endpoint that matches the ModifiedAfter filter

### EXAMPLE 4

```powershell
Get-KQMSalesOrderLine -Id 1
```

Returns the result of the /v1/salesorderline/{id} endpoint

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

Defines the id of the sales order line to get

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

### -SalesOrderId

Returns only the items that belong to the defined sales order id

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

Endpoint : GET /v1/salesorderline
Returns  : SalesOrderLineModel - id (integer/int32), salesOrderID (integer/int32), productID (integer/int32), lineNumber (integer/int32), cost (number/double), price (number/double), tax (number/double), taxRate (number/double), quantity (integer/int32), title (string), description (string), unitWeight (number/double), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), serialNumbers (array), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/salesorderline/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderLine.html)
