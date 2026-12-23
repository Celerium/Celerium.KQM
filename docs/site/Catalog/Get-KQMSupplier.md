---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Catalog
HelpUri: https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMSupplier.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMSupplier
---

# Get-KQMSupplier

## SYNOPSIS

Get a list of suppliers / Get a supplier

## SYNTAX

### List (Default)

```
Get-KQMSupplier [-ModifiedAfter <datetime>] [-Page <int>] [-PageSize <int>] [-AllResults]
 [<CommonParameters>]
```

### ById

```
Get-KQMSupplier [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMSupplier cmdlet invokes the GET method of the /v1/supplier endpoint (Get a list of suppliers)

Gets a list of Supplier objects with optional filtering for suppliers that were modified after a specified date.

Parameter set [ ById ] - The Get-KQMSupplier cmdlet invokes the GET method of the /v1/supplier/{id} endpoint (Get a supplier)

Get a Supplier object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMSupplier
```

Returns the first page (100 items) of the /v1/supplier endpoint

### EXAMPLE 2

```powershell
Get-KQMSupplier -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/supplier endpoint

### EXAMPLE 3

```powershell
Get-KQMSupplier -ModifiedAfter (Get-Date).AddDays(-30) -AllResults
```

Returns every item of the /v1/supplier endpoint that matches the ModifiedAfter filter

### EXAMPLE 4

```powershell
Get-KQMSupplier -Id 1
```

Returns the result of the /v1/supplier/{id} endpoint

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

Defines the id of the supplier to get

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

Endpoint : GET /v1/supplier
Returns  : SupplierModel - id (integer/int32), accountNumber (string), name (string), isOnline (boolean), onlineETA (string/date-time), email (string/email), note (string), createDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/supplier/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMSupplier.html)
