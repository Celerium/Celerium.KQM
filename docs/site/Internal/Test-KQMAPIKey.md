---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Test-KQMAPIKey.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Test-KQMAPIKey
---

# Test-KQMAPIKey

## SYNOPSIS

Test the KQM API key

## SYNTAX

### Test (Default)

```
Test-KQMAPIKey [[-BaseUri] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Test-KQMAPIKey cmdlet tests the base URI & API key that
are defined by the Add-KQMBaseURI & Add-KQMAPIKey cmdlets

Helpful when needing to validate general functionality or when using
RMM deployment tools

The test makes a single GET request to the /v1/brand endpoint
and only requests one item

## EXAMPLES

### EXAMPLE 1

```powershell
Test-KQMAPIKey
```

Tests the base URI & API key that are defined by the
Add-KQMBaseURI & Add-KQMAPIKey cmdlets

### EXAMPLE 2

```powershell
Test-KQMAPIKey -BaseUri https://myapi.gateway.celerium.org
```

Tests the defined base URI & API key that was defined by
the Add-KQMAPIKey cmdlet

The full test uri in this example is:
    https://myapi.gateway.celerium.org/v1/brand?pageSize=1

## PARAMETERS

### -BaseUri

Define the base URI for the KQM API connection
using KQM's URI or a custom URI

By default the value used is the one defined by the
Add-KQMBaseURI function

```yaml
Type: System.String
DefaultValue: $KQMModuleBaseUri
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

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Test-KQMAPIKey.html)
