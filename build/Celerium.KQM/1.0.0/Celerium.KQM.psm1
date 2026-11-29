#Region '.\Private\ApiCalls\ConvertTo-KQMQueryString.ps1' -1

function ConvertTo-KQMQueryString {
<#
    .SYNOPSIS
        Converts uri filter parameters into a query string

    .DESCRIPTION
        The ConvertTo-KQMQueryString cmdlet converts & formats a hashtable
        of parameters into a url encoded query string that is later appended to
        the resource uri of an API call

        This is an internal helper function that is used by Invoke-KQMRequest

        Conversion rules:
            - $null values are skipped
            - Arrays are sent as comma separated lists
            - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ
            - Booleans are sent as lowercase true\false
            - Hashtables & objects are sent as compressed JSON

    .PARAMETER UriFilter
        Hashtable of query string parameters

    .EXAMPLE
        ConvertTo-KQMQueryString -UriFilter @{ pageSize = 10; page = 2 }

        Returns 'page=2&pageSize=10'

    .EXAMPLE
        ConvertTo-KQMQueryString -UriFilter @{ modifiedAfter = [datetime]'2025-01-01' }

        Returns 'modifiedAfter=2025-01-01T00%3A00%3A00.000Z' when the local time zone is UTC

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/ConvertTo-KQMQueryString.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [hashtable]$UriFilter
    )

    begin {

        function ConvertTo-QueryValue {
            param ($Value)

            if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }

            if ($Value -is [datetime]) {
                return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture)
            }

            if ($Value -is [System.Collections.IDictionary] -or $Value -is [System.Management.Automation.PSCustomObject]) {
                return (ConvertTo-Json -InputObject $Value -Compress -Depth 10)
            }

            return [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
        }

    }

    process {

        if (-not $UriFilter -or $UriFilter.Count -eq 0) { return '' }

        # Ordinal sorting keeps the query string identical on every operating system & culture
        $SortedKeys = [string[]]@($UriFilter.Keys)
        [System.Array]::Sort($SortedKeys, [System.StringComparer]::Ordinal)

        $Pairs = foreach ($Key in $SortedKeys) {

            $Value = $UriFilter[$Key]
            if ($null -eq $Value) { continue }

            $EncodedKey = [System.Uri]::EscapeDataString($Key)

            if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string] -and $Value -isnot [System.Collections.IDictionary]) {

                $Items = @($Value | Where-Object { $null -ne $_ } | ForEach-Object { [System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $_) ) })
                if ($Items.Count -eq 0) { continue }

                "$EncodedKey=$($Items -join ',')"

            }
            else {
                "$EncodedKey=$([System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $Value) ))"
            }

        }

        return ($Pairs -join '&')

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\ConvertTo-KQMQueryString.ps1' 102
#Region '.\Private\ApiCalls\Get-KQMUriParameter.ps1' -1

