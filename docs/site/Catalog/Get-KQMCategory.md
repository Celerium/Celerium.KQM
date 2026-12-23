---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Catalog
HelpUri: https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMCategory.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMCategory
---

# Get-KQMCategory

## SYNOPSIS

Get a list of categories / Get a category

## SYNTAX

### List (Default)

```
Get-KQMCategory [<CommonParameters>]
```

### ById

```
Get-KQMCategory [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category endpoint (Get a list of categories)

Gets a list of Category objects.

Parameter set [ ById ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category/{id} endpoint (Get a category)

Gets a Category object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMCategory
```

Returns the result of the /v1/category endpoint

### EXAMPLE 2

```powershell
Get-KQMCategory -Id 1
```

Returns the result of the /v1/category/{id} endpoint

## PARAMETERS

### -Id

Defines the id of the category to get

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

Endpoint : GET /v1/category
Returns  : CategoryModel - id (integer/int32), parentID (integer/int32), name (string), type (integer/int32), displayOrder (integer/int32), html (string/html), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/category/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMCategory.html)
