function Test-KQMAPIKey {
<#
    .SYNOPSIS
        Test the KQM API key

    .DESCRIPTION
        The Test-KQMAPIKey cmdlet tests the base URI & API key that
        are defined by the Add-KQMBaseURI & Add-KQMAPIKey cmdlets

        Helpful when needing to validate general functionality or when using
        RMM deployment tools

        The test makes a single GET request to the /v1/brand endpoint
        and only requests one item

    .PARAMETER BaseUri
        Define the base URI for the KQM API connection
        using KQM's URI or a custom URI

        By default the value used is the one defined by the
        Add-KQMBaseURI function

    .EXAMPLE
        Test-KQMAPIKey

        Tests the base URI & API key that are defined by the
        Add-KQMBaseURI & Add-KQMAPIKey cmdlets

    .EXAMPLE
        Test-KQMAPIKey -BaseUri https://myapi.gateway.celerium.org

        Tests the defined base URI & API key that was defined by
        the Add-KQMAPIKey cmdlet

        The full test uri in this example is:
            https://myapi.gateway.celerium.org/v1/brand?pageSize=1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Test-KQMAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Test')]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = $KQMModuleBaseUri
    )

    begin { $ResourceUri = '/v1/brand?pageSize=1' }

    process {

        if ([bool]$BaseUri -eq $false -or [bool](Get-KQMAPIKey -WarningAction SilentlyContinue) -eq $false) {
            Write-Error "The BaseUri and or API key are not set. Please run the Add-KQMAPIKey & Add-KQMBaseURI cmdlets before running this function"
            return
        }

        $TargetUri = $BaseUri.TrimEnd('/') + $ResourceUri
        Write-Verbose "Testing API key against [ $TargetUri ]"

        try {

            $Headers = @{
                'apiKey'    = Get-KQMAPIKey -AsPlainText
                'Accept'    = 'application/json'
            }

            $Parameters = @{
                'Method'            = 'GET'
                'Uri'               = $TargetUri
                'Headers'           = $Headers
                'UserAgent'         = $KQMModuleUserAgent
                'UseBasicParsing'   = $true
            }

            $RestOutput = Invoke-WebRequest @Parameters -ErrorAction Stop

        }
        catch {

            # Windows PowerShell exposes StatusDescription, PowerShell Core exposes ReasonPhrase
            $Description = if ($PSEdition -eq 'Desktop') { $_.Exception.Response.StatusDescription } else { $_.Exception.Response.ReasonPhrase }

            [PSCustomObject]@{
                Method              = 'GET'
                StatusCode          = [int]$_.Exception.Response.StatusCode
                StatusDescription   = $Description
                Message             = $_.Exception.Message
                URI                 = $TargetUri
            }

        }
        finally {
            $Headers = $null
        }

        if ($RestOutput) {

            [PSCustomObject]@{
                StatusCode          = [int]$RestOutput.StatusCode
                StatusDescription   = $RestOutput.StatusDescription
                URI                 = $TargetUri
            }

        }

    }

    end {}

}
