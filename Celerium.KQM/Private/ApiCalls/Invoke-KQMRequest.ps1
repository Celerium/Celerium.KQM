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
