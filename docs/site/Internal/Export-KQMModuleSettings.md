---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Export-KQMModuleSettings.html
Locale: en-US
Module Name: Celerium.KQM
parent: PUT
PlatyPS schema version: 2024-05-01
title: Export-KQMModuleSettings
---

# Export-KQMModuleSettings

## SYNOPSIS

Exports the KQM BaseURI, API, & JSON configuration information to file

## SYNTAX

### Set (Default)

```
Export-KQMModuleSettings [[-KQMConfigPath] <string>] [[-KQMConfigFile] <string>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Export-KQMModuleSettings cmdlet exports the KQM BaseURI, API, & JSON configuration information to file

Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your API key in a format
that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
This means that you cannot copy your configuration file to another computer or user account and expect it to work

On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the KQM_BASE_URI &
KQM_API_KEY environment variables or a secret store instead

## EXAMPLES

### EXAMPLE 1

```powershell
Export-KQMModuleSettings
```

Validates that the BaseURI, API, and JSON depth are set then exports their values
to the current user's KQM configuration file located at:
    $env:USERPROFILE\Celerium.KQM\config.psd1

### EXAMPLE 2

```powershell
Export-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1
```

Validates that the BaseURI, API, and JSON depth are set then exports their values
to the current user's KQM configuration file located at:
    C:\Celerium.KQM\MyConfig.psd1

## PARAMETERS

### -KQMConfigFile

Define the name of the KQM configuration file

By default the configuration file is named:
    config.psd1

```yaml
Type: System.String
DefaultValue: config.psd1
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

### -KQMConfigPath

Define the location to store the KQM configuration file

By default the configuration file is stored in the following location:
    $env:USERPROFILE\Celerium.KQM

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.KQM"}else{".Celerium.KQM"}) )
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

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Export-KQMModuleSettings.html)
