---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Import-KQMModuleSettings.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Import-KQMModuleSettings
---

# Import-KQMModuleSettings

## SYNOPSIS

Imports the KQM BaseURI, API, & JSON configuration information to the current session

## SYNTAX

### Set (Default)

```
Import-KQMModuleSettings [[-KQMConfigPath] <string>] [[-KQMConfigFile] <string>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Import-KQMModuleSettings cmdlet imports the KQM BaseURI, API, & JSON configuration
information stored in the KQM configuration file to the users current session

By default the configuration file is stored in the following location:
    $env:USERPROFILE\Celerium.KQM

The base URI defaults to https://api.kaseyaquotemanager.com when it is not defined in the
configuration file or by an environment variable

The KQM_BASE_URI & KQM_API_KEY environment variables are also supported and
take precedence over the values stored in the configuration file

## EXAMPLES

### EXAMPLE 1

```powershell
Import-KQMModuleSettings
```

Validates that the configuration file created with the Export-KQMModuleSettings cmdlet exists
then imports the stored data into the current users session

The default location of the KQM configuration file is:
    $env:USERPROFILE\Celerium.KQM\config.psd1

### EXAMPLE 2

```powershell
Import-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1
```

Validates that the configuration file created with the Export-KQMModuleSettings cmdlet exists
then imports the stored data into the current users session

The location of the KQM configuration file in this example is:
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

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Import-KQMModuleSettings.html)
