<#
.SYNOPSIS
    Runs the standard help desk network checks on a Windows PC and prints a PASS / WARN / FAIL report.

.DESCRIPTION
    Checks bottom-up, in the same order as the troubleshooting flowchart in docs/windows-client:
    link, IP configuration (DHCP, APIPA, duplicate address), default gateway, internet by IP,
    DNS, hosts file, proxy and firewall. Each check maps to one of the eight lab scenarios.

    The report is short enough to paste into a ticket. The script is read-only: it changes nothing.

.PARAMETER InterfaceAlias
    Network adapter to test. Default: the adapter that holds the default route,
    otherwise the first adapter that is Up.

.PARAMETER InternetHost
    IP address for the internet test (TCP port 443). Default: 1.1.1.1

.PARAMETER DnsName
    Name for the DNS test. Default: microsoft.com

.PARAMETER OutFile
    Optional path for a text copy of the report, for example to attach it to a ticket.

.PARAMETER PassThru
    Also return the results as objects (for further processing).

.EXAMPLE
    .\Test-NetworkHealth.ps1

.EXAMPLE
    .\Test-NetworkHealth.ps1 -OutFile "$env:USERPROFILE\Desktop\network-report.txt"

.NOTES
    Author: Cedric Ahiato · Project 08 (Northwind IT portfolio) · Windows PowerShell 5.1 and PowerShell 7
#>
[CmdletBinding()]
param(
    [string]$InterfaceAlias,
    [string]$InternetHost = '1.1.1.1',
    [string]$DnsName = 'microsoft.com',
    [string]$OutFile,
    [switch]$PassThru
)

$results = New-Object System.Collections.Generic.List[object]

function Add-Result {
    param(
        [string]$Check,
        [ValidateSet('PASS', 'WARN', 'FAIL', 'INFO')][string]$Status,
        [string]$Detail
    )
    $results.Add([pscustomobject]@{ Check = $Check; Status = $Status; Detail = $Detail })
}

# --- Which adapter? -----------------------------------------------------------------------
if (-not $InterfaceAlias) {
    $defaultRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Sort-Object RouteMetric | Select-Object -First 1
    if ($defaultRoute) {
        $InterfaceAlias = $defaultRoute.InterfaceAlias
    }
    else {
        $InterfaceAlias = (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1).Name
    }
}

# --- 1. Link ------------------------------------------------------------------------------
$linkOk = $false
$adapter = $null
if ($InterfaceAlias) { $adapter = Get-NetAdapter -Name $InterfaceAlias -ErrorAction SilentlyContinue }

if (-not $adapter) {
    Add-Result 'Link' 'FAIL' 'No active network adapter found: cable, Wi-Fi or disabled adapter'
}
elseif ($adapter.Status -ne 'Up') {
    Add-Result 'Link' 'FAIL' "Adapter '$InterfaceAlias' is $($adapter.Status): cable, Wi-Fi or disabled adapter"
}
else {
    Add-Result 'Link' 'PASS' "Adapter '$InterfaceAlias' is Up ($($adapter.LinkSpeed))"
    $linkOk = $true
}