function Get-KQMUriParameter {
<#
    .SYNOPSIS
        Gets the query string parameters from a public function

    .DESCRIPTION
        The Get-KQMUriParameter cmdlet filters the bound parameters of a public
        function down to only the ones that are sent as query string parameters

        PowerShell common parameters, the module switch (AllResults), and any
        parameter used elsewhere in the request (path parameters) are removed

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Exclude
        Names of parameters that are not query string parameters

    .PARAMETER NameMap
        Hashtable that maps a PowerShell parameter name to the API parameter name

    .EXAMPLE
        Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'

        Returns a hashtable of all bound parameters except common parameters & Id

    .EXAMPLE
        Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ CustomerId = 'customerID' }

        Returns a hashtable where the CustomerId parameter is sent to the API as customerID

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Get-KQMUriParameter.html
#>

    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [string[]]$Exclude = @(),

        [Parameter(Mandatory = $false)]
        [hashtable]$NameMap = @{}
    )

    begin {

        $ExcludedParameters = @(
            'Debug', 'ErrorAction', 'ErrorVariable', 'InformationAction', 'InformationVariable', 'OutBuffer', 'OutVariable',
            'PipelineVariable', 'ProgressAction', 'Verbose', 'WarningAction', 'WarningVariable', 'WhatIf', 'Confirm',
            'AllResults'
        ) + $Exclude

    }

    process {

        $UriFilter = @{}

        foreach ($Key in $BoundParameter.Keys) {

            if ($ExcludedParameters -contains $Key) { continue }

            $ApiName = if ($NameMap.ContainsKey($Key)) { $NameMap[$Key] } else { $Key }
            $UriFilter[$ApiName] = $BoundParameter[$Key]

        }

        return $UriFilter

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Get-KQMUriParameter.ps1' 84
#Region '.\Private\ApiCalls\Invoke-KQMRequest.ps1' -1

function Invoke-KQMRequest {
<#
    .SYNOPSIS
        Makes an API request to Kaseya Quote Manager (KQM)

    .DESCRIPTION
        The Invoke-KQMRequest cmdlet invokes an API request to the KQM API

        This is an internal function that is used by all public functions

        GET requests are retried when KQM rate limits the request (429) or a temporary
        error (502, 503, 504) is returned. Any other method is never retried because
        the request could be applied twice

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

    .PARAMETER ResourceUri
        Defines the resource uri (url) path to use when creating the API call

        The path is appended to the base URI defined by Add-KQMBaseURI

    .PARAMETER UriFilter
        Hashtable of query string parameters to append to the resource uri

        Arrays are sent as comma separated lists, dates are converted to UTC,
        and booleans are sent as lowercase true\false values

    .PARAMETER Headers
        Hashtable of additional request headers

        The apiKey header cannot be overwritten

    .PARAMETER Data
        Optional object to send as the JSON request body

        A string is sent as is and must already be JSON, any other object is converted to JSON

    .PARAMETER AllResults
        Returns all items from a list endpoint by requesting every page

        The page & pageSize values of the UriFilter are used as the first page & the page size.
        The page size is a maximum of 100 and defaults to 100. Ignored for non GET requests

    .EXAMPLE
        Invoke-KQMRequest -Method GET -ResourceUri '/v1/customer' -UriFilter @{ pageSize = 10 }

        Invoke a rest method against the defined resource using the provided query parameters

    .EXAMPLE
        Invoke-KQMRequest -ResourceUri '/v1/quote' -UriFilter @{ modifiedAfter = (Get-Date).AddDays(-7) } -AllResults

        Returns every quote modified in the last 7 days by requesting every page

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Invoke-KQMRequest.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceUri,

        [Parameter(Mandatory = $false)]
        [hashtable]$UriFilter,

        [Parameter(Mandatory = $false)]
        [hashtable]$Headers,

        [Parameter(Mandatory = $false)]
        $Data,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

        $IsWrite        = $Method -ne 'GET'
        $PageResults    = $AllResults -and -not $IsWrite
        $MaxPageSize    = 100

        $BaseUri = Get-KQMBaseURI -WarningAction SilentlyContinue
        $ApiKey  = Get-KQMAPIKey -AsPlainText -WarningAction SilentlyContinue
        if (-not $BaseUri -or -not $ApiKey) {
            throw "No authentication method or base uri found, please run Add-KQMAPIKey & Add-KQMBaseURI to continue"
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $RequestHeaders = @{}
        foreach ($Key in $Headers.Keys) { $RequestHeaders[$Key] = $Headers[$Key] }
        $RequestHeaders['apiKey']   = $ApiKey
        $RequestHeaders['Accept']   = 'application/json'

        $ResourceUri = '/' + $ResourceUri.TrimStart('/')

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $AllResponseData    = [System.Collections.Generic.List[object]]::new()
        $Response           = $null
        $MorePages          = $false

        $Filter = @{}
        foreach ($Key in $UriFilter.Keys) { $Filter[$Key] = $UriFilter[$Key] }

        if ($PageResults) {
            $PageSize = if ($Filter['pageSize']) { [Math]::Min([int]$Filter['pageSize'], $MaxPageSize) } else { $MaxPageSize }
            $Page     = if ($Filter['page']) { [int]$Filter['page'] } else { 1 }
            $Filter['pageSize'] = $PageSize
        }

        do {

            if ($PageResults) { $Filter['page'] = $Page }

            $QueryString    = ConvertTo-KQMQueryString -UriFilter $Filter
            $TargetUri      = $BaseUri + $ResourceUri
            if ($QueryString) { $TargetUri = $TargetUri + '?' + $QueryString }

            $InvokeParams = @{
                Method          = $Method
                Uri             = $TargetUri
                Headers         = $RequestHeaders
                UserAgent       = $KQMModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            if ($PSBoundParameters.ContainsKey('Data')) {
                $InvokeParams.Body          = if ($Data -is [string]) { $Data } else { ConvertTo-Json -InputObject $Data -Depth $KQMModuleJSONConversionDepth -Compress }
                $InvokeParams.ContentType   = 'application/json; charset=utf-8'
            }

            # Keeps the API key out of the debug variable
            $DebugParams = @{} + $InvokeParams
            $DebugParams.Headers = @{} + $RequestHeaders
            $DebugParams.Headers['apiKey'] = '*******'
            Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

            $RetryCount = 0
            $RetryMax   = 6
            $Succeeded  = $false

            while (-not $Succeeded) {

                try {
                    $WebResponse = Invoke-WebRequest @InvokeParams

                    # Windows PowerShell decodes responses without a charset as ISO-8859-1
                    $Content        = [System.Text.Encoding]::UTF8.GetString($WebResponse.RawContentStream.ToArray())
                    $ContentType    = "$($WebResponse.Headers['Content-Type'])"

                    if ($ContentType -match 'json' -or $Content.TrimStart() -match '^[\{\[]') {
                        $Response = if ($Content.Trim()) { $Content | ConvertFrom-Json } else { $null }
                    }
                    else { $Response = $Content }

                    $Succeeded = $true
                }
                catch {

                    $ErrorRecord    = $_
                    $StatusCode     = $null
                    $RetryAfter     = $null

                    if ($ErrorRecord.Exception.Response) {
                        $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode
                        try {
                            $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                            if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                                if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                            }
                            elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                        }
                        catch { Write-Verbose "[ $FunctionName ] - Unable to read the Retry-After header" }
                    }

                    # Prefer the error detail returned by the API
                    $Detail = $ErrorRecord.Exception.Message
                    if ($ErrorRecord.ErrorDetails.Message) {
                        try {
                            $ApiError = $ErrorRecord.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                            if ($ApiError.message)          { $Detail = "$($ApiError.message)" }
                            elseif ($ApiError.title)        { $Detail = "$($ApiError.title)" }
                            elseif ($ApiError.error)        { $Detail = "$($ApiError.error)" }
                            else                            { $Detail = $ErrorRecord.ErrorDetails.Message }
                        }
                        catch { $Detail = $ErrorRecord.ErrorDetails.Message }
                    }

                    # A write request is never sent again because it could be applied twice
                    $Retryable = (-not $IsWrite) -and ( ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 502, 503, 504 ) )

                    if (-not $Retryable) {
                        Write-Warning 'The [ Invoke_KQMRequest_Parameters & CmdletName_Parameters ] variables can provide extra details'
                        switch ($StatusCode) {
                            400     { throw "Invoke-KQMRequest : [ 400 ] Bad request, the requested resource does not exist or a parameter is not valid - [ $ResourceUri ]" }
                            401     { throw "Invoke-KQMRequest : [ 401 ] Unauthorized, verify the API key - [ $ResourceUri ]" }
                            404     { throw "Invoke-KQMRequest : [ 404 ] URI not found - [ $ResourceUri ]" }
                            default { throw "Invoke-KQMRequest : [ $StatusCode ] $Detail - [ $ResourceUri ]" }
                        }
                    }

                    $RetryCount++
                    if ($RetryCount -ge $RetryMax) {
                        throw "Invoke-KQMRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail - [ $ResourceUri ]"
                    }

                    # KQM allows 60 requests per minute, exponential backoff with some randomness avoids a thundering herd
                    $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount + 1) + (Get-Random -Minimum 0 -Maximum 5), 60 )
                    if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                    Write-Warning "Invoke-KQMRequest : [ $StatusCode ] Retrying request [ $ResourceUri ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                    Start-Sleep -Seconds $WaitTime

                }

            }

            $MorePages = $false

            if ($PageResults) {

                Write-Verbose "[ $FunctionName ] - Processing page [ $Page ]"
                $PageItems = @($Response | Where-Object { $null -ne $_ })
                if ($PageItems.Count -gt 0) { $AllResponseData.AddRange($PageItems) }

                # A full page means that there could be another page
                if ($PageItems.Count -eq $PageSize) {
                    $Page++
                    $MorePages = $true
                }

            }

        } while ($MorePages)

        if ($PageResults) { return $AllResponseData.ToArray() }

        return $Response

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Invoke-KQMRequest.ps1' 269
#Region '.\Private\ApiKeys\Add-KQMAPIKey.ps1' -1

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
#EndRegion '.\Private\ApiKeys\Add-KQMAPIKey.ps1' 89
#Region '.\Private\ApiKeys\Get-KQMAPIKey.ps1' -1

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
#EndRegion '.\Private\ApiKeys\Get-KQMAPIKey.ps1' 68
#Region '.\Private\ApiKeys\Remove-KQMAPIKey.ps1' -1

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
#EndRegion '.\Private\ApiKeys\Remove-KQMAPIKey.ps1' 41
#Region '.\Private\ApiKeys\Test-KQMAPIKey.ps1' -1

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
#EndRegion '.\Private\ApiKeys\Test-KQMAPIKey.ps1' 115
#Region '.\Private\BaseUri\Add-KQMBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Add-KQMBaseURI.ps1' 74
#Region '.\Private\BaseUri\Get-KQMBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Get-KQMBaseURI.ps1' 51
#Region '.\Private\BaseUri\Remove-KQMBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Remove-KQMBaseURI.ps1' 46
#Region '.\Private\ModuleSettings\Export-KQMModuleSettings.ps1' -1

