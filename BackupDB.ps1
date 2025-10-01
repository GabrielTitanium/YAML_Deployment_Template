param(
    [string]$ServerInstance    = "$(ServerInstance)",
    [string]$DatabaseName      = "$(databaseName)",
    [string]$BackupDirectory   = "$(BackupDirectory)",
    [string]$DatabaseUserName  = "$(databaseUserName)",
    [string]$DatabasePassword  = "$(databasePassword)",
    [string]$BackupFileName    = "$(BackupFileName)"  # optional; if not provided, a default name will be generated
)

#— verify that the backup folder exists
if (-not (Test-Path $dir)) {
Write-Host "ERROR: Backup directory '$dir' does not exist."
exit 1
}

# if no filename was supplied, generate one as "<Database>_pre-upgrade_<yyyy-MM-dd>.bak"
$file = $env:BackupFileName
if ([string]::IsNullOrEmpty($file)) {
$file = "$($db)-pre-upgrade_$(Get-Date -Format yyyy-MM-dd).bak"
}

$path = Join-Path $dir $file

#— if a file already exists with that name, delete it
if (Test-Path $path) {
Write-Host "Overwriting existing backup: $path"
Remove-Item $path -Force
}

#— build the T-SQL BACKUP command and connection string (with TrustServerCertificate=True)
$qry = "BACKUP DATABASE [$db] TO DISK = N'$path' WITH NOFORMAT, INIT, NAME = N'$db-Full Database Backup', SKIP, STATS = 10;"
$cs  = "Server=$si;Database=$db;User ID=$user;Password=$pass;TrustServerCertificate=True;"

Write-Host "Starting backup of '$db' to '$path'..."
try {
    Invoke-Sqlcmd -ConnectionString $cs -Query $qry
    Write-Host "✔ Backup completed successfully."
    Write-Host "Backup file: $path"
    #— export the final path as a pipeline (output) variable
    Write-Host "##vso[task.setvariable variable=BackupFilePath;isOutput=true]$path"
}
catch {
    Write-Error "Backup failed: $($_.Exception.Message)"
    exit 1
}