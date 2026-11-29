function Import-KQMModuleSettings {
<#
    .SYNOPSIS
        Imports the KQM BaseURI, API, & JSON configuration information to the current session

    .DESCRIPTION
        The Import-KQMModuleSettings cmdlet imports the KQM BaseURI, API, & JSON configuration
        information stored in the KQM configuration file to the users current session

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.KQM

        The base URI defaults to https://api.kaseyaquotemanager.com when it is not defined in the
        configuration file or by an environment variable

        The KQM_BASE_URI & KQM_API_KEY environment variables are also supported and
        take precedence over the values stored in the configuration file

    .PARAMETER KQMConfigPath
        Define the location to store the KQM configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER KQMConfigFile
        Define the name of the KQM configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-KQMModuleSettings

        Validates that the configuration file created with the Export-KQMModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the KQM configuration file is:
            $env:USERPROFILE\Celerium.KQM\config.psd1

    .EXAMPLE
        Import-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-KQMModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the KQM configuration file in this example is:
            C:\Celerium.KQM\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Import-KQMModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    param (
        [Parameter()]
        [string]$KQMConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.KQM"}else{".Celerium.KQM"}) ),

        [Parameter()]
        [string]$KQMConfigFile = 'config.psd1'
    )

    begin {

        $KQMConfig = Join-Path -Path $KQMConfigPath -ChildPath $KQMConfigFile

        # A built module reports its own version, the source module (nested modules) reads the manifest
        $ModuleVersion = $MyInvocation.MyCommand.Module.Version
        if (-not $ModuleVersion -or $ModuleVersion -le [version]'0.0') {
            $ManifestPath = foreach ($Folder in $PSScriptRoot, (Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent)) {
                $Candidate = Join-Path -Path $Folder -ChildPath 'Celerium.KQM.psd1'
                if (Test-Path -Path $Candidate -PathType Leaf) { $Candidate; break }
            }
            $ModuleVersion = if ($ManifestPath) { (Import-PowerShellDataFile -Path $ManifestPath).ModuleVersion } else { '1.0.0' }
        }
        $ModuleVersion = $ModuleVersion.ToString()

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.KQM/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.KQM/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.KQM/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name "KQMModuleUserAgent"            -Value $UserAgent -Scope Global -Force
        Set-Variable -Name "KQMModuleJSONConversionDepth"  -Value 100 -Scope Global -Force

        # The KQM API has a single public endpoint, so the base URI is always available
        Add-KQMBaseURI

        if (Test-Path -Path $KQMConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $KQMConfig -ErrorAction Stop

                if ($TempConfig.KQMModuleBaseUri) { Add-KQMBaseURI -BaseUri $TempConfig.KQMModuleBaseUri }

                if ($TempConfig.KQMModuleJSONConversionDepth) {
                    Set-Variable -Name "KQMModuleJSONConversionDepth" -Value ([int]$TempConfig.KQMModuleJSONConversionDepth) -Scope Global -Force
                }

                if ($TempConfig.KQMModuleApiSecretKey) {
                    $SecretKey = ConvertTo-SecureString $TempConfig.KQMModuleApiSecretKey
                    Set-Variable -Name "KQMModuleApiSecretKey"  -Value $SecretKey -Option ReadOnly -Scope Global -Force
                }

                Write-Verbose "Celerium.KQM Module configuration loaded successfully from [ $KQMConfig ]"
            }
            catch {
                Write-Warning "The Celerium.KQM Module configuration at [ $KQMConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name "TempConfig" -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $KQMConfig ] run Add-KQMAPIKey to get started"
        }

        # Environment variables take precedence & are the recommended method for CI\CD, Linux, & macOS
        if ($env:KQM_BASE_URI) {
            try { Add-KQMBaseURI -BaseUri $env:KQM_BASE_URI }
            catch { Write-Warning "The KQM_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
        }

        if ($env:KQM_API_KEY) {
            Add-KQMAPIKey -ApiKey $env:KQM_API_KEY
        }

    }

    end {}

}
