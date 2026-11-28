# Builds game_assets (Game + Story artboards) into one .riv and copies it into the Flutter POC.
# Needs `rive login` once. Run from game_assets:
#   powershell -ExecutionPolicy Bypass -File _ref\export_riv.ps1
$game    = Split-Path -Parent $PSScriptRoot
$flutter = "C:\Users\Amit.Kar\Documents\Rive\flutter_rive_poc"
Set-Location $game
Remove-Item build\*.riv -ErrorAction SilentlyContinue
cmd /c "rive . --verify > _ref\verify.txt 2>&1"
if (Select-String -Path _ref\verify.txt -Pattern "build failed" -Quiet) {
    Write-Host "Verify failed - send _ref\verify.txt to Claude:" -ForegroundColor Red
    Get-Content _ref\verify.txt | Select-String "error"
    exit 1
}
cmd /c "rive . --publish > _ref\publish_log.txt 2>&1"
$riv = Get-ChildItem build\*.riv -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $riv -or (Select-String -Path _ref\publish_log.txt -Pattern "build failed" -Quiet)) {
    Write-Host "No .riv was written - see _ref\publish_log.txt (run 'rive login' first if it asks)." -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force "$flutter\assets\rive" | Out-Null
Copy-Item $riv.FullName "$flutter\assets\rive\rafi_tone_game.riv" -Force
Write-Host "Copied $($riv.Name) ($([math]::Round($riv.Length/1MB,1)) MB) -> flutter_rive_poc\assets\rive\rafi_tone_game.riv" -ForegroundColor Green
Push-Location $flutter; flutter pub get | Out-Null; Pop-Location
Write-Host "Done. Stop the app, then: cd $flutter ; flutter run" -ForegroundColor Green
