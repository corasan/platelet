# Installs platelet on Windows, or updates it:
#   irm https://raw.githubusercontent.com/corasan/platelet/main/install.ps1 | iex
#
# It puts one file into %LOCALAPPDATA%\Programs\platelet and that folder into your Path.
#   $env:PLATELET_BIN = 'DIR'        another folder
#   $env:PLATELET_VERSION = '0.1.0'  a certain version instead of the newest
#   $env:PLATELET_FROM = 'URL'       another place with the downloads and SHA256SUMS
#   $env:PLATELET_NO_PATH = '1'      leave the Path alone

# Everything is in a function, so that a download that breaks off runs nothing, and nothing stays behind in your shell.
function Install-Platelet {
    $ErrorActionPreference = 'Stop'
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'platelet: this needs a 64-bit Windows' }
    # Windows on ARM runs this one too.
    $name = 'platelet-windows-x64.zip'
    $releases = 'https://github.com/corasan/platelet/releases'
    $from = "$releases/latest/download"
    if ($env:PLATELET_VERSION) { $from = "$releases/download/v$($env:PLATELET_VERSION -replace '^v')" }
    if ($env:PLATELET_FROM) { $from = $env:PLATELET_FROM }
    $folder = Join-Path $env:LOCALAPPDATA 'Programs\platelet'
    if ($env:PLATELET_BIN) { $folder = $env:PLATELET_BIN }

    # Windows PowerShell 5 may begin with older ones, which GitHub refuses.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $tmp = Join-Path ([IO.Path]::GetTempPath()) "platelet-$([guid]::NewGuid())"
    New-Item -ItemType Directory $tmp | Out-Null
    try {
        $web = New-Object Net.WebClient
        foreach ($file in $name, 'SHA256SUMS') {
            try { $web.DownloadFile("$from/$file", (Join-Path $tmp $file)) } catch { throw "platelet: can't download $from/$file" }
        }
        $want = Get-Content (Join-Path $tmp 'SHA256SUMS') | ForEach-Object { $sum, $of = $_ -split '\s+\*?', 2; if ($of -eq $name) { $sum } }
        if (-not $want) { throw "platelet: SHA256SUMS doesn't name $name" }
        if ((Get-FileHash (Join-Path $tmp $name) -Algorithm SHA256).Hash -ne $want) {
            throw 'platelet: the download is damaged, its checksum is wrong. Nothing was installed'
        }
        Expand-Archive (Join-Path $tmp $name) (Join-Path $tmp 'files')

        $fresh = Join-Path $tmp 'files\platelet.exe'
        $version = & $fresh version
        if ($LASTEXITCODE -ne 0) { throw "platelet: the program doesn't start on this computer. Nothing was installed" }

        New-Item -ItemType Directory -Force $folder | Out-Null
        $program = Join-Path $folder 'platelet.exe'
        # Windows can't replace a program that is running, but it can rename it. The next update removes the old one.
        Remove-Item "$program.*.old" -ErrorAction SilentlyContinue
        if (Test-Path $program) { Move-Item $program "$program.$PID.old" -Force }
        Move-Item $fresh $program
        Remove-Item "$program.*.old" -ErrorAction SilentlyContinue
        "$version is in $program"

        if (-not $env:PLATELET_NO_PATH) {
            # Straight from the registry, because [Environment] would fill in every %NAME% in the Path for good.
            $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
            $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
            if (($path -split ';') -notcontains $folder) {
                $key.SetValue('Path', (@($path.TrimEnd(';'), $folder) -ne '' -join ';'), 'ExpandString')
                # Setting any variable tells the other programs to read the Path again.
                [Environment]::SetEnvironmentVariable('PLATELET_PATH_CHANGED', '1', 'User')
                [Environment]::SetEnvironmentVariable('PLATELET_PATH_CHANGED', $null, 'User')
                'It is in your Path now. Programs that are already open see it after a restart.'
            }
            $key.Close()
            if (($env:Path -split ';') -notcontains $folder) { $env:Path = "$env:Path;$folder" }
        }
        'Start with:  platelet help'
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Install-Platelet