if ($linkOk) {
    # --- 2. IP configuration -------------------------------------------------------------
    $ipInterface = Get-NetIPInterface -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction SilentlyContinue
    $addresses   = @(Get-NetIPAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction SilentlyContinue)
    $duplicate   = $addresses | Where-Object AddressState -eq 'Duplicate' | Select-Object -First 1
    $usable      = $addresses | Where-Object AddressState -eq 'Preferred' | Select-Object -First 1

    if ($duplicate) {
        Add-Result 'Duplicate IP' 'FAIL' "$($duplicate.IPAddress) is already used by another device (System log, event 4199)"
    }

    if (-not $usable) {
        Add-Result 'IP address' 'FAIL' 'No usable IPv4 address'
    }
    elseif ($usable.IPAddress -like '169.254.*') {
        Add-Result 'IP address' 'FAIL' "$($usable.IPAddress) (APIPA): no answer from a DHCP server, or address conflict"
    }
    else {
        Add-Result 'IP address' 'PASS' "$($usable.IPAddress)/$($usable.PrefixLength)"
    }

    if ($ipInterface -and [string]$ipInterface.Dhcp -eq 'Disabled') {
        Add-Result 'DHCP' 'WARN' 'Static IP configured: client PCs should normally use DHCP'
    }
    else {
        Add-Result 'DHCP' 'PASS' 'Enabled'
    }

    # --- 3. Default gateway --------------------------------------------------------------
    $gateway = (Get-NetRoute -InterfaceAlias $InterfaceAlias -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Sort-Object RouteMetric | Select-Object -First 1).NextHop

    if (-not $gateway) {
        Add-Result 'Gateway' 'FAIL' 'No default gateway configured'
    }
    elseif (Test-Connection -ComputerName $gateway -Count 2 -Quiet) {
        Add-Result 'Gateway' 'PASS' "$gateway answers"
    }
    else {
        Add-Result 'Gateway' 'FAIL' "$gateway does not answer: wrong gateway, wrong subnet or gateway down"
    }

    # --- 4. Internet by IP (ignores DNS and proxy) ---------------------------------------
    $tcpOk = Test-NetConnection -ComputerName $InternetHost -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue
    if ($tcpOk) {
        Add-Result 'Internet (IP)' 'PASS' "TCP 443 to $InternetHost works"
    }
    else {
        Add-Result 'Internet (IP)' 'FAIL' "TCP 443 to $InternetHost fails: routing, gateway or upstream problem"
    }

    # --- 5. DNS ----------------------------------------------------------------------------
    $dnsServers = (Get-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses
    if ($dnsServers) {
        Add-Result 'DNS servers' 'INFO' ($dnsServers -join ', ')
    }
    else {
        Add-Result 'DNS servers' 'FAIL' 'No DNS server configured'
    }

    try {
        # -DnsOnly asks the DNS server itself and ignores the hosts file
        $answer = Resolve-DnsName -Name $DnsName -Type A -DnsOnly -QuickTimeout -ErrorAction Stop |
            Where-Object Type -eq 'A' | Select-Object -First 1
        Add-Result 'DNS lookup' 'PASS' "$DnsName -> $($answer.IPAddress)"
    }
    catch {
        Add-Result 'DNS lookup' 'FAIL' "Cannot resolve $DnsName`: DNS server wrong or unreachable"
    }
}

# --- 6. Hosts file (checked even without link) ------------------------------------------
$hostsPath = Join-Path $env:windir 'System32\drivers\etc\hosts'
$hostsEntries = @(Get-Content -Path $hostsPath -ErrorAction SilentlyContinue |
    Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') })
if ($hostsEntries.Count -gt 0) {
    Add-Result 'Hosts file' 'WARN' ("$($hostsEntries.Count) active entry/entries override DNS: " + ($hostsEntries -join ' | '))
}
else {
    Add-Result 'Hosts file' 'PASS' 'No active entries'
}

# --- 7. Proxy ----------------------------------------------------------------------------
$internetSettings = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
if ($internetSettings -and $internetSettings.ProxyEnable -eq 1) {
    Add-Result 'Proxy (user)' 'WARN' "Proxy $($internetSettings.ProxyServer) is set: browsers and web apps use it"
}
else {
    Add-Result 'Proxy (user)' 'PASS' 'No proxy'
}

$winHttp = (netsh winhttp show proxy) -join ' '
if ($winHttp -match 'Direct access|Direkter Zugriff') {
    Add-Result 'Proxy (WinHTTP)' 'PASS' 'Direct access'
}
else {
    Add-Result 'Proxy (WinHTTP)' 'WARN' 'System-wide WinHTTP proxy is set (netsh winhttp show proxy)'
}

# --- 8. Firewall -------------------------------------------------------------------------
$disabledProfiles = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { [string]$_.Enabled -eq 'False' })
if ($disabledProfiles.Count -gt 0) {
    Add-Result 'Firewall' 'WARN' ('Turned OFF for: ' + (($disabledProfiles | ForEach-Object Name) -join ', '))
}
else {
    Add-Result 'Firewall' 'PASS' 'On for all profiles'
}

# --- Report ------------------------------------------------------------------------------
$header = "Network health check | $env:COMPUTERNAME | adapter '$InterfaceAlias' | $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$lines  = foreach ($r in $results) { '[{0}] {1,-16} {2}' -f $r.Status, $r.Check, $r.Detail }

$firstFail = $results | Where-Object Status -eq 'FAIL' | Select-Object -First 1
$warnings  = @($results | Where-Object Status -eq 'WARN')
if ($firstFail) {
    $summary = "RESULT: PROBLEM FOUND. Start with the first FAIL: $($firstFail.Check). Check the warnings too."
}
elseif ($warnings.Count -gt 0) {
    $summary = "RESULT: Network works, but $($warnings.Count) warning(s) need a look."
}
else {
    $summary = 'RESULT: All checks passed.'
}

Write-Host ''
Write-Host $header -ForegroundColor Cyan
foreach ($r in $results) {
    $color = switch ($r.Status) { 'PASS' { 'Green' } 'WARN' { 'Yellow' } 'FAIL' { 'Red' } default { 'Gray' } }
    Write-Host ('[{0}] {1,-16} {2}' -f $r.Status, $r.Check, $r.Detail) -ForegroundColor $color
}
Write-Host $summary -ForegroundColor Cyan
Write-Host ''

if ($OutFile) {
    @($header) + $lines + @($summary) | Set-Content -Path $OutFile -Encoding UTF8
    Write-Host "Report saved to $OutFile"
}

if ($PassThru) { $results }
