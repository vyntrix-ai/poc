# Builds the Story .riv (its own Rive project, so the app never loads the game's images with it)
# and copies it into the Flutter POC as assets\rive\rafi_story.riv.
# Run from C:\Users\Amit.Kar\Documents\Rive\flutter_rive_poc\rive_story   (needs `rive login` once)
$flutter = Resolve-Path ".."
Remove-Item build\*.riv -ErrorAction SilentlyContinue
cmd /c "rive . --verify > verify.txt 2>&1"
if (Select-String -Path verify.txt -Pattern "build failed" -Quiet) {
    Write-Host "Verify failed - send rive_story\verify.txt to Claude:" -ForegroundColor Red
    Get-Content verify.txt | Select-String "error"
    exit 1
}
cmd /c "rive . --publish > publish_log.txt 2>&1"
$riv = Get-ChildItem build\*.riv -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $riv -or (Select-String -Path publish_log.txt -Pattern "build failed" -Quiet)) {
    Write-Host "No .riv was written - see rive_story\publish_log.txt (run 'rive login' first if it asks)." -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force "$flutter\assets\rive" | Out-Null
Copy-Item $riv.FullName "$flutter\assets\rive\rafi_story.riv" -Force
Write-Host "Copied $($riv.Name) ($([math]::Round($riv.Length/1MB,1)) MB) -> assets\rive\rafi_story.riv" -ForegroundColor Green
