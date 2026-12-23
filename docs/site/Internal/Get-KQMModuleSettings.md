---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMModuleSettings.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMModuleSettings
---

# Get-KQMModuleSettings

## SYNOPSIS

Gets the saved KQM configuration settings

## SYNTAX

### Index (Default)

```
Get-KQMModuleSettings [[-KQMConfigPath] <string>] [[-KQMConfigFile] <string>] [-OpenConfigFile]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-KQMModuleSettings cmdlet gets the saved KQM configuration settings
from the local system

By default the configuration file is stored in the following location:
    $env:USERPROFILE\Celerium.KQM

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMModuleSettings
```

Gets the contents of the configuration file that was created with the
Export-KQMModuleSettings

The default location of the KQM configuration file is:
    $env:USERPROFILE\Celerium.KQM\config.psd1

### EXAMPLE 2

```powershell
Get-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1 -OpenConfigFile
```

Opens the configuration file from the defined location in the default editor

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

### -OpenConfigFile

Opens the KQM configuration file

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

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMModuleSettings.html)
