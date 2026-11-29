function Remove-KQMAPIKey {
<#
    .SYNOPSIS
        Removes the API key from the global variables

    .DESCRIPTION
        The Remove-KQMAPIKey cmdlet removes the API key
        from the global variables

    .EXAMPLE
        Remove-KQMAPIKey

        Removes the API key from the global variables

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Remove-KQMAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        if ([bool]$KQMModuleApiSecretKey) {
            if ($PSCmdlet.ShouldProcess('KQMModuleApiSecretKey')) {
                Remove-Variable -Name 'KQMModuleApiSecretKey' -Scope Global -Force
            }
        }
        else { Write-Warning "The KQM API key is not set. Nothing to remove" }

    }

    end {}

}
