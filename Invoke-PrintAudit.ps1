#requires -Version 7.2
[CmdletBinding(DefaultParameterSetName='Demo')]
param(
    [Parameter(ParameterSetName='Demo')][switch]$Demo,
    [Parameter(Mandatory,ParameterSetName='Local')][switch]$Local,
    [Parameter(ParameterSetName='Local')][ValidateRange(1,168)][int]$Hours = 24,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src/PrintAudit.psm1') -Force
if ($Local) {
    $events = @(Read-LocalPrintEvent -Hours $Hours)
    $mode = 'local'
} else {
    $sample = [xml](Get-Content (Join-Path $PSScriptRoot 'samples/events.xml') -Raw)
    $events = @($sample.Events.Event | ForEach-Object { $_.OuterXml })
    $mode = 'demo'
}
$result = ConvertTo-PrintAudit -Events $events
if ($PassThru) { return $result }
$dir = Join-Path $PSScriptRoot "output/$mode"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$csv = Join-Path $dir 'trabajos.csv'
if ($result.Trabajos) {
    $result.Detalle | Export-Csv -LiteralPath $csv -Encoding utf8BOM -NoTypeInformation
} else {
    '"DiaUTC","Cola","Paginas","Estado"' | Set-Content -LiteralPath $csv -Encoding utf8BOM
}
$result | Select-Object -ExcludeProperty Detalle -Property * |
    ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'resumen.json')
$report = Get-Content (Join-Path $PSScriptRoot 'src/report.html') -Raw
foreach ($field in 'Leidos','Trabajos','PaginasInformadas','SinConteo','Duplicados','Invalidos','Otros') {
    $report = $report.Replace("{{$field}}", [string]$result.$field)
}
$label = if ($Local) { "WINDOWS / ÚLTIMAS $Hours H" } else { 'DEMO / DATOS SINTÉTICOS' }
$rows = foreach ($group in ($result.Detalle | Group-Object Cola | Sort-Object Name)) {
    $known = @($group.Group | Where-Object Estado -eq 'Informado')
    $sum = if ($known.Count) { ($known | Measure-Object Paginas -Sum).Sum } else { '—' }
    $missing = $group.Count - $known.Count
    "<tr><th>$($group.Name)</th><td>$($group.Count)</td><td>$sum</td><td>$missing</td></tr>"
}
if (!$rows) { $rows = '<tr><td colspan="4">Sin eventos válidos para este período.</td></tr>' }
$report.Replace('{{Mode}}', $label).Replace('{{Rows}}', ($rows -join [Environment]::NewLine)) |
    Set-Content -LiteralPath (Join-Path $dir 'informe.html') -Encoding utf8
$result | Select-Object -Property * -ExcludeProperty Detalle | Format-List
Write-Host "Informe: $dir/informe.html"
