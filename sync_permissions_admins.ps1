[CmdletBinding()]
param(
    [string] $Roster,
    [string] $Players
)

$ErrorActionPreference = 'Stop'
if (-not $Roster) {
    $Roster = Join-Path $PSScriptRoot 'config/PermissionsFramework/admin-roster.json'
}
if (-not $Players) {
    $Players = Join-Path $PSScriptRoot 'config/PermissionsFramework/Players'
}
$Players = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Players)
$rosterConfig = Get-Content -LiteralPath $Roster -Raw -Encoding UTF8 | ConvertFrom-Json
if ($rosterConfig.Grant -isnot [array] -or $rosterConfig.Revoke -isnot [array]) {
    throw 'The admin roster requires Grant and Revoke arrays.'
}

$identities = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$managedIds = $rosterConfig.Grant + $rosterConfig.Revoke
foreach ($id in $managedIds) {
    if ($id -isnot [string] -or $id -cnotmatch '\A[A-Za-z0-9_-]{43}\z') {
        throw 'Use the 43-character PermissionsFramework player filename without .json.'
    }
    if (-not $identities.Add($id)) {
        throw 'A PermissionsFramework player is listed more than once in the admin roster.'
    }
}

$updates = foreach ($id in $managedIds) {
    $grant = $id -cin $rosterConfig.Grant
    $path = Join-Path $Players "$id.json"
    $exists = Test-Path -LiteralPath $path
    if (-not $exists -and -not $grant) {
        continue
    }

    $original = $null
    if ($exists) {
        $original = [IO.File]::ReadAllText($path)
        $player = ConvertFrom-Json -InputObject $original
        if ($player -isnot [pscustomobject] -or $player.Roles -isnot [array]) {
            throw 'A managed player file has an invalid Roles array.'
        }
    } else {
        $player = [pscustomobject]@{ Roles = @() }
    }

    $adminRoles = @($player.Roles | Where-Object { $_ -ieq 'admin' })
    if ($grant -and $adminRoles.Count -eq 1 -and $adminRoles[0] -ceq 'admin') {
        continue
    }
    if (-not $grant -and $adminRoles.Count -eq 0) {
        continue
    }

    $player.Roles = @($player.Roles | Where-Object { $_ -ine 'admin' })
    if ($grant) {
        $player.Roles += 'admin'
    } elseif ($player.Roles.Count -eq 0) {
        $player.Roles = @('everyone')
    }

    [pscustomobject]@{
        Path = $path
        Original = $original
        Content = ($player | ConvertTo-Json -Depth 100) + [Environment]::NewLine
    }
}

if ($updates) {
    [void] [IO.Directory]::CreateDirectory($Players)
    foreach ($update in $updates) {
        $temporary = Join-Path $Players ([IO.Path]::GetRandomFileName())
        try {
            [IO.File]::WriteAllText($temporary, $update.Content)
            if ($null -eq $update.Original) {
                [IO.File]::Move($temporary, $update.Path)
            } else {
                if ([IO.File]::ReadAllText($update.Path) -cne $update.Original) {
                    throw 'A managed player file changed during admin sync. Stop the server and retry.'
                }
                [IO.File]::Replace($temporary, $update.Path, [NullString]::Value)
            }
        } finally {
            [IO.File]::Delete($temporary)
        }
    }
}

Write-Output "PermissionsFramework admin roster synced ($($updates.Count) player files changed)."
