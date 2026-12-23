---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMUriParameter.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMUriParameter
---

# Get-KQMUriParameter

## SYNOPSIS

Gets the query string parameters from a public function

## SYNTAX

### __AllParameterSets

```
Get-KQMUriParameter [-BoundParameter] <hashtable> [[-Exclude] <string[]>] [[-NameMap] <hashtable>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-KQMUriParameter cmdlet filters the bound parameters of a public
function down to only the ones that are sent as query string parameters

PowerShell common parameters, the module switch (AllResults), and any
parameter used elsewhere in the request (path parameters) are removed

This is an internal helper function that is used by all public functions

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
```

Returns a hashtable of all bound parameters except common parameters & Id

### EXAMPLE 2

```powershell
Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ CustomerId = 'customerID' }
```

Returns a hashtable where the CustomerId parameter is sent to the API as customerID

## PARAMETERS

### -BoundParameter

The $PSBoundParameters hashtable of the calling function

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Exclude

Names of parameters that are not query string parameters

```yaml
Type: System.String[]
DefaultValue: '@()'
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

### -NameMap

Hashtable that maps a PowerShell parameter name to the API parameter name

```yaml
Type: System.Collections.Hashtable
DefaultValue: '@{}'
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

### System.Collections.Hashtable

{{ Fill in the Description }}

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMUriParameter.html)
