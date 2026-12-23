---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMAPIKey.html
Locale: en-US
Module Name: Celerium.KQM
parent: PUT
PlatyPS schema version: 2024-05-01
title: Add-KQMAPIKey
---

# Add-KQMAPIKey

## SYNOPSIS

Sets your API key used to authenticate all API calls

## SYNTAX

### AsPlainText (Default)

```
Add-KQMAPIKey [-ApiKey <string>] [<CommonParameters>]
```

### AsSecureString

```
Add-KQMAPIKey -ApiKeySecureString <securestring> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Set-KQMAPIKey

## DESCRIPTION

The Add-KQMAPIKey cmdlet sets your API key which is used to
authenticate all API calls made to Kaseya Quote Manager

The key is stored in memory as a SecureString

KQM API keys can be managed in your Kaseya Quote Manager portal via the
account menu in the top right (Developer API)

## EXAMPLES

### EXAMPLE 1

```powershell
Add-KQMAPIKey
```

Prompts to enter in the API key which will be stored as a SecureString

### EXAMPLE 2

```powershell
Add-KQMAPIKey -ApiKey '12345'
```

Converts the string to a SecureString and stores it in the global variable

### EXAMPLE 3

```powershell
'12345' | Add-KQMAPIKey
```

The API key is passed in from the pipeline

### EXAMPLE 4

```powershell
Add-KQMAPIKey -ApiKeySecureString (Read-Host -AsSecureString)
```

Stores an existing SecureString object

## PARAMETERS

### -ApiKey

Plain text API key

If not defined the cmdlet will prompt you to enter the API key which
will be stored as a SecureString

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: AsPlainText
  Position: Named
  IsRequired: false
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ApiKeySecureString

Input a SecureString object containing the API key

```yaml
Type: System.Security.SecureString
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: AsSecureString
  Position: Named
  IsRequired: true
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMAPIKey.html)
