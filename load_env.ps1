Get-Content .env | ForEach-Object {
    if ($_ -match '^\s*([^#=\s][^=]*)=(.*)$') {
        Set-Item -Path ("Env:" + $matches[1].Trim()) -Value $matches[2].Trim()
    }
}
Write-Host "Loaded variables from .env"