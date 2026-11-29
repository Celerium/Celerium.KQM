function Add-KQMAPIKey {
<#
    .SYNOPSIS
        Sets your API key used to authenticate all API calls

    .DESCRIPTION
        The Add-KQMAPIKey cmdlet sets your API key which is used to
        authenticate all API calls made to Kaseya Quote Manager

        The key is stored in memory as a SecureString

        KQM API keys can be managed in your Kaseya Quote Manager portal via the
        account menu in the top right (Developer API)

    .PARAMETER ApiKey
        Plain text API key

        If not defined the cmdlet will prompt you to enter the API key which
        will be stored as a SecureString

    .PARAMETER ApiKeySecureString
        Input a SecureString object containing the API key

    .EXAMPLE
        Add-KQMAPIKey

        Prompts to enter in the API key which will be stored as a SecureString

    .EXAMPLE
        Add-KQMAPIKey -ApiKey '12345'

        Converts the string to a SecureString and stores it in the global variable

    .EXAMPLE
        '12345' | Add-KQMAPIKey

        The API key is passed in from the pipeline

    .EXAMPLE
        Add-KQMAPIKey -ApiKeySecureString (Read-Host -AsSecureString)

        Stores an existing SecureString object

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Add-KQMAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'AsPlainText')]
    [Alias('Set-KQMAPIKey')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, ParameterSetName = 'AsPlainText')]
        [AllowEmptyString()]
        [string]$ApiKey,

        [Parameter(Mandatory = $true, ParameterSetName = 'AsSecureString')]
        [ValidateNotNullOrEmpty()]
        [securestring]$ApiKeySecureString
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {

            'AsPlainText'       {
                if ($ApiKey) {
                    $SecureString = ConvertTo-SecureString $ApiKey -AsPlainText -Force
                }
                else {
                    $SecureString = Read-Host -Prompt 'Please enter your API key' -AsSecureString
                }
            }

            'AsSecureString'    { $SecureString = $ApiKeySecureString }

        }

        Set-Variable -Name 'KQMModuleApiSecretKey' -Value $SecureString -Option ReadOnly -Scope Global -Force

    }

    end {}

}