function Export-KQMModuleSettings {
<#
    .SYNOPSIS
        Exports the KQM BaseURI, API, & JSON configuration information to file

    .DESCRIPTION
        The Export-KQMModuleSettings cmdlet exports the KQM BaseURI, API, & JSON configuration information to file

        Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your API key in a format
        that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
        This means that you cannot copy your configuration file to another computer or user account and expect it to work

        On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the KQM_BASE_URI &
        KQM_API_KEY environment variables or a secret store instead

    .PARAMETER KQMConfigPath
        Define the location to store the KQM configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.KQM

    .PARAMETER KQMConfigFile
        Define the name of the KQM configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-KQMModuleSettings

        Validates that the BaseURI, API, and JSON depth are set then exports their values
        to the current user's KQM configuration file located at:
            $env:USERPROFILE\Celerium.KQM\config.psd1

    .EXAMPLE
        Export-KQMModuleSettings -KQMConfigPath C:\Celerium.KQM -KQMConfigFile MyConfig.psd1

        Validates that the BaseURI, API, and JSON depth are set then exports their values
        to the current user's KQM configuration file located at:
            C:\Celerium.KQM\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Internal/Export-KQMModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    param (
        [Parameter()]
        [string]$KQMConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.KQM"}else{".Celerium.KQM"}) ),

        [Parameter()]
        [string]$KQMConfigFile = 'config.psd1'
    )

    begin {}

    process {

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            Write-Verbose "Secrets are stored using the Windows Data Protection API (DPAPI)"
        }
        else {
            Write-Warning "DPAPI provides user context encryption in Windows but NOT in other operating systems like Linux or UNIX. It is recommended to use the KQM_BASE_URI & KQM_API_KEY environment variables or a more secure & cross-platform storage method"
        }

        $KQMConfig = Join-Path -Path $KQMConfigPath -ChildPath $KQMConfigFile

        $GlobalModuleVariables = @('KQMModuleBaseUri', 'KQMModuleBaseUriComplete', 'KQMModuleApiSecretKey', 'KQMModuleJSONConversionDepth')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export KQM Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $SecureString = $KQMModuleApiSecretKey | ConvertFrom-SecureString

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $KQMConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $KQMConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    KQMModuleBaseUri             = '$($KQMModuleBaseUri -replace "'","''")'
    KQMModuleBaseUriComplete     = '$($KQMModuleBaseUriComplete -replace "'","''")'
    KQMModuleApiSecretKey        = '$SecureString'
    KQMModuleJSONConversionDepth = '$KQMModuleJSONConversionDepth'
}
"@ | Out-File -FilePath $KQMConfig -Force

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Export-KQMModuleSettings.ps1' 104
#Region '.\Private\ModuleSettings\Get-KQMModuleSettings.ps1' -1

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
#EndRegion '.\Private\ModuleSettings\Get-KQMModuleSettings.ps1' 89
#Region '.\Private\ModuleSettings\Import-KQMModuleSettings.ps1' -1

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
#EndRegion '.\Private\ModuleSettings\Import-KQMModuleSettings.ps1' 141
#Region '.\Private\ModuleSettings\Initialize-KQMModuleSettings.ps1' -1

