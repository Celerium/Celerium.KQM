---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMAPIKey.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMAPIKey
---

# Get-KQMAPIKey

## SYNOPSIS

Gets the KQM API key

## SYNTAX

### Index (Default)

```
Get-KQMAPIKey [-AsPlainText] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-KQMAPIKey cmdlet gets the KQM API key from
the global variable

By default the key is returned as a SecureString

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMAPIKey
```

Gets the API key and returns it as a SecureString

### EXAMPLE 2

```powershell
Get-KQMAPIKey -AsPlainText
```

Gets the API key and returns it as plain text

## PARAMETERS

### -AsPlainText

Decrypt and return the API key in plain text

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

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMAPIKey.html)
