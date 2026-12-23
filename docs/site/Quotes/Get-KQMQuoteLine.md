---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Quotes
HelpUri: https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteLine.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMQuoteLine
---

# Get-KQMQuoteLine

## SYNOPSIS

Get a list of quote lines / Get a quote line

## SYNTAX

### List (Default)

```
Get-KQMQuoteLine [-Page <int>] [-PageSize <int>] [-QuoteSectionId <int>] [-AllResults]
 [<CommonParameters>]
```

### ById

```
Get-KQMQuoteLine [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline endpoint (Get a list of quote lines)

Gets a list of QuoteLine objects with optional filtering for only those quote lines that belong to a specific QuoteSection by identifier.

Parameter set [ ById ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline/{id} endpoint (Get a quote line)

Gets a QuoteLine object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMQuoteLine
```

Returns the first page (100 items) of the /v1/quoteline endpoint

### EXAMPLE 2

```powershell
Get-KQMQuoteLine -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/quoteline endpoint

### EXAMPLE 3

```powershell
Get-KQMQuoteLine -QuoteSectionId 1 -AllResults
```

Returns every item of the /v1/quoteline endpoint that matches the QuoteSectionId filter

### EXAMPLE 4

```powershell
Get-KQMQuoteLine -Id 1
```

Returns the result of the /v1/quoteline/{id} endpoint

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

Defines the id of the quote line to get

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

### -QuoteSectionId

Returns only the items that belong to the defined quote section id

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

Endpoint : GET /v1/quoteline
Returns  : QuoteLineModel - id (integer/int32), quoteSectionID (integer/int32), lineNumber (integer/int32), title (string), description (string), productID (integer/int32), productNumber (string), price (number/double), taxRate (number/double), tax (number/double), quantity (integer/int32), isOptional (boolean), isSelected (boolean), isQuantityEditable (boolean), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/quoteline/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteLine.html)
