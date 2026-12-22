function Remove-KQMModuleSettings {
<#
    .SYNOPSIS
        Removes the stored KQM configuration folder

    .DESCRIPTION
        The Remove-KQMModuleSettings cmdlet removes the KQM folder and its files
        This cmdlet also has the option to remove sensitive KQM variables as well

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER KQMConfigPath
        Define the location of the KQM configuration folder

        By default the configuration folder is located at:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER AndVariables
        Define if sensitive KQM variables should be removed as well

        By default the variables are not removed

    .EXAMPLE
        Remove-KQMModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does

        The default location of the KQM configuration folder is:
            $env:USERPROFILE\Celerium.KQM

    .EXAMPLE
        Remove-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does
        If sensitive KQM variables exist then they are removed as well

        The location of the KQM configuration folder in this example is:
            C:\Celerium.KQM

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Remove-KQMModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param (
        [Parameter()]
        [string]$KQMConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.KQM"}else{".Celerium.KQM"}) ),

        [Parameter()]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path -Path $KQMConfigPath) {

            if ($PSCmdlet.ShouldProcess($KQMConfigPath, 'Remove the Celerium.KQM configuration folder')) {

                try {
                    Remove-Item -Path $KQMConfigPath -Recurse -Force -ErrorAction Stop
                }
                catch {
                    Write-Error "The Celerium.KQM configuration folder could not be removed from [ $KQMConfigPath ]: $($_.Exception.Message)"
                    return
                }

                if ($AndVariables) {
                    Remove-KQMAPIKey
                    Remove-KQMBaseURI
                }

                if (-not (Test-Path -Path $KQMConfigPath)) {
                    Write-Output "The Celerium.KQM configuration folder has been removed successfully from [ $KQMConfigPath ]"
                }
                else {
                    Write-Error "The Celerium.KQM configuration folder could not be removed from [ $KQMConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $KQMConfigPath ]"
        }

    }

    end {}

}
