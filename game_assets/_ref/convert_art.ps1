# Converts every art\*.svg into editable Rive markup (local, free, no login).
# Run from C:\Users\Amit.Kar\Documents\Rive\game_assets
Remove-Item _ref\convert_log.txt -ErrorAction SilentlyContinue
foreach ($f in Get-ChildItem art\*.svg) {
    $outPath = "art\$($f.BaseName).rml"
    $outArg  = "--out=$outPath"
    "== $($f.Name)" | Out-File -Append _ref\convert_log.txt -Encoding utf8
    cmd /c "rive svg `"$($f.FullName)`" $outArg --force 2>&1" | Out-File -Append _ref\convert_log.txt -Encoding utf8
}
cmd /c "rive . --verify > _ref\verify.txt 2>&1"
cmd /c "rive inspect . --summary > _ref\inspect.txt 2>&1"
Write-Host "Done - tell Claude."
