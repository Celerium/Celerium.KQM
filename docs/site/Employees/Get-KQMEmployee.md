---
document type: cmdlet
external help file: Celerium.KQM-Help.xml
grand_parent: Employees
HelpUri: https://celerium.github.io/Celerium.KQM/site/Employees/Get-KQMEmployee.html
Locale: en-US
Module Name: Celerium.KQM
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-KQMEmployee
---

# Get-KQMEmployee

## SYNOPSIS

Get a list of employees / Get an employee

## SYNTAX

### List (Default)

```
Get-KQMEmployee [-Page <int>] [-PageSize <int>] [-AllResults] [<CommonParameters>]
```

### ById

```
Get-KQMEmployee [-Id] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee endpoint (Get a list of employees)

Gets a list of Employee objects.

Parameter set [ ById ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee/{id} endpoint (Get an employee)

Gets an Employee object.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-KQMEmployee
```

Returns the first page (100 items) of the /v1/employee endpoint

### EXAMPLE 2

```powershell
Get-KQMEmployee -PageSize 10 -Page 2
```

Returns the second page of 10 items of the /v1/employee endpoint

### EXAMPLE 3

```powershell
Get-KQMEmployee -AllResults
```

Returns every item from the /v1/employee endpoint by requesting every page

### EXAMPLE 4

```powershell
Get-KQMEmployee -Id 1
```

Returns the result of the /v1/employee/{id} endpoint

## PARAMETERS

### -AllResults

Returns all items from the endpoint by requesting every page

The first page is defined by the Page parameter (default 1) & each page contains the number of items
defined by the PageSize parameter (default & maximum 100)

KQM allows 60 requests per minute, large result sets can take a while to return

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Id

Defines the id of the employee to get

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Page

Defines the page number to return, the first page is 1

Default value: 1

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PageSize

Defines the number of items to return per page

The maximum value is 100, larger values are treated as 100 by KQM

Default value: 100

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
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

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /v1/employee
Returns  : EmployeeModel - id (integer/int32), firstName (string), lastName (string), email (string), isActive (boolean), visibility (integer/int32), lastLoginDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
Endpoint : GET /v1/employee/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.KQM/site/Employees/Get-KQMEmployee.html)
