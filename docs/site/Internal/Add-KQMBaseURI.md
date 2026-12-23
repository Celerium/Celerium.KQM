---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMBaseURI.html
Locale: en-US
Module Name: Celerium.KQM
parent: PUT
PlatyPS schema version: 2024-05-01
title: Add-KQMBaseURI
---

# Add-KQMBaseURI

## SYNOPSIS

Sets the base URI for the KQM API connection

## SYNTAX

### CustomUri (Default)

```
Add-KQMBaseURI [[-BaseUri] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Set-KQMBaseURI

## DESCRIPTION

The Add-KQMBaseURI cmdlet sets the base URI which is used
to construct the full URI for all API calls

Only the scheme and host are kept, the API paths such as
/v1/customer are added by each function

The base URI is set to https://api.kaseyaquotemanager.com when the module is
imported, only use this cmdlet to change it

## EXAMPLES

### EXAMPLE 1

```powershell
Add-KQMBaseURI
```

The base URI will use https://api.kaseyaquotemanager.com

### EXAMPLE 2

```powershell
Add-KQMBaseURI -BaseUri 'https://myapi.gateway.celerium.org'
```

The base URI will use https://myapi.gateway.celerium.org

### EXAMPLE 3

```powershell
'https://api.kaseyaquotemanager.com/v1' | Add-KQMBaseURI
```

The base URI is passed in from the pipeline and only the scheme & host are kept
https://api.kaseyaquotemanager.com

## PARAMETERS

### -BaseUri

Sets the base URI for the KQM API connection

The URI must use https

Default value: https://api.kaseyaquotemanager.com

```yaml
Type: System.String
DefaultValue: https://api.kaseyaquotemanager.com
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMBaseURI.html)
