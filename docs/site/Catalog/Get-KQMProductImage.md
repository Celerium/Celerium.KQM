---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Catalog
HelpUri: https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductImage.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMProductImage
---

# Get-KQMProductImage

## SYNOPSIS

Get a list of products images

## SYNTAX

### __AllParameterSets

```
Get-KQMProductImage [[-Page] <int>] [[-PageSize] <int>] [[-ProductId] <int>] [-AllResults]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-KQMProductImage cmdlet invokes the GET method of the /v1/productimage endpoint (Get a list of products images)

Gets a list of ProductImage objects with optional filtering for only those product images of a specific Product by identifier.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMProductImage
```

Returns the first page (100 items) of the /v1/productimage endpoint

### EXAMPLE 2

```powershell
Get-KQMProductImage -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/productimage endpoint

### EXAMPLE 3

```powershell
Get-KQMProductImage -ProductId 1 -AllResults
```

Returns every item of the /v1/productimage endpoint that matches the ProductId filter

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
- Name: (All)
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
- Name: (All)
  Position: 0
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
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ProductId

Returns only the items that belong to the defined product id

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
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

## OUTPUTS

## NOTES

Endpoint : GET /v1/productimage
Returns  : ProductImageModel - productNumber (string), url (string)


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductImage.html)
