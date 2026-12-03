$ErrorActionPreference = 'Stop'

function Select-Drive {
    $drives = @(Get-PSDrive -PSProvider FileSystem | Sort-Object Name)
    if ($drives.Count -eq 0) {
        throw 'Không tìm thấy ổ đĩa dạng file system.'
    }

    $selected = 0
    while ($true) {
        Clear-Host
        Write-Host 'Chọn ổ đĩa để clone repository (↑/↓, Enter):' -ForegroundColor Cyan
        for ($i = 0; $i -lt $drives.Count; $i++) {
            $marker = if ($i -eq $selected) { '>' } else { ' ' }
            Write-Host "$marker $($drives[$i].Name):\"
        }

        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow' { $selected = ($selected - 1 + $drives.Count) % $drives.Count }
            'DownArrow' { $selected = ($selected + 1) % $drives.Count }
            'Enter' { return $drives[$selected].Root }
        }
    }
}

$repoUrl = (Read-Host 'Nhập link repo').Trim()
if ([string]::IsNullOrWhiteSpace($repoUrl)) {
    throw 'Link repository không được để trống.'
}
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'Không tìm thấy Git. Hãy cài Git rồi chạy lại script.'
}

$repoName = [IO.Path]::GetFileName(($repoUrl.TrimEnd('/') -replace '\.git$', ''))
if ([string]::IsNullOrWhiteSpace($repoName)) {
    throw 'Không xác định được tên thư mục từ link repository.'
}

$driveRoot = Select-Drive
$repoPath = Join-Path $driveRoot $repoName
if (Test-Path -LiteralPath $repoPath) {
    throw "Thư mục đích đã tồn tại: $repoPath"
}

Write-Host "Đang clone vào $repoPath ..." -ForegroundColor Cyan
& git clone $repoUrl $repoPath
if ($LASTEXITCODE -ne 0) {
    throw "Git clone thất bại (exit code $LASTEXITCODE)."
}

$setupScript = Join-Path $repoPath 'setup-telemetry-local.ps1'
if (-not (Test-Path -LiteralPath $setupScript)) {
    throw "Không tìm thấy script thiết lập: $setupScript"
}
& $setupScript -RepoPath $repoPath
