param([string]$Server='localhost')
$ErrorActionPreference='Stop'
$Database='FoodFactoryTraceability_'+[guid]::NewGuid().ToString('N')
$results=Join-Path $PSScriptRoot 'Results'
$exports=Join-Path $results 'Query_Exports'
[void][IO.Directory]::CreateDirectory($exports)
$log=Join-Path $results 'RUN_LOG.txt'
$status=Join-Path $results 'QUERY_RESULTS.md'
$passed=0
$failed=0
function Write-RunLine([string]$line) {
    Add-Content $log ("{0:u} {1}" -f (Get-Date).ToUniversalTime(),$line) -Encoding UTF8
}
function Invoke-FactoryScript($file) {
    $db=if($file.Name.StartsWith('01_')){'master'}else{$Database}
    Write-RunLine $file.Name
    $lines=& sqlcmd -S $Server -E -C -d $db -v "FactoryDB=$Database" -I -b -W -h -1 -f 65001 -i $file.FullName 2>&1
    $code=$LASTEXITCODE
    foreach($line in $lines){
        if("$line".Trim()){
            Write-RunLine "$line"
            if("$line" -match '^PASS '){$script:passed++}
            if("$line" -match '^FAIL '){$script:failed++}
        }
    }
    if($code -ne 0){throw "sqlcmd failed in $file"}
}
Set-Content $log "Database $Database" -Encoding UTF8
Set-Content $status "# Query exports from $Database" -Encoding UTF8
try {
    $design=Join-Path (Split-Path $PSScriptRoot) '2_Database_Design\SQL'
    $files=@(Get-ChildItem $design,"$PSScriptRoot\SQL" -Filter '*.sql' | Sort-Object Name)
    if($files.Count -ne 11){throw 'Expected 11 scripts'}
    foreach($file in $files[0..9]){
        if($file.Name.StartsWith('08_')){
            # Preserve types and both Q01 grids without parsing padded sqlcmd text.
            $cs=New-Object System.Data.SqlClient.SqlConnectionStringBuilder
            $cs['Data Source']=$Server
            $cs['Initial Catalog']=$Database
            $cs['Integrated Security']=$true
            $cs['TrustServerCertificate']=$true
            $connection=New-Object System.Data.SqlClient.SqlConnection($cs.ConnectionString)
            $connection.Open()
            $blocks=(Get-Content $file.FullName -Raw -Encoding UTF8) -split '(?m)^GO\s*$'
            $count=0
            foreach($block in $blocks){
                if($block -notmatch '(?m)^-- (Q\d\d_\w+) \| (.+)$'){continue}
                $name=$Matches[1]
                $inputLabel=$Matches[2].Trim()
                $cmd=$connection.CreateCommand()
                $cmd.CommandText=$block
                $data=New-Object System.Data.DataSet
                $adapter=New-Object System.Data.SqlClient.SqlDataAdapter($cmd)
                [void]$adapter.Fill($data)
                $grid=0
                foreach($t in $data.Tables){
                    $grid++
                    $label=if($grid -eq 1){$name}else{$name+'_LoosePacks'}
                    $header="# $label | $inputLabel"
                    $out=Join-Path $exports $label
                    $cols=@($t.Columns | ForEach-Object {$_.ColumnName})
                    $rows=@(foreach($row in $t.Rows){
                        $obj=[ordered]@{}
                        foreach($col in $cols){
                            $v=$row[$col]
                            if($v -is [datetime]){$v=$v.ToString('s')}
                            if($v -is [decimal]){$v=$v.ToString([cultureinfo]::InvariantCulture)}
                            $obj[$col]=$v
                        }
                        [pscustomobject]$obj
                    })
                    $header | Set-Content "$out.csv" -Encoding UTF8
                    if($rows.Count){$rows | ConvertTo-Csv -NoTypeInformation | Add-Content "$out.csv" -Encoding UTF8}
                    else{($cols -join ',') | Add-Content "$out.csv" -Encoding UTF8}
                    $header,($cols -join ' | '),('-' * 72) | Set-Content "$out.txt" -Encoding UTF8
                    foreach($item in $rows){($item.psobject.Properties.Value -join ' | ') | Add-Content "$out.txt" -Encoding UTF8}
                    $summary="$label | $inputLabel | $($rows.Count) rows"
                    Write-RunLine $summary
                    Add-Content $status "- [$summary](Query_Exports/$label.txt) ([CSV](Query_Exports/$label.csv))" -Encoding UTF8
                }
                if($name.StartsWith('Q01')){
                    # Repeat the same trace for sugar to catch a hidden flour filter.
                    $cmd.CommandText=$block.Replace("N'L01'","N'L02'")
                    $other=New-Object System.Data.DataSet
                    [void]$adapter.Fill($other)
                    if($other.Tables[0].Rows.Count -ne 17){throw 'Sugar trace incomplete'}
                    Write-RunLine 'Additional Q01 check for L02 returned 17 pallets'
                }
                if($grid -ne (1+[int]$name.StartsWith('Q01'))){throw "Unexpected grids in $name"}
                $count++
            }
            if($count -ne 8){throw 'Expected eight queries'}
        } else {Invoke-FactoryScript $file}
    }
    if($passed -ne 86){throw "Expected 86 completed checks, got $passed"}
    if($failed){throw 'Test failure'}
    Write-RunLine "Tests passed=$passed failed=$failed"
    Add-Content $status "Completed on $([datetime]::Now.ToString('s')). Skip the first comment line when importing CSV." -Encoding UTF8
    Write-Output "$Database | Tests passed=$passed failed=$failed"
} catch {
    Write-RunLine "Run aborted. Passed=$passed failed=$failed. $_"
    throw
} finally {if($connection){$connection.Dispose()}}




