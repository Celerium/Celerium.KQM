function Remove-KQMBaseURI {
<#
    .SYNOPSIS
        Removes the KQM base URI global variable

    .DESCRIPTION
        The Remove-KQMBaseURI cmdlet removes the KQM base URI from
        the global variable

    .EXAMPLE
        Remove-KQMBaseURI

        Removes the KQM base URI value from the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Remove-KQMBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        switch ([bool]$KQMModuleBaseUri) {

            $true   {
                if ($PSCmdlet.ShouldProcess('KQMModuleBaseUri')) {
                    Remove-Variable -Name 'KQMModuleBaseUri' -Scope Global -Force
                    Remove-Variable -Name 'KQMModuleBaseUriComplete' -Scope Global -Force
                }
            }
            $false  { Write-Warning "The KQM base URI variable is not set. Nothing to remove" }

        }

    }

    end {}

}
