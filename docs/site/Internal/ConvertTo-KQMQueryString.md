---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/ConvertTo-KQMQueryString.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: ConvertTo-KQMQueryString
---

# ConvertTo-KQMQueryString

## SYNOPSIS

Converts uri filter parameters into a query string

## SYNTAX

### __AllParameterSets

```
ConvertTo-KQMQueryString [[-UriFilter] <hashtable>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The ConvertTo-KQMQueryString cmdlet converts & formats a hashtable
of parameters into a url encoded query string that is later appended to
the resource uri of an API call

This is an internal helper function that is used by Invoke-KQMRequest

Conversion rules:
    - $null values are skipped
    - Arrays are sent as comma separated lists
    - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ
    - Booleans are sent as lowercase true\false
    - Hashtables & objects are sent as compressed JSON

## EXAMPLES

### EXAMPLE 1

```powershell
ConvertTo-KQMQueryString -UriFilter @{ pageSize = 10; page = 2 }
```

Returns 'page=2&pageSize=10'

### EXAMPLE 2

```powershell
ConvertTo-KQMQueryString -UriFilter @{ modifiedAfter = [datetime]'2025-01-01' }
```

Returns 'modifiedAfter=2025-01-01T00%3A00%3A00.000Z' when the local time zone is UTC

## PARAMETERS

### -UriFilter

Hashtable of query string parameters

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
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

### System.Collections.Hashtable

{{ Fill in the Description }}

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Internal/ConvertTo-KQMQueryString.html)
