function Get-KQMModuleSettings {
<#
    .SYNOPSIS
        Gets the saved KQM configuration settings

    .DESCRIPTION
        The Get-KQMModuleSettings cmdlet gets the saved KQM configuration settings
        from the local system

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER KQMConfigPath
        Define the location to store the KQM configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER KQMConfigFile
        Define the name of the KQM configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the KQM configuration file

    .EXAMPLE
        Get-KQMModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-KQMModuleSettings

        The default location of the KQM configuration file is:
            $env:USERPROFILE\Celerium.KQM\config.psd1

    .EXAMPLE
        Get-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the KQM configuration file in this example is:
            C:\Celerium.KQM\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter()]
        [string]$KQMConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.KQM"}else{".Celerium.KQM"}) ),

        [Parameter()]
        [string]$KQMConfigFile = 'config.psd1',

        [Parameter()]
        [switch]$OpenConfigFile
    )

    begin {
        $KQMConfig = Join-Path -Path $KQMConfigPath -ChildPath $KQMConfigFile
    }

    process {

        if (Test-Path -Path $KQMConfig) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $KQMConfig
            }
            else {
                Import-LocalizedData -BaseDirectory $KQMConfigPath -FileName $KQMConfigFile
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $KQMConfig ]"
        }

    }

    end {}

}
