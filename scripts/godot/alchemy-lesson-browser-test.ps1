param(
	[string]$Url = 'http://127.0.0.1:5173/',
	[int]$DebugPort = 9333,
	[int]$TimeoutSeconds = 90
)
$ErrorActionPreference = 'Stop'

$EdgeCandidates = @(
	'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
	'C:\Program Files\Microsoft\Edge\Application\msedge.exe'
)
$Edge = $EdgeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Edge) { throw 'Microsoft Edge was not found.' }
try { $null = Invoke-WebRequest -Uri $Url -TimeoutSec 3 } catch { throw "Vite is not reachable at $Url." }

$Profile = Join-Path $env:TEMP ('code-mystery-alchemy-edge-' + [guid]::NewGuid().ToString('N'))
$ShotDir = Join-Path $PSScriptRoot '..\..\docs\graphics\alchemy-lab-8'
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null
$Socket = $null
$script:NextId = 0
$script:BrowserErrors = [Collections.Generic.List[string]]::new()

function Send-Cdp([string]$Method, [hashtable]$Parameters = @{}) {
	$script:NextId++
	$id = $script:NextId
	$json = @{ id = $id; method = $Method; params = $Parameters } | ConvertTo-Json -Compress -Depth 20
	$bytes = [Text.Encoding]::UTF8.GetBytes($json)
	$segment = [ArraySegment[byte]]::new($bytes)
	$null = $Socket.SendAsync($segment, [Net.WebSockets.WebSocketMessageType]::Text, $true, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
	return $id
}

function Receive-Cdp {
	$buffer = New-Object byte[] 65536
	$builder = [Text.StringBuilder]::new()
	do {
		$segment = [ArraySegment[byte]]::new($buffer)
		$part = $Socket.ReceiveAsync($segment, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
		if ($part.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'Edge closed the DevTools socket.' }
		$null = $builder.Append([Text.Encoding]::UTF8.GetString($buffer, 0, $part.Count))
	} while (-not $part.EndOfMessage)
	$message = $builder.ToString() | ConvertFrom-Json
	if ($message.method -in @('Runtime.exceptionThrown', 'Log.entryAdded')) {
		$script:BrowserErrors.Add((ConvertTo-Json -InputObject $message -Compress -Depth 12))
	}
	return $message
}

function Invoke-Cdp([string]$Method, [hashtable]$Parameters = @{}) {
	$id = Send-Cdp $Method $Parameters
	while ($true) {
		$message = Receive-Cdp
		if ($message.id -eq $id) {
			if ($message.error) { throw "DevTools $Method failed: $($message.error.message)" }
			return $message.result
		}
	}
}

function Eval-Js([string]$Expression) {
	$result = Invoke-Cdp 'Runtime.evaluate' @{ expression = $Expression; returnByValue = $true; awaitPromise = $true }
	if ($result.exceptionDetails) { throw "Browser JS failed: $($result.exceptionDetails.text)" }
	return $result.result.value
}

function Wait-Js([string]$Expression, [int]$Seconds = 10) {
	$deadline = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $deadline) {
		if (Eval-Js $Expression) { return $true }
		Start-Sleep -Milliseconds 200
	}
	return $false
}

function Click-Text([string]$Text) {
	$encoded = $Text | ConvertTo-Json -Compress
	return [bool](Eval-Js "(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.textContent.includes($encoded));if(!b)return false;b.click();return true})()")
}

function Click-TrustedText([string]$Text) {
	$encoded = $Text | ConvertTo-Json -Compress
	$rect = Eval-Js "(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.textContent.includes($encoded));if(!b)return null;const r=b.getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})()"
	if (-not $rect) { return $false }
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $rect.x; y = $rect.y; button = 'left'; buttons = 1; clickCount = 1 }
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $rect.x; y = $rect.y; button = 'left'; buttons = 0; clickCount = 1 }
	return $true
}

