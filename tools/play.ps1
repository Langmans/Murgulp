# The game in a Windows terminal, live on the keys: arrows or W A S D, P pauses, Q or Esc stops.
# From the repository's root: .\tools\play.ps1, or .\tools\play.ps1 hard (easy, normal). With -Demo
# it plays by itself, until a key to swim.
#
# Plain Lua cannot see a key without Enter, so this script reads them and hands tools\play.lua --live
# one line per frame, with the key pressed in it or none.

param([ValidateSet("easy", "normal", "hard")][string]$Difficulty = "normal", [switch]$Demo)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$lua = @("$root\.lua\bin\lua.exe", "$root\..\.lua\bin\lua.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $lua) { $lua = (Get-Command lua).Source }

$FRAME = 1000 / 30 # milliseconds; the same as in play.lua
$KEYS = @{ UpArrow = "w"; LeftArrow = "a"; DownArrow = "s"; RightArrow = "d"; W = "w"; A = "a"; S = "s"; D = "d"; P = "p" }

$start = [Diagnostics.ProcessStartInfo]::new($lua, "tools/play.lua --live $Difficulty $(if ($Demo) { "demo" })")
$start.WorkingDirectory = $root
$start.UseShellExecute = $false
$start.RedirectStandardInput = $true
$game = [Diagnostics.Process]::Start($start)
try {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $frames = 0
    :play while (-not $game.HasExited) {
        $line = ""
        while ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true).Key.ToString()
            if ($key -in "Q", "Escape") { break play }
            if ($KEYS[$key]) { $line = $KEYS[$key] }
        }
        $game.StandardInput.WriteLine($line)
        $game.StandardInput.Flush()
        $frames++
        $rest = $frames * $FRAME - $clock.ElapsedMilliseconds
        if ($rest -gt 0) { Start-Sleep -Milliseconds $rest }
    }
} finally {
    if (-not $game.HasExited) {
        $game.StandardInput.Close()
        if (-not $game.WaitForExit(1000)) { $game.Kill() }
    }
    # Ctrl-C ends the game before it can show the cursor again.
    [Console]::CursorVisible = $true
}
