function Get-KQMAPIKey {
<#
    .SYNOPSIS
        Gets the KQM API key

    .DESCRIPTION
        The Get-KQMAPIKey cmdlet gets the KQM API key from
        the global variable

        By default the key is returned as a SecureString

    .PARAMETER AsPlainText
        Decrypt and return the API key in plain text

    .EXAMPLE
        Get-KQMAPIKey

        Gets the API key and returns it as a SecureString

    .EXAMPLE
        Get-KQMAPIKey -AsPlainText

        Gets the API key and returns it as plain text

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$AsPlainText
    )

    begin {}

    process {

        try {

            if ($KQMModuleApiSecretKey) {

                if ($AsPlainText) {
                    $Bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($KQMModuleApiSecretKey)
                    [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($Bstr)
                }
                else { $KQMModuleApiSecretKey }

            }
            else { Write-Warning "The KQM API key is not set. Run Add-KQMAPIKey to set the API key" }

        }
        catch {
            Write-Error $_
        }
        finally {
            if ($Bstr) { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr) }
        }

    }

    end {}

}