#Used to auto load either baseline settings or saved configurations when the module is imported
Import-KQMModuleSettings -Verbose:$false
#EndRegion '.\Private\ModuleSettings\Initialize-KQMModuleSettings.ps1' 3
#Region '.\Private\ModuleSettings\Remove-KQMModuleSettings.ps1' -1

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

            Remove-Item -Path $KQMConfigPath -Recurse -Force -WhatIf:$WhatIfPreference

            if ($AndVariables) {
                Remove-KQMAPIKey
                Remove-KQMBaseURI
            }

            if ($WhatIfPreference -eq $false) {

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
#EndRegion '.\Private\ModuleSettings\Remove-KQMModuleSettings.ps1' 91
#Region '.\Public\Catalog\Get-KQMBrand.ps1' -1

function Get-KQMBrand {
<#
    .SYNOPSIS
        Get a list of brands / Get a brand

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMBrand cmdlet invokes the GET method of the /v1/brand endpoint (Get a list of brands)

        Gets a list of Brand objects with optional filtering for brands modified after a specified date.

        Parameter set [ ById ] - The Get-KQMBrand cmdlet invokes the GET method of the /v1/brand/{id} endpoint (Get a brand)

        Gets a Brand object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the brand to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMBrand

        Returns the first page (100 items) of the /v1/brand endpoint

    .EXAMPLE
        Get-KQMBrand -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/brand endpoint

    .EXAMPLE
        Get-KQMBrand -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/brand endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMBrand -Id 1

        Returns the result of the /v1/brand/{id} endpoint

    .NOTES
        Endpoint : GET /v1/brand
        Returns  : BrandModel - id (integer/int32), name (string), imageFilename (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/brand/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMBrand.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/brand/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/brand'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMBrand.ps1' 129
#Region '.\Public\Catalog\Get-KQMCategory.ps1' -1

function Get-KQMCategory {
<#
    .SYNOPSIS
        Get a list of categories / Get a category

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category endpoint (Get a list of categories)

        Gets a list of Category objects.

        Parameter set [ ById ] - The Get-KQMCategory cmdlet invokes the GET method of the /v1/category/{id} endpoint (Get a category)

        Gets a Category object.

    .PARAMETER Id
        Defines the id of the category to get

    .EXAMPLE
        Get-KQMCategory

        Returns the result of the /v1/category endpoint

    .EXAMPLE
        Get-KQMCategory -Id 1

        Returns the result of the /v1/category/{id} endpoint

    .NOTES
        Endpoint : GET /v1/category
        Returns  : CategoryModel - id (integer/int32), parentID (integer/int32), name (string), type (integer/int32), displayOrder (integer/int32), html (string/html), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/category/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMCategory.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/category/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/category'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMCategory.ps1' 81
#Region '.\Public\Catalog\Get-KQMProduct.ps1' -1

function Get-KQMProduct {
<#
    .SYNOPSIS
        Get a list of products / Get a product

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMProduct cmdlet invokes the GET method of the /v1/product endpoint (Get a list of products)

        Gets a list of Product objects with optional filtering for only those products that match a specific manufacturer's part numer and for products modified after a specified date.

        Parameter set [ ById ] - The Get-KQMProduct cmdlet invokes the GET method of the /v1/product/{id} endpoint (Get a product)

        Gets a Product object.

    .PARAMETER ManufacturerPartNumber
        Returns only the items that match the defined manufacturer part number

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the product to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProduct

        Returns the first page (100 items) of the /v1/product endpoint

    .EXAMPLE
        Get-KQMProduct -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/product endpoint

    .EXAMPLE
        Get-KQMProduct -ManufacturerPartNumber 'Example' -AllResults

        Returns every item of the /v1/product endpoint that matches the ManufacturerPartNumber filter

    .EXAMPLE
        Get-KQMProduct -Id 1

        Returns the result of the /v1/product/{id} endpoint

    .NOTES
        Endpoint : GET /v1/product
        Returns  : ProductModel - id (integer/int32), productNumber (string), manufacturerPartNumber (string), type (integer/Enumeration), title (string), brandID (integer/int32), weight (number/double), categoryID (integer/int32), price (number/double), retailPrice (number/double), isHidden (boolean), isActive (boolean), isRecommended (boolean), isSerialized (boolean), isRecurring (boolean), recurringType (integer/int32), url (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/product/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProduct.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$ManufacturerPartNumber,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/product/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/product'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ManufacturerPartNumber' = 'manufacturerPartNumber'; 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMProduct.ps1' 135
#Region '.\Public\Catalog\Get-KQMProductImage.ps1' -1

function Get-KQMProductImage {
<#
    .SYNOPSIS
        Get a list of products images

    .DESCRIPTION
        The Get-KQMProductImage cmdlet invokes the GET method of the /v1/productimage endpoint (Get a list of products images)

        Gets a list of ProductImage objects with optional filtering for only those product images of a specific Product by identifier.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER ProductId
        Returns only the items that belong to the defined product id

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProductImage

        Returns the first page (100 items) of the /v1/productimage endpoint

    .EXAMPLE
        Get-KQMProductImage -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/productimage endpoint

    .EXAMPLE
        Get-KQMProductImage -ProductId 1 -AllResults

        Returns every item of the /v1/productimage endpoint that matches the ProductId filter

    .NOTES
        Endpoint : GET /v1/productimage
        Returns  : ProductImageModel - productNumber (string), url (string)

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductImage.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [int]$ProductId,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = '/v1/productimage'
        $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'ProductId' = 'productID' }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMProductImage.ps1' 102
#Region '.\Public\Catalog\Get-KQMProductSupplier.ps1' -1

function Get-KQMProductSupplier {
<#
    .SYNOPSIS
        Get a list of product suppliers / Get a product supplier

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMProductSupplier cmdlet invokes the GET method of the /v1/productsupplier endpoint (Get a list of product suppliers)

        Gets a list of ProductSupplier objects with optional filtering for only those product suppliers that belong to a specific Product identifier and for product suppliers modified after a specified date.

        Parameter set [ ById ] - The Get-KQMProductSupplier cmdlet invokes the GET method of the /v1/productsupplier/{id} endpoint (Get a product supplier)

        Gets a ProductSuplier object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER ProductId
        Returns only the items that belong to the defined product id

    .PARAMETER Id
        Defines the id of the product supplier to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMProductSupplier

        Returns the first page (100 items) of the /v1/productsupplier endpoint

    .EXAMPLE
        Get-KQMProductSupplier -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/productsupplier endpoint

    .EXAMPLE
        Get-KQMProductSupplier -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/productsupplier endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMProductSupplier -Id 1

        Returns the result of the /v1/productsupplier/{id} endpoint

    .NOTES
        Endpoint : GET /v1/productsupplier
        Returns  : ProductSupplierModel - id (integer/int32), productID (integer/int32), supplierID (integer/int32), quantity (integer/int32), cost (number/double), productNumber (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/productsupplier/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMProductSupplier.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$ProductId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/productsupplier/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/productsupplier'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'ProductId' = 'productID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMProductSupplier.ps1' 135
#Region '.\Public\Catalog\Get-KQMSupplier.ps1' -1

function Get-KQMSupplier {
<#
    .SYNOPSIS
        Get a list of suppliers / Get a supplier

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSupplier cmdlet invokes the GET method of the /v1/supplier endpoint (Get a list of suppliers)

        Gets a list of Supplier objects with optional filtering for suppliers that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSupplier cmdlet invokes the GET method of the /v1/supplier/{id} endpoint (Get a supplier)

        Get a Supplier object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the supplier to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSupplier

        Returns the first page (100 items) of the /v1/supplier endpoint

    .EXAMPLE
        Get-KQMSupplier -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/supplier endpoint

    .EXAMPLE
        Get-KQMSupplier -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/supplier endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSupplier -Id 1

        Returns the result of the /v1/supplier/{id} endpoint

    .NOTES
        Endpoint : GET /v1/supplier
        Returns  : SupplierModel - id (integer/int32), accountNumber (string), name (string), isOnline (boolean), onlineETA (string/date-time), email (string/email), note (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/supplier/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMSupplier.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/supplier/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/supplier'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMSupplier.ps1' 129
#Region '.\Public\Catalog\Get-KQMWarehouse.ps1' -1

function Get-KQMWarehouse {
<#
    .SYNOPSIS
        Get a list of warehouses / Get a warehouse

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMWarehouse cmdlet invokes the GET method of the /v1/warehouse endpoint (Get a list of warehouses)

        Gets a list of Warehouse objects with optional filtering for warehouses that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMWarehouse cmdlet invokes the GET method of the /v1/warehouse/{id} endpoint (Get a warehouse)

        Gets a Warehouse object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the warehouse to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMWarehouse

        Returns the first page (100 items) of the /v1/warehouse endpoint

    .EXAMPLE
        Get-KQMWarehouse -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/warehouse endpoint

    .EXAMPLE
        Get-KQMWarehouse -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/warehouse endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMWarehouse -Id 1

        Returns the result of the /v1/warehouse/{id} endpoint

    .NOTES
        Endpoint : GET /v1/warehouse
        Returns  : WarehouseModel - id (integer/int32), name (string), email (string/email), address (string), city (string), state (string), postalCode (string), country (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/warehouse/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Catalog/Get-KQMWarehouse.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/warehouse/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/warehouse'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Catalog\Get-KQMWarehouse.ps1' 129
#Region '.\Public\Customers\Get-KQMContact.ps1' -1

function Get-KQMContact {
<#
    .SYNOPSIS
        Get a list of contacts / Get a contact

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMContact cmdlet invokes the GET method of the /v1/contact endpoint (Get a list of contacts)

        Gets a list of Contact objects with optional filtering for only those contacts that belong to a specific Customer and for contacts modified after a specified date.

        Parameter set [ ById ] - The Get-KQMContact cmdlet invokes the GET method of the /v1/contact/{id} endpoint (Get a contact)

        Gets a Contact object.

    .PARAMETER CustomerId
        Returns only the items that belong to the defined customer id

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the contact to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMContact

        Returns the first page (100 items) of the /v1/contact endpoint

    .EXAMPLE
        Get-KQMContact -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/contact endpoint

    .EXAMPLE
        Get-KQMContact -CustomerId 1 -AllResults

        Returns every item of the /v1/contact endpoint that matches the CustomerId filter

    .EXAMPLE
        Get-KQMContact -Id 1

        Returns the result of the /v1/contact/{id} endpoint

    .NOTES
        Endpoint : GET /v1/contact
        Returns  : ContactModel - id (integer/int32), customerID (integer/int32), email (string/email), firstName (string), lastName (string), phone (string), mobile (string), autoSendInvoice (boolean), inviteDate (string/date-time), lastLoginDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/contact/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMContact.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$CustomerId,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/contact/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/contact'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'CustomerId' = 'customerID'; 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Customers\Get-KQMContact.ps1' 135
#Region '.\Public\Customers\Get-KQMCustomer.ps1' -1

function Get-KQMCustomer {
<#
    .SYNOPSIS
        Get a list of customers / Get a customer

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCustomer cmdlet invokes the GET method of the /v1/customer endpoint (Get a list of customers)

        Gets a list of Customer objects with optional filtering for only those customers modified after a specified date.

        Parameter set [ ById ] - The Get-KQMCustomer cmdlet invokes the GET method of the /v1/customer/{id} endpoint (Get a customer)

        Gets a Customer object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the customer to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMCustomer

        Returns the first page (100 items) of the /v1/customer endpoint

    .EXAMPLE
        Get-KQMCustomer -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/customer endpoint

    .EXAMPLE
        Get-KQMCustomer -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/customer endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMCustomer -Id 1

        Returns the result of the /v1/customer/{id} endpoint

    .NOTES
        Endpoint : GET /v1/customer
        Returns  : CustomerModel - id (integer/int32), accountNumber (string), name (string), ownerEmployeeID (integer/int32), taxNumber (string), billingAddress (string), billingCity (string), billingState (string), billingCountry (string), billingPostalCode (string), priceGroup (integer/int32), hasCreditLimit (boolean), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/customer/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMCustomer.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/customer/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/customer'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Customers\Get-KQMCustomer.ps1' 129
#Region '.\Public\Customers\Get-KQMCustomerAddress.ps1' -1

function Get-KQMCustomerAddress {
<#
    .SYNOPSIS
        Get a list of customer addresses / Get a customer address

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMCustomerAddress cmdlet invokes the GET method of the /v1/customeraddress endpoint (Get a list of customer addresses)

        Gets a list of CustomerAddress objects with optional filtering for only those customer addresses that belong to a specific Customer and for customer addresses modified after a specified date.

        Parameter set [ ById ] - The Get-KQMCustomerAddress cmdlet invokes the GET method of the /v1/customeraddress/{id} endpoint (Get a customer address)

        Gets a CustomerAddress object.

    .PARAMETER CustomerId
        Returns only the items that belong to the defined customer id

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the customer address to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMCustomerAddress

        Returns the first page (100 items) of the /v1/customeraddress endpoint

    .EXAMPLE
        Get-KQMCustomerAddress -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/customeraddress endpoint

    .EXAMPLE
        Get-KQMCustomerAddress -CustomerId 1 -AllResults

        Returns every item of the /v1/customeraddress endpoint that matches the CustomerId filter

    .EXAMPLE
        Get-KQMCustomerAddress -Id 1

        Returns the result of the /v1/customeraddress/{id} endpoint

    .NOTES
        Endpoint : GET /v1/customeraddress
        Returns  : CustomerAddressModel - id (integer/int32), customerID (integer/int32), contactName (string), address (string), city (string), state (string), country (string), postalCode (string), deliveryInstruction (string), createDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/customeraddress/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Customers/Get-KQMCustomerAddress.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$CustomerId,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/customeraddress/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/customeraddress'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'CustomerId' = 'customerID'; 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Customers\Get-KQMCustomerAddress.ps1' 135
#Region '.\Public\Employees\Get-KQMEmployee.ps1' -1

function Get-KQMEmployee {
<#
    .SYNOPSIS
        Get a list of employees / Get an employee

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee endpoint (Get a list of employees)

        Gets a list of Employee objects.

        Parameter set [ ById ] - The Get-KQMEmployee cmdlet invokes the GET method of the /v1/employee/{id} endpoint (Get an employee)

        Gets an Employee object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the employee to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMEmployee

        Returns the first page (100 items) of the /v1/employee endpoint

    .EXAMPLE
        Get-KQMEmployee -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/employee endpoint

    .EXAMPLE
        Get-KQMEmployee -AllResults

        Returns every item from the /v1/employee endpoint by requesting every page

    .EXAMPLE
        Get-KQMEmployee -Id 1

        Returns the result of the /v1/employee/{id} endpoint

    .NOTES
        Endpoint : GET /v1/employee
        Returns  : EmployeeModel - id (integer/int32), firstName (string), lastName (string), email (string), isActive (boolean), visibility (integer/int32), lastLoginDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/employee/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Employees/Get-KQMEmployee.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/employee/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/employee'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Employees\Get-KQMEmployee.ps1' 121
#Region '.\Public\PurchaseOrders\Get-KQMPurchaseOrder.ps1' -1

function Get-KQMPurchaseOrder {
<#
    .SYNOPSIS
        Get a list of purchase orders / Get a purchase order

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder endpoint (Get a list of purchase orders)

        Gets a list of PurchaseOrder objects with optional filtering for purchase orders that match a specified OrderNumber and purchase orders that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMPurchaseOrder cmdlet invokes the GET method of the /v1/purchaseorder/{id} endpoint (Get a purchase order)

        Gets a PurchaseOrder object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER OrderNumber
        Returns only the items that match the defined order number

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the purchase order to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMPurchaseOrder

        Returns the first page (100 items) of the /v1/purchaseorder endpoint

    .EXAMPLE
        Get-KQMPurchaseOrder -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/purchaseorder endpoint

    .EXAMPLE
        Get-KQMPurchaseOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/purchaseorder endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMPurchaseOrder -Id 1

        Returns the result of the /v1/purchaseorder/{id} endpoint

    .NOTES
        Endpoint : GET /v1/purchaseorder
        Returns  : PurchaseOrderModel - id (integer/int32), orderNumber (string), reference (string), supplierID (integer/int32), warehouseID (integer/int32), salesOrderID (integer/int32), type (integer/int32), status (integer/int32), note (string), dueDate (string/date-time), billingCompany (string), billingContact (string), billingAddress (string), billingCity (string), billingState (string), billingPostalCode (string), billingCountry (string), deliveryCompany (string), deliveryContact (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), orderDate (string/date-time), receivedDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/purchaseorder/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrder.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$OrderNumber,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/purchaseorder/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/purchaseorder'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'OrderNumber' = 'orderNumber'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\PurchaseOrders\Get-KQMPurchaseOrder.ps1' 135
#Region '.\Public\PurchaseOrders\Get-KQMPurchaseOrderCost.ps1' -1

function Get-KQMPurchaseOrderCost {
<#
    .SYNOPSIS
        Get a list of purchase order costs / Get a purchase order cost

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMPurchaseOrderCost cmdlet invokes the GET method of the /v1/purchaseordercost endpoint (Get a list of purchase order costs)

        Gets a list of PurchaseOrderCost objects with optional filtering for only those purchase order costs that belong to a specific PurchaseOrder by identifier and for purchase order costs modified after a specified date.

        Parameter set [ ById ] - The Get-KQMPurchaseOrderCost cmdlet invokes the GET method of the /v1/purchaseordercost/{id} endpoint (Get a purchase order cost)

        Gets a PurchaseOrderCost object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER PurchaseOrderId
        Returns only the items that belong to the defined purchase order id

    .PARAMETER Id
        Defines the id of the purchase order cost to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMPurchaseOrderCost

        Returns the first page (100 items) of the /v1/purchaseordercost endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderCost -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/purchaseordercost endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderCost -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/purchaseordercost endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMPurchaseOrderCost -Id 1

        Returns the result of the /v1/purchaseordercost/{id} endpoint

    .NOTES
        Endpoint : GET /v1/purchaseordercost
        Returns  : PurchaseOrderCostModel - id (integer/int32), purchaseOrderID (integer/int32), description (string), amount (number/double), tax (number/double), taxRate (number/double), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/purchaseordercost/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrderCost.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PurchaseOrderId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/purchaseordercost/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/purchaseordercost'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'PurchaseOrderId' = 'purchaseOrderID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\PurchaseOrders\Get-KQMPurchaseOrderCost.ps1' 135
#Region '.\Public\PurchaseOrders\Get-KQMPurchaseOrderLine.ps1' -1

function Get-KQMPurchaseOrderLine {
<#
    .SYNOPSIS
        Get a list of purchase order lines / Get a purchase order line

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMPurchaseOrderLine cmdlet invokes the GET method of the /v1/purchaseorderline endpoint (Get a list of purchase order lines)

        Gets a list of PurchaseOrderLine objects with optional filtering for only those purchase order lines that belong to a specific PurchaseOrder by identifier and for purchase order lines modified after a specified date.

        Parameter set [ ById ] - The Get-KQMPurchaseOrderLine cmdlet invokes the GET method of the /v1/purchaseorderline/{id} endpoint (Get a purchase order line)

        Gets a PurchaseOrderLine object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER PurchaseOrderId
        Returns only the items that belong to the defined purchase order id

    .PARAMETER Id
        Defines the id of the purchase order line to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMPurchaseOrderLine

        Returns the first page (100 items) of the /v1/purchaseorderline endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderLine -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/purchaseorderline endpoint

    .EXAMPLE
        Get-KQMPurchaseOrderLine -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/purchaseorderline endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMPurchaseOrderLine -Id 1

        Returns the result of the /v1/purchaseorderline/{id} endpoint

    .NOTES
        Endpoint : GET /v1/purchaseorderline
        Returns  : PurchaseOrderLineModel - id (integer/int32), purchaseOrderID (integer/int32), productID (integer/int32), title (string), description (string), price (number/double), tax (number/double), taxRate (number/double), landedCost (number/double), quantity (integer/int32), quantityReceived (integer/int32), lineNumber (integer/int32), serialNumbers (array), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/purchaseorderline/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/PurchaseOrders/Get-KQMPurchaseOrderLine.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PurchaseOrderId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/purchaseorderline/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/purchaseorderline'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'PurchaseOrderId' = 'purchaseOrderID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\PurchaseOrders\Get-KQMPurchaseOrderLine.ps1' 135
#Region '.\Public\Quotes\Get-KQMQuote.ps1' -1

function Get-KQMQuote {
<#
    .SYNOPSIS
        Get a list of quotes / Get a quote

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuote cmdlet invokes the GET method of the /v1/quote endpoint (Get a list of quotes)

        Gets a list of Quote objects with optional filtering for quotes that match a specified QuoteNumber and quotes that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMQuote cmdlet invokes the GET method of the /v1/quote/{id} endpoint (Get a quote)

        Gets a Quote object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteNumber
        Returns only the items that match the defined quote number

    .PARAMETER Id
        Defines the id of the quote to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuote

        Returns the first page (100 items) of the /v1/quote endpoint

    .EXAMPLE
        Get-KQMQuote -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quote endpoint

    .EXAMPLE
        Get-KQMQuote -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/quote endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMQuote -Id 1

        Returns the result of the /v1/quote/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quote
        Returns  : QuoteModel - id (integer/int32), salesOrderId (integer/int32), code (string), quoteNumber (string), title (string), status (integer/int32), privateNote (string), ownerEmployeeID (integer/int32), customerID (integer/int32), contactName (string), contactEmail (string/email), deliveryType (integer/int32), deliveryCompany (string), deliveryContact (string), deliveryPhone (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), deliveryAmount (number/double), deliveryTax (number/double), deliveryTaxRate (number/double), autotaskQuoteID (integer/int32), autotaskOpportunityID (integer/int32), autotaskOrganizationID (integer/int32), expiryDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/quote/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuote.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$QuoteNumber,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/quote/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quote'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteNumber' = 'quoteNumber' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Quotes\Get-KQMQuote.ps1' 135
#Region '.\Public\Quotes\Get-KQMQuoteLine.ps1' -1

function Get-KQMQuoteLine {
<#
    .SYNOPSIS
        Get a list of quote lines / Get a quote line

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline endpoint (Get a list of quote lines)

        Gets a list of QuoteLine objects with optional filtering for only those quote lines that belong to a specific QuoteSection by identifier.

        Parameter set [ ById ] - The Get-KQMQuoteLine cmdlet invokes the GET method of the /v1/quoteline/{id} endpoint (Get a quote line)

        Gets a QuoteLine object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteSectionId
        Returns only the items that belong to the defined quote section id

    .PARAMETER Id
        Defines the id of the quote line to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuoteLine

        Returns the first page (100 items) of the /v1/quoteline endpoint

    .EXAMPLE
        Get-KQMQuoteLine -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quoteline endpoint

    .EXAMPLE
        Get-KQMQuoteLine -QuoteSectionId 1 -AllResults

        Returns every item of the /v1/quoteline endpoint that matches the QuoteSectionId filter

    .EXAMPLE
        Get-KQMQuoteLine -Id 1

        Returns the result of the /v1/quoteline/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quoteline
        Returns  : QuoteLineModel - id (integer/int32), quoteSectionID (integer/int32), lineNumber (integer/int32), title (string), description (string), productID (integer/int32), productNumber (string), price (number/double), taxRate (number/double), tax (number/double), quantity (integer/int32), isOptional (boolean), isSelected (boolean), isQuantityEditable (boolean), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/quoteline/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteLine.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$QuoteSectionId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/quoteline/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quoteline'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteSectionId' = 'quoteSectionID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Quotes\Get-KQMQuoteLine.ps1' 127
#Region '.\Public\Quotes\Get-KQMQuoteSection.ps1' -1

function Get-KQMQuoteSection {
<#
    .SYNOPSIS
        Get a list of quote sections / Get a quote section

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection endpoint (Get a list of quote sections)

        Gets a list of QuoteSection objects with optional filtering for only those quote sections that belong to a specific Quote by identifier.

        Parameter set [ ById ] - The Get-KQMQuoteSection cmdlet invokes the GET method of the /v1/quotesection/{id} endpoint (Get a quote section)

        Gets a QuoteSection object.

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER QuoteId
        Returns only the items that belong to the defined quote id

    .PARAMETER Id
        Defines the id of the quote section to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMQuoteSection

        Returns the first page (100 items) of the /v1/quotesection endpoint

    .EXAMPLE
        Get-KQMQuoteSection -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/quotesection endpoint

    .EXAMPLE
        Get-KQMQuoteSection -QuoteId 1 -AllResults

        Returns every item of the /v1/quotesection endpoint that matches the QuoteId filter

    .EXAMPLE
        Get-KQMQuoteSection -Id 1

        Returns the result of the /v1/quotesection/{id} endpoint

    .NOTES
        Endpoint : GET /v1/quotesection
        Returns  : QuoteSectionModel - id (integer/int32), quoteID (integer/int32), type (integer/int32), lineNumber (integer/int32), isMultiChoice (boolean), isSelected (boolean), title (string)
        Endpoint : GET /v1/quotesection/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/Quotes/Get-KQMQuoteSection.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$QuoteId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/quotesection/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/quotesection'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'page'; 'PageSize' = 'pageSize'; 'QuoteId' = 'quoteID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Quotes\Get-KQMQuoteSection.ps1' 127
#Region '.\Public\SalesOrders\Get-KQMSalesOrder.ps1' -1

function Get-KQMSalesOrder {
<#
    .SYNOPSIS
        Get a list of sales orders / Get a sales order

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder endpoint (Get a list of sales orders)

        Gets a list of SalesOrder objects with optional filtering for sales orders that match a specified OrderNumber and sales orders that were modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrder cmdlet invokes the GET method of the /v1/salesorder/{id} endpoint (Get a sales order)

        Gets a SalesOrder object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER OrderNumber
        Returns only the items that match the defined order number

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER Id
        Defines the id of the sales order to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrder

        Returns the first page (100 items) of the /v1/salesorder endpoint

    .EXAMPLE
        Get-KQMSalesOrder -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorder endpoint

    .EXAMPLE
        Get-KQMSalesOrder -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorder endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrder -Id 1

        Returns the result of the /v1/salesorder/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorder
        Returns  : SalesOrderModel - id (integer/int32), orderNumber (string), reference (string), ownerEmployeeID (integer/int32), customerID (integer/int32), contactFirstName (string), contactLastName (string), contactEmail (string/email), quoteID (integer/int32), status (integer/int32), fulfillmentStatus (integer/int32), entryType (integer/int32), notes (string), deliveryCompany (string), deliveryContact (string), deliveryPhone (string), deliveryAddress (string), deliveryCity (string), deliveryState (string), deliveryPostalCode (string), deliveryCountry (string), deliveryInstruction (string), deliveryAmount (number/double), deliveryTaxRate (number/double), deliveryTax (number/double), paymentSurchargeAmount (number/double), paymentSurchargeTaxRate (number/double), paymentSurchargeTax (number/double), couponDiscount (number/double), ipAddress (string), ipAddressCountry (string), orderDate (string/date-time), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorder/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrder.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$OrderNumber,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/salesorder/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorder'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'OrderNumber' = 'orderNumber'; 'Page' = 'page'; 'PageSize' = 'pageSize' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\SalesOrders\Get-KQMSalesOrder.ps1' 135
#Region '.\Public\SalesOrders\Get-KQMSalesOrderLine.ps1' -1

function Get-KQMSalesOrderLine {
<#
    .SYNOPSIS
        Get a list of sales order lines / Get a sales order line

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline endpoint (Get a list of sales order lines)

        Gets a list of SalesOrderLine objects with optional filtering for only those sales order lines that belong to a specific SalesOrder by identifier and for sales order lines modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrderLine cmdlet invokes the GET method of the /v1/salesorderline/{id} endpoint (Get a sales order line)

        Gets a SalesOrderLine object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER SalesOrderId
        Returns only the items that belong to the defined sales order id

    .PARAMETER Id
        Defines the id of the sales order line to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrderLine

        Returns the first page (100 items) of the /v1/salesorderline endpoint

    .EXAMPLE
        Get-KQMSalesOrderLine -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorderline endpoint

    .EXAMPLE
        Get-KQMSalesOrderLine -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorderline endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrderLine -Id 1

        Returns the result of the /v1/salesorderline/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorderline
        Returns  : SalesOrderLineModel - id (integer/int32), salesOrderID (integer/int32), productID (integer/int32), lineNumber (integer/int32), cost (number/double), price (number/double), tax (number/double), taxRate (number/double), quantity (integer/int32), title (string), description (string), unitWeight (number/double), isRecurring (boolean), recurringType (integer/int32), recurringDuration (integer/int32), discountMethod (integer/int32), discountValue (number/double), serialNumbers (array), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorderline/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderLine.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$SalesOrderId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/salesorderline/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorderline'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'SalesOrderId' = 'salesOrderID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\SalesOrders\Get-KQMSalesOrderLine.ps1' 135
#Region '.\Public\SalesOrders\Get-KQMSalesOrderPayment.ps1' -1

function Get-KQMSalesOrderPayment {
<#
    .SYNOPSIS
        Get a list of sales order payments / Get a sales order payment

    .DESCRIPTION
        Parameter set [ List ] - The Get-KQMSalesOrderPayment cmdlet invokes the GET method of the /v1/salesorderpayment endpoint (Get a list of sales order payments)

        Gets a list of SalesOrderPayment objects with optional filtering for only those sales order payments that belong to a specific SalesOrder by identifier and for sales order payments modified after a specified date.

        Parameter set [ ById ] - The Get-KQMSalesOrderPayment cmdlet invokes the GET method of the /v1/salesorderpayment/{id} endpoint (Get a sales order payment)

        Gets a SalesOrderPayment object.

    .PARAMETER ModifiedAfter
        Returns only the items that were modified after the defined date

        Dates are converted to UTC before they are sent to KQM

    .PARAMETER Page
        Defines the page number to return, the first page is 1

        Default value: 1

    .PARAMETER PageSize
        Defines the number of items to return per page

        The maximum value is 100, larger values are treated as 100 by KQM

        Default value: 100

    .PARAMETER SalesOrderId
        Returns only the items that belong to the defined sales order id

    .PARAMETER Id
        Defines the id of the sales order payment to get

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page

        The first page is defined by the Page parameter (default 1) & each page contains the number of items
        defined by the PageSize parameter (default & maximum 100)

        KQM allows 60 requests per minute, large result sets can take a while to return

    .EXAMPLE
        Get-KQMSalesOrderPayment

        Returns the first page (100 items) of the /v1/salesorderpayment endpoint

    .EXAMPLE
        Get-KQMSalesOrderPayment -PageSize 10 -Page 2

        Returns the second page of 10 items of the /v1/salesorderpayment endpoint

    .EXAMPLE
        Get-KQMSalesOrderPayment -ModifiedAfter (Get-Date).AddDays(-30) -AllResults

        Returns every item of the /v1/salesorderpayment endpoint that matches the ModifiedAfter filter

    .EXAMPLE
        Get-KQMSalesOrderPayment -Id 1

        Returns the result of the /v1/salesorderpayment/{id} endpoint

    .NOTES
        Endpoint : GET /v1/salesorderpayment
        Returns  : SalesOrderPaymentModel - id (integer/int32), salesOrderID (integer/int32), type (integer/int32), amount (number/double), transactionID (string), createdDate (string/date-time), modifiedDate (string/date-time)
        Endpoint : GET /v1/salesorderpayment/{id}

    .LINK
        https://celerium.github.io/Celerium.KQM/site/SalesOrders/Get-KQMSalesOrderPayment.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$ModifiedAfter,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [int]$SalesOrderId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/v1/salesorderpayment/$([System.Uri]::EscapeDataString([string]$Id))"
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -Exclude 'Id'
            }
            default {
                $ResourceUri = '/v1/salesorderpayment'
                $UriParameters = Get-KQMUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ModifiedAfter' = 'modifiedAfter'; 'Page' = 'page'; 'PageSize' = 'pageSize'; 'SalesOrderId' = 'salesOrderID' }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-KQMRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\SalesOrders\Get-KQMSalesOrderPayment.ps1' 135

