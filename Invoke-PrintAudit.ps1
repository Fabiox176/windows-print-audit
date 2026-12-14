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
# El HTML es autónomo. Solo incrustar los cuatro campos públicos de cada trabajo.
$jobs = @($result.Detalle | Select-Object DiaUTC, Cola, Paginas, Estado)
$data = ConvertTo-Json -InputObject $jobs -Compress -EscapeHandling EscapeHtml
$css = Get-Content (Join-Path $PSScriptRoot 'src/dashboard.css') -Raw
$js = Get-Content (Join-Path $PSScriptRoot 'src/dashboard.js') -Raw
$report.Replace('{{Mode}}', $label).Replace('{{Style}}', $css).Replace('{{Script}}', $js).Replace('{{Data}}', $data) |
    Set-Content -LiteralPath (Join-Path $dir 'informe.html') -Encoding utf8
$result | Select-Object -Property * -ExcludeProperty Detalle | Format-List
Write-Host "Informe: $dir/informe.html"
