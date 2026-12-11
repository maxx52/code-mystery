param(
	[string]$OutputDir = (Join-Path $PSScriptRoot '..\..\public\audio\alchemy')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$dir = [IO.Path]::GetFullPath($OutputDir)
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$source = Join-Path $PSScriptRoot 'alchemy_narration.json'
$lines = Get-Content -LiteralPath $source -Raw -Encoding UTF8 | ConvertFrom-Json

$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voice = $synth.GetInstalledVoices() | Where-Object { $_.VoiceInfo.Culture.Name -eq 'ru-RU' } | Select-Object -First 1
if (-not $voice) { throw 'A Russian SAPI voice is required.' }
$synth.SelectVoice($voice.VoiceInfo.Name)
$synth.Rate = 1
for ($i = 0; $i -lt $lines.Count; $i++) {
	$path = Join-Path $dir (($i + 1).ToString() + '.wav')
	$synth.SetOutputToWaveFile($path)
	$synth.Speak($lines[$i])
	$synth.SetOutputToNull()
	$length = (New-Object IO.FileInfo($path)).Length
	Write-Output ("{0}: {1} bytes" -f $path, $length)
}
$synth.Dispose()