function Set-Code([string]$Code) {
	$encoded = $Code | ConvertTo-Json -Compress
	return [bool](Eval-Js "(()=>{const t=document.querySelector('#alchemy-code');if(!t)return false;const s=Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype,'value').set;s.call(t,$encoded);t.dispatchEvent(new Event('input',{bubbles:true}));return true})()")
}

function Check-Task([int]$Percent) {
	$clicked = Click-Text 'Проверить свойства'
	if (-not $clicked) { throw 'The alchemy check button was not found.' }
	if (-not (Wait-Js "document.querySelector('.lab-progress')?.textContent.includes('$Percent%')" 12)) {
		throw "The kettle did not reach $Percent% after a task. State: $(Eval-Js "document.querySelector('.alchemy')?.innerText||''")"
	}
}

function Save-Shot([string]$Name) {
	$shot = Invoke-Cdp 'Page.captureScreenshot' @{ format = 'png'; captureBeyondViewport = $false }
	[IO.File]::WriteAllBytes((Join-Path $ShotDir $Name), [Convert]::FromBase64String($shot.data))
}

try {
	$arguments = @(
		('--remote-debugging-port=' + $DebugPort),
		'--remote-debugging-address=127.0.0.1',
		('--user-data-dir=' + $Profile),
		'--no-first-run',
		'--no-default-browser-check',
		'--disable-extensions',
		'--window-size=1280,720',
		'--force-device-scale-factor=1',
		'--disable-dev-shm-usage',
		'about:blank'
	)
	$edgeProcess = Start-Process -FilePath $Edge -ArgumentList $arguments -PassThru -WindowStyle Normal
	Start-Sleep -Seconds 2
	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	$targets = $null
	while ((Get-Date) -lt $deadline) {
		try { $targets = Invoke-RestMethod -Uri "http://127.0.0.1:$DebugPort/json/list" -TimeoutSec 2; break }
		catch { Start-Sleep -Milliseconds 500 }
	}
	if (-not $targets) { throw 'Edge DevTools did not bind in time.' }
	$page = $targets | Where-Object { $_.type -eq 'page' -and $_.url -eq 'about:blank' } | Select-Object -First 1
	if (-not $page) { $page = $targets | Where-Object { $_.type -eq 'page' } | Select-Object -First 1 }
	$Socket = [Net.WebSockets.ClientWebSocket]::new()
	$Socket.Options.KeepAliveInterval = [TimeSpan]::FromSeconds(15)
	$null = $Socket.ConnectAsync([Uri]$page.webSocketDebuggerUrl, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
	$null = Invoke-Cdp 'Runtime.enable'
	$null = Invoke-Cdp 'Log.enable'
	$null = Invoke-Cdp 'Page.enable'
	$bootstrap = Invoke-Cdp 'Page.addScriptToEvaluateOnNewDocument' @{ source = "localStorage.setItem('code-mystery-progress-v1',JSON.stringify(['portal']));localStorage.setItem('code-mystery-mastery-v1','[]');localStorage.setItem('code-mystery-crystals-v1','3');localStorage.setItem('code-mystery-alchemy-v1','0');" }
	$null = Invoke-Cdp 'Emulation.setFocusEmulationEnabled' @{ enabled = $true }
	$null = Invoke-Cdp 'Emulation.setDeviceMetricsOverride' @{ width = 1280; height = 720; deviceScaleFactor = 1; mobile = $false }
	$null = Invoke-Cdp 'Page.navigate' @{ url = $Url }
	if (-not (Wait-Js "!!document.querySelector('.world-switch')" 30)) { throw 'Vue did not mount.' }
	if (-not (Click-Text 'Тайна алхимической лаборатории')) { throw 'The alchemy book entry was not found.' }
	if (-not (Wait-Js "!!document.querySelector('.lesson-movie')" 10)) { throw 'The alchemy intro movie did not open.' }
	$movieInfo = Eval-Js "(()=>{const m=document.querySelector('.lesson-movie');return {text:m.innerText,play:[...m.querySelectorAll('button')].some(b=>b.textContent.includes('Смотреть'))}})()"
	if (-not $movieInfo.text.Contains('Тайна алхимической лаборатории') -or -not $movieInfo.text.Contains('1 / 6') -or -not $movieInfo.play) {
		throw "The alchemy movie is missing frames or controls: $($movieInfo.text)"
	}
	Save-Shot 'alchemy-movie.png'
	Eval-Js "(()=>{window.__alchemyAudio=[];const O=window.Audio;window.Audio=function(s){window.__alchemyAudio.push(String(s));return new O(s)};return true})()" | Out-Null
	if (-not (Click-TrustedText 'Смотреть')) { throw 'The movie play button was not found.' }
	Start-Sleep -Milliseconds 1200
	$audioStatus = Eval-Js "fetch('/audio/alchemy/1.wav',{method:'HEAD'}).then(r=>r.status)"
	if ($audioStatus -ne 200) { throw 'The Russian alchemy narration audio is missing.' }
	$audioSrcs = Eval-Js "window.__alchemyAudio||[]"
	if (-not ($audioSrcs -match '/audio/alchemy/1.wav')) {
		throw "The movie did not request the first Russian narration scene: $($audioSrcs -join ', ')"
	}
	if (-not (Click-Text 'Перейти к практике')) { throw 'The movie finish button was not found.' }
	if (-not (Wait-Js "!!document.querySelector('.alchemy .demo-card')" 10)) { throw 'The interactive object card did not appear.' }
	$demo = Eval-Js "(()=>{const d=document.querySelector('.demo-card');const name=d.querySelector('input[aria-label]');const range=d.querySelector('input[type=range]');const pre=d.querySelector('.live-object').innerText;return {name:name.value,range:range.value,pre}})()"
	if ($demo.name -ne 'Искра' -or $demo.range -ne '5' -or -not $demo.pre.Contains('"power": 5')) {
		throw "The live object demo is not editable/correct: $(ConvertTo-Json $demo -Compress)"
	}
	if (-not (Eval-Js "document.querySelector('#alchemy-code')?.value===''")) { throw 'The practice editor is not empty on open.' }
	Save-Shot 'alchemy-practice.png'

	# Progressive hints on the first task.
	Set-Code 'const potion = { name: "Луна", power: "3" }' | Out-Null
	Click-Text 'Проверить свойства' | Out-Null
	if (-not (Wait-Js "document.querySelector('.result')?.innerText.includes('фигурные скобки')" 8)) { throw 'The first alchemy hint was not shown.' }
	Click-Text 'Проверить свойства' | Out-Null
	if (-not (Wait-Js "document.querySelector('.result')?.innerText.includes('Двоеточие')" 8)) { throw 'The second alchemy hint was not shown.' }
	Click-Text 'Проверить свойства' | Out-Null
	if (-not (Wait-Js "document.querySelector('.result')?.innerText.includes('кавычки')" 8)) { throw 'The third alchemy hint was not shown.' }
	Eval-Js "(()=>{document.querySelector('.alchemy h3')?.scrollIntoView({block:'start'});return true})()" | Out-Null
	Start-Sleep -Milliseconds 300
	Save-Shot 'alchemy-tasks.png'

	Set-Code 'const potion = { name: "Луна", power: 3 };' | Out-Null
	Check-Task 20
	if (-not (Eval-Js "document.querySelector('.given-code')?.innerText.includes('const potion')")) { throw 'The second task does not show its starting data separately.' }
	if (-not (Eval-Js "document.querySelector('#alchemy-code')?.value===''")) { throw 'The editor was not cleared between tasks.' }
	Set-Code 'const strength = potion.power;' | Out-Null
	Check-Task 40
	Set-Code 'potion.power = potion.power + 2;' | Out-Null
	Check-Task 60
	Set-Code 'potion.ready = true;' | Out-Null
	Check-Task 80
	Set-Code 'const cauldron = { name: "Арка", power: 7, ready: true };' | Out-Null
	Check-Task 100
	if (-not (Wait-Js "document.querySelector('.alchemy')?.innerText.includes('Юный алхимик')" 8)) { throw 'The alchemy achievement screen did not appear.' }
	Eval-Js "(()=>{const h=[...document.querySelectorAll('.alchemy h3')].pop();h?.scrollIntoView({block:'center'});return true})()" | Out-Null
	Start-Sleep -Milliseconds 500
	Save-Shot 'alchemy-complete.png'
	$storage = Eval-Js "(()=>({done:JSON.parse(localStorage.getItem('code-mystery-progress-v1')||'[]'),alchemy:localStorage.getItem('code-mystery-alchemy-v1'),crystals:localStorage.getItem('code-mystery-crystals-v1')}))()"
	if (-not ($storage.done -contains 'alchemy') -or -not ($storage.done -contains 'portal') -or $storage.alchemy -ne '5' -or $storage.crystals -ne '3') {
		throw "Progress was not saved correctly: $(ConvertTo-Json $storage -Compress)"
	}
	Click-Text 'Вернуться в лабораторию' | Out-Null
	if (-not (Wait-Js "!document.querySelector('.overlay .modal')" 8)) { throw 'The lesson modal did not close.' }
	$xpText = Eval-Js "document.querySelector('.stats')?.innerText||''"
	if (-not $xpText.Contains('200 XP')) { throw "The XP total should be 200 after portal + alchemy, got: $xpText" }

	# Reload the temporary profile and confirm the saved lesson progress survives.
	if ($bootstrap.identifier) { $null = Invoke-Cdp 'Page.removeScriptToEvaluateOnNewDocument' @{ identifier = $bootstrap.identifier } }
	$null = Invoke-Cdp 'Page.reload'
	if (-not (Wait-Js "!!document.querySelector('.world-switch')" 30)) { throw 'Vue did not remount after reload.' }
	$saved = Eval-Js "(()=>({done:JSON.parse(localStorage.getItem('code-mystery-progress-v1')||'[]'),alchemy:localStorage.getItem('code-mystery-alchemy-v1'),crystals:localStorage.getItem('code-mystery-crystals-v1')}))()"
	if (-not ($saved.done -contains 'alchemy') -or $saved.alchemy -ne '5' -or $saved.crystals -ne '3') {
		throw "Saved progress was lost after reload: $(ConvertTo-Json $saved -Compress)"
	}
	$browserErrors = @($script:BrowserErrors | Where-Object { -not $_.Contains('/favicon.ico') })
	if ($browserErrors.Count -gt 0) { throw "Browser console errors: $($browserErrors -join ' | ')" }
	[pscustomobject]@{
		movie = '6 frames, 81.6 s narration, audio requested'
		interactiveDemo = 'name/strength/ready live object'
		tasks = 'five tasks passed with three progressive hints'
		reward = '150 XP once, achievement «Юный алхимик»'
		progress = ($saved.done -join ',')
		alchemyCount = $saved.alchemy
		crystalsPreserved = $saved.crystals
		screenshots = @('alchemy-movie.png', 'alchemy-practice.png', 'alchemy-complete.png')
	} | ConvertTo-Json -Depth 5 | Write-Output
} finally {
	if ($Socket) { $Socket.Dispose() }
	Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object {
		$_.CommandLine -and $_.CommandLine.Contains([IO.Path]::GetFileName($Profile))
	} | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
	if ($edgeProcess) { Stop-Process -Id $edgeProcess.Id -Force -ErrorAction SilentlyContinue }
	Start-Sleep -Milliseconds 500
	Remove-Item -LiteralPath $Profile -Recurse -Force -ErrorAction SilentlyContinue
}
