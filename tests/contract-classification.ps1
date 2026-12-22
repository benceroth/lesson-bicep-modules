# Regression cases for the compatibility boundary; no Azure or compiler required.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/lib.ps1"
function Contract($values) {
    [pscustomobject]@{ Parameters = @{ mode = [pscustomobject]@{ Type='string'; Required=$true; Allowed=@($values) } }; Outputs=@{} }
}
foreach ($case in @(
    @{ Old=@(); New=@('dev'); Bump='major' },
    @{ Old=@('dev'); New=@(); Bump='minor' },
    @{ Old=@('dev','prod'); New=@('dev'); Bump='major' },
    @{ Old=@('dev'); New=@('dev','prod'); Bump='minor' },
    @{ Old=@('dev'); New=@('dev'); Bump='patch' }
)) {
    $result = Compare-Contract (Contract $case.Old) (Contract $case.New)
    Assert-That "allowed-value transition [$($case.Old -join ',')] -> [$($case.New -join ',')]" ($result.RequiredBump -eq $case.Bump)
}
exit (Write-TestSummary)
