---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Quotes
HelpUri: https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteSection.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMQuoteSection
---

# Get-KQMQuoteSection

## SYNOPSIS

Get a list of quote sections / Get a quote section

## SYNTAX

### List (Default)

```
Get-KQMQuoteSection [-Page <int>] [-PageSize <int>] [-QuoteId <int>] [-AllResults]
 [<CommonParameters>]
```

### ById

```
Get-KQMQuoteSection [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection endpoint (Get a list of quote sections)

Gets a list of QuoteSection objects with optional filtering for only those quote sections that belong to a specific Quote by identifier.

Parameter set [ ById ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection/{id} endpoint (Get a quote section)

Gets a QuoteSection object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMQuoteSection
```

Returns the first page (100 items) of the /v1/quotesection endpoint

### EXAMPLE 2

```powershell
Get-KQMQuoteSection -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/quotesection endpoint

### EXAMPLE 3

```powershell
Get-KQMQuoteSection -QuoteId 1 -AllResults
```

Returns every item of the /v1/quotesection endpoint that matches the QuoteId filter

### EXAMPLE 4

```powershell
Get-KQMQuoteSection -Id 1
```

Returns the result of the /v1/quotesection/{id} endpoint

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

Defines the id of the quote section to get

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

### -QuoteId

Returns only the items that belong to the defined quote id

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

Endpoint : GET /v1/quotesection
Returns  : QuoteSectionModel - id (integer/int32), quoteID (integer/int32), type (integer/int32), lineNumber (integer/int32), isMultiChoice (boolean), isSelected (boolean), title (string)
Endpoint : GET /v1/quotesection/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteSection.html)
