<#
.SYNOPSIS
    Starts an AristaFlow BPM process instance by process type.

.DESCRIPTION
    Authenticates against the AristaFlow BPM server, looks up the newest instantiable
    template version for the given process type, and starts a new instance with
    optional input data.

.PARAMETER BaseUrl
    Base URL of the AristaFlow REST API, e.g. http://localhost:47180/AristaFlowREST

.PARAMETER UserName
    BPM user name.

.PARAMETER Password
    Password for the BPM user.

.PARAMETER CallerUri
    URI identifying this client (any valid URI, e.g. https://powershell-client).

.PARAMETER ProcessType
    Process type string, e.g. "de.aristaflow.example.MyProcess".

.PARAMETER InputData
    Hashtable of parameter name => value pairs to pass as process input data.
    Parameter types are auto-detected as STRING. For other types, use InputDataTyped.

.PARAMETER InputDataTyped
    Array of hashtables with keys 'name', 'type' (INTEGER|FLOAT|STRING|BOOLEAN|DATE|URI|USERDEFINED),
    and 'value'.

.EXAMPLE
    .\StartProcess.ps1 `
        -BaseUrl "http://your-bpm-server/AristaFlowREST" `
        -UserName "supervisor" `
        -Password "password" `
        -CallerUri "https://powershell-client" `
        -ProcessType "de.aristaflow.example.MyProcess" `
        -InputData @{ CustomerName = "Acme Corp"; OrderId = "12345" }

.EXAMPLE
    .\StartProcess.ps1 `
        -BaseUrl "http://localhost:47180/AristaFlowREST" `
        -UserName "supervisor" `
        -Password "password" `
        -CallerUri "https://powershell-client" `
        -ProcessType "de.aristaflow.example.MyProcess" `
        -InputDataTyped @(
            @{ name = "CustomerName"; type = "STRING"; value = "Acme Corp" },
            @{ name = "OrderAmount";  type = "FLOAT";  value = "1234.50"  }
        )
#>
param(
    [Parameter(Mandatory)] [string] $BaseUrl,
    [Parameter(Mandatory)] [string] $UserName,
    [Parameter(Mandatory)] [string] $Password,
    [Parameter(Mandatory)] [string] $CallerUri,
    [Parameter(Mandatory)] [string] $ProcessType,
    [hashtable]  $InputData        = @{},
    [hashtable[]] $InputDataTyped  = @()
)

$ErrorActionPreference = 'Stop'

# ---------- 1. Authenticate ----------
Write-Host "Authenticating as '$UserName'..."
$authUrl  = "$BaseUrl/OrgModelManager/OrgModelManager/GlobalSecurityManager/authentication"
$authBody = "userName=$([System.Uri]::EscapeDataString($UserName))&password=$([System.Uri]::EscapeDataString($Password))&callerUri=$([System.Uri]::EscapeDataString($CallerUri))"

$authResponse = Invoke-RestMethod `
    -Uri    $authUrl `
    -Method PUT `
    -Body   $authBody `
    -ContentType 'application/x-www-form-urlencoded'

# The server returns a JSON array; pick the first session (lowest-privilege agent position).
$session = if ($authResponse -is [array]) { $authResponse[0] } else { $authResponse }

$token      = $session.token
$sessionUri = $session.callerUri ?? $CallerUri

Write-Host "Authenticated. Token: $($token.Substring(0, [Math]::Min(8, $token.Length)))..."

$authHeaders = @{
    'x-AF-Security-Token' = $token
    'x-AF-Caller-URI'     = $sessionUri
}

# ---------- 2. Find newest instantiable template for the given process type ----------
Write-Host "Looking up instantiable templates for process type '$ProcessType'..."

$templatesUrl = "$BaseUrl/ExecutionManager/ExecutionManager/InstanceControlRest/TemplateRefIterator/instantiable-template"
$iterData     = Invoke-RestMethod -Uri $templatesUrl -Method GET -Headers $authHeaders

$allTemplates = [System.Collections.Generic.List[object]]::new()

# Collect all pages from the remote iterator
function Collect-IteratorData($iter, $baseUrl, $headers) {
    if ($iter.templRefs) {
        foreach ($t in $iter.templRefs) { $allTemplates.Add($t) }
    }
    if (-not $iter.closed -and $iter.iteratorId) {
        $nextUrl  = "$baseUrl/ExecutionManager/ExecutionManager/TemplRefRemoteIterator/$($iter.iteratorId)/next"
        $nextIter = Invoke-RestMethod -Uri $nextUrl -Method GET -Headers $headers
        Collect-IteratorData $nextIter $baseUrl $headers
    }
}

Collect-IteratorData $iterData $BaseUrl $authHeaders

Write-Host "Found $($allTemplates.Count) instantiable template(s) total."

# Filter by process type and pick the one with the highest version
$matching = $allTemplates | Where-Object { $_.processType -eq $ProcessType }

if ($matching.Count -eq 0) {
    Write-Error "No instantiable template found for process type '$ProcessType'."
    exit 1
}

# Sort by version descending; version strings may be "1.0", "2.0" etc.
$template = $matching |
    Sort-Object { [version]($_.version -replace '[^\d.]','') } -Descending |
    Select-Object -First 1

Write-Host "Using template: '$($template.name)' version $($template.version) (id=$($template.id))"

# ---------- 3. Build input DataContainer ----------
$paramValues = [System.Collections.Generic.List[object]]::new()

foreach ($key in $InputData.Keys) {
    $paramValues.Add(@{ name = $key; type = 'STRING'; value = [string]$InputData[$key] })
}
foreach ($entry in $InputDataTyped) {
    $paramValues.Add($entry)
}

$body = @{}
if ($paramValues.Count -gt 0) {
    $body = @{
        dc = @{
            values = $paramValues.ToArray()
        }
    }
}

# ---------- 4. Start the process instance ----------
Write-Host "Starting process instance..."
$startUrl = "$BaseUrl/ExecutionManager/ExecutionManager/InstanceControlRest/instance-start/simple/$($template.id)"

$startResponse = if ($paramValues.Count -gt 0) {
    Invoke-RestMethod `
        -Uri         $startUrl `
        -Method      POST `
        -Headers     $authHeaders `
        -Body        ($body | ConvertTo-Json -Depth 10) `
        -ContentType 'application/json'
} else {
    Invoke-RestMethod `
        -Uri     $startUrl `
        -Method  GET `
        -Headers $authHeaders
}

Write-Host ""
Write-Host "Process instance started successfully!"
Write-Host "  Instance ID : $($startResponse.instId)"
Write-Host "  Log ID      : $($startResponse.logId)"
