# Build checks + screenshots. Run from C:\Users\Amit.Kar\Documents\Rive\game_assets
cmd /c "rive . --verify > _ref\verify.txt 2>&1"
cmd /c "rive inspect . --summary > _ref\inspect.txt 2>&1"
cmd /c "rive . --screenshot=_ref\shot_t0.png --advance=1 > _ref\shot_log.txt 2>&1"
cmd /c "rive . --screenshot=_ref\shot_t300.png --advance=300 >> _ref\shot_log.txt 2>&1"
cmd /c "echo help | rive . --commands > _ref\commands_help.txt 2>&1"
Write-Host "Done - tell Claude."
