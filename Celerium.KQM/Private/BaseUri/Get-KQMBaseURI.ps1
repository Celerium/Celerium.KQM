function Get-KQMBaseURI {
<#
    .SYNOPSIS
        Shows the KQM base URI

    .DESCRIPTION
        The Get-KQMBaseURI cmdlet shows the KQM base URI from
        the global variable

    .PARAMETER AndApiUri
        Also include the default API path (/v1)

    .EXAMPLE
        Get-KQMBaseURI

        Shows the KQM base URI value defined in the global variable

    .EXAMPLE
        Get-KQMBaseURI -AndApiUri

        Shows the KQM base URI value with the default API path defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$AndApiUri
    )

    begin {}

    process {

        if ([bool]$KQMModuleBaseUri) {
            if ($AndApiUri) { $KQMModuleBaseUriComplete }
            else { $KQMModuleBaseUri }
        }
        else { Write-Warning "The KQM base URI is not set. Run Add-KQMBaseURI to set the base URI." }

    }

    end {}

}
