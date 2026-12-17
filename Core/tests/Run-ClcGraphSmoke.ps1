param(
    [string]$DelphiRoot = 'C:\IDEs\Delphi13',
    [string]$OutputDirectory = (Join-Path $env:TEMP 'Device2-ClcGraph-build')
)

$ErrorActionPreference = 'Stop'
$coreDirectory = Split-Path $PSScriptRoot -Parent
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$libraryPath = (Get-ItemProperty 'HKCU:\Software\Embarcadero\BDS\37.0\Library\Win32').'Search Path'
$oldPath = $env:PATH
Push-Location $coreDirectory
try {
    # Keep binaries separate from the running application.
    $buildCommand = '"{0}\bin\rsvars.bat" && msbuild Core.dproj /t:Make /p:Config=Debug /p:Platform=Win32 "/p:DCC_BplOutput={1}" "/p:DCC_DcpOutput={1}" /v:minimal /nologo' -f $DelphiRoot, $OutputDirectory
    & cmd /c $buildCommand
    if ($LASTEXITCODE -ne 0) { throw 'Core build failed' }

    & "$DelphiRoot\bin\dcc32.exe" -Q '-LUrtl;vcl;xmlrtl;dbrtl;Core' `
        "-U$OutputDirectory;$libraryPath" "-E$OutputDirectory" "-N0$OutputDirectory" `
        (Join-Path $PSScriptRoot 'ClcGraphSmoke.dpr')
    if ($LASTEXITCODE -ne 0) { throw 'Smoke test compilation failed' }

    $env:PATH = "$DelphiRoot\bin;C:\Users\Public\Documents\Embarcadero\Studio\37.0\Bpl;$oldPath"
    & (Join-Path $OutputDirectory 'ClcGraphSmoke.exe')
    if ($LASTEXITCODE -ne 0) { throw 'CLC graph regression test failed' }
}
finally {
    $env:PATH = $oldPath
    Pop-Location
}
