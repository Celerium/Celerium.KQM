---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Invoke-KQMRequest.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Invoke-KQMRequest
---

# Invoke-KQMRequest

## SYNOPSIS

Makes an API request to Kaseya Quote Manager (KQM)

## SYNTAX

### __AllParameterSets

```
Invoke-KQMRequest [[-Method] <string>] [-ResourceUri] <string> [[-UriFilter] <hashtable>]
 [[-Headers] <hashtable>] [[-Data] <Object>] [-AllResults] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Invoke-KQMRequest cmdlet invokes an API request to the KQM API

This is an internal function that is used by all public functions

GET requests are retried when KQM rate limits the request (429) or a temporary
error (502, 503, 504) is returned.
Any other method is never retried because
the request could be applied twice

## EXAMPLES

### EXAMPLE 1

```powershell
Invoke-KQMRequest -Method GET -ResourceUri '/v1/customer' -UriFilter @{ pageSize = 10 }
```

Invoke a rest method against the defined resource using the provided query parameters

### EXAMPLE 2

```powershell
Invoke-KQMRequest -ResourceUri '/v1/quote' -UriFilter @{ modifiedAfter = (Get-Date).AddDays(-7) } -AllResults
```

Returns every quote modified in the last 7 days by requesting every page

## PARAMETERS

### -AllResults

Returns all items from a list endpoint by requesting every page

The page & pageSize values of the UriFilter are used as the first page & the page size.
The page size is a maximum of 100 and defaults to 100.
Ignored for non GET requests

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

### -Data

Optional object to send as the JSON request body

A string is sent as is and must already be JSON, any other object is converted to JSON

```yaml
Type: System.Object
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 4
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Headers

Hashtable of additional request headers

The apiKey header cannot be overwritten

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 3
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Method

Defines the type of API method to use

Allowed values:
'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

```yaml
Type: System.String
DefaultValue: GET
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

### -ResourceUri

Defines the resource uri (url) path to use when creating the API call

The path is appended to the base URI defined by Add-KQMBaseURI

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -UriFilter

Hashtable of query string parameters to append to the resource uri

Arrays are sent as comma separated lists, dates are converted to UTC,
and booleans are sent as lowercase true\false values

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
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

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Invoke-KQMRequest.html)
