#requires -Version 7.2
Set-StrictMode -Version Latest

function Get-AliasForValue {
    param([hashtable]$Map, [string]$Value, [string]$Prefix)
    if (-not $Map.ContainsKey($Value)) {
        $Map[$Value] = '{0}-{1:D2}' -f $Prefix, ($Map.Count + 1)
    }
    return $Map[$Value]
}

function ConvertTo-PrintAudit {
    <#
    .SYNOPSIS
    Resume eventos 307 de PrintService. Los alias duran una sola ejecución.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Events)
    $keys = @{}
    $printers = @{}
    $duplicates = $ignored = $invalid = 0
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = 'Prohibit'
    $settings.XmlResolver = $null
    $settings.MaxCharactersInDocument = 1048576
    $jobs = @(foreach ($raw in $Events) {
        $reader = $null
        $stream = [IO.StringReader]::new($raw)
        try {
            $reader = [Xml.XmlReader]::Create($stream, $settings)
            $xml = [Xml.XmlDocument]::new()
            $xml.XmlResolver = $null
            $xml.Load($reader)
        } catch [Xml.XmlException] {
            $invalid++
            continue
        } finally {
            if ($reader) { $reader.Dispose() }
            $stream.Dispose()
        }

        $system = $xml.SelectSingleNode("/*[local-name()='Event']/*[local-name()='System']")
        if (!$system) { $invalid++; continue }
        $id = $system.SelectSingleNode("*[local-name()='EventID']")
        $provider = $system.SelectSingleNode("*[local-name()='Provider']/@Name")
        if (!$id -or !$provider) { $invalid++; continue }
        if ($id.InnerText -ne '307' -or $provider.Value -ne 'Microsoft-Windows-PrintService') {
            $ignored++
            continue
        }
        $computer = $system.SelectSingleNode("*[local-name()='Computer']")
        $record = $system.SelectSingleNode("*[local-name()='EventRecordID']")
        $time = $system.SelectSingleNode("*[local-name()='TimeCreated']/@SystemTime")
        $printed = $xml.SelectSingleNode("/*[local-name()='Event']/*[local-name()='UserData']/*[local-name()='DocumentPrinted']")
        if (!$computer -or !$computer.InnerText.Trim() -or !$record -or
            $record.InnerText -notmatch '^[0-9]+$' -or !$time -or !$printed) {
            $invalid++
            continue
        }
        $queue = $printed.SelectSingleNode("*[local-name()='Param5']")
        $date = [DateTimeOffset]::MinValue
        if (!$queue -or !$queue.InnerText.Trim() -or $time.Value -notmatch '(Z|[+-]\d\d:\d\d)$' -or
            ![DateTimeOffset]::TryParse($time.Value, [cultureinfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::None, [ref]$date)) {
            $invalid++
            continue
        }

        # Un ID de trabajo puede repetirse. La identidad corresponde al registro.
        $key = '{0}|{1}|{2}' -f $computer.InnerText.Trim(), $record.InnerText, $date.UtcTicks
        if ($keys.ContainsKey($key)) { $duplicates++; continue }
        $keys[$key] = $true
        $queueKey = '{0}|{1}' -f $computer.InnerText.Trim(), $queue.InnerText.Trim()
        $pagesField = $printed.SelectSingleNode("*[local-name()='Param8']")
        $count = 0
        $known = $pagesField -and [int]::TryParse($pagesField.InnerText, [ref]$count) -and $count -gt 0
        [pscustomobject]@{
            DiaUTC = $date.UtcDateTime.ToString('yyyy-MM-dd')
            Cola = Get-AliasForValue $printers $queueKey 'COLA'
            Paginas = if ($known) { $count } else { $null }
            Estado = if ($known) { 'Informado' } else { 'Sin dato' }
        }
    })
    $measured = @($jobs | Where-Object Estado -eq 'Informado')
    $total = if ($measured.Count) { ($measured | Measure-Object Paginas -Sum).Sum } else { 0 }
    [pscustomobject]@{
        Leidos = $Events.Count
        Trabajos = $jobs.Count
        PaginasInformadas = $total
        SinConteo = $jobs.Count - $measured.Count
        Duplicados = $duplicates
        Invalidos = $invalid
        Otros = $ignored
        Detalle = $jobs
    }
}

function Read-LocalPrintEvent {
    [CmdletBinding()]
    param([ValidateRange(1,168)][int]$Hours = 24)
    if (!$IsWindows) { throw 'La lectura local requiere Windows. Para la muestra, usá -Demo.' }
    $channel = 'Microsoft-Windows-PrintService/Operational'
    $log = Get-WinEvent -ListLog $channel -ErrorAction Stop
    if (!$log.IsEnabled) { throw 'El canal Operational está deshabilitado. No se hicieron cambios.' }
    $query = @{ LogName = $channel; Id = 307; StartTime = (Get-Date).AddHours(-$Hours) }
    try {
        Get-WinEvent -FilterHashtable $query -ErrorAction Stop -Oldest |
            ForEach-Object { $_.ToXml() }
    } catch {
        if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw }
    }
}

Export-ModuleMember -Function ConvertTo-PrintAudit, Read-LocalPrintEvent
