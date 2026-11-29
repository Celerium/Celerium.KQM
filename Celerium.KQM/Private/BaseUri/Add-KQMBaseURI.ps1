function Add-KQMBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the KQM API connection

    .DESCRIPTION
        The Add-KQMBaseURI cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        Only the scheme and host are kept, the API paths such as
        /v1/customer are added by each function

        The base URI is set to https://api.kaseyaquotemanager.com when the module is
        imported, only use this cmdlet to change it

    .PARAMETER BaseUri
        Sets the base URI for the KQM API connection

        The URI must use https

        Default value: https://api.kaseyaquotemanager.com

    .EXAMPLE
        Add-KQMBaseURI

        The base URI will use https://api.kaseyaquotemanager.com

    .EXAMPLE
        Add-KQMBaseURI -BaseUri 'https://myapi.gateway.celerium.org'

        The base URI will use https://myapi.gateway.celerium.org

    .EXAMPLE
        'https://api.kaseyaquotemanager.com/v1' | Add-KQMBaseURI

        The base URI is passed in from the pipeline and only the scheme & host are kept
        https://api.kaseyaquotemanager.com

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'CustomUri')]
    [Alias('Set-KQMBaseURI')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = 'https://api.kaseyaquotemanager.com'
    )

    begin {}

    process {

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseUri.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseUri ] is not valid, it must be an absolute https url such as https://api.kaseyaquotemanager.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'KQMModuleBaseUri'           -Value $NormalizedUri               -Option ReadOnly -Scope Global -Force
        Set-Variable -Name 'KQMModuleBaseUriComplete'   -Value ($NormalizedUri + '/v1')     -Option ReadOnly -Scope Global -Force

    }

    end {}

}
