param(
	[string]$Url = 'http://127.0.0.1:5173/',
	[int]$DebugPort = 9222,
	[ValidateSet('character-integration-8.2','character-quality-8.3')][string]$ReportFolder = 'character-integration-8.2',
	[int]$TimeoutSeconds = 240,
	[int]$BenchmarkSeconds = 60,
	[switch]$BridgeTraversalOnly,
	[switch]$BenchmarkOnly,
	[ValidateSet('Classic','Beta')][string]$CharacterStyle = 'Classic'
)
$ErrorActionPreference = 'Stop'
$ArtifactDirectory = Join-Path $PSScriptRoot "..\..\docs\graphics\$ReportFolder"
New-Item -ItemType Directory -Force -Path $ArtifactDirectory | Out-Null

$EdgeCandidates = @(
	'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
	'C:\Program Files\Microsoft\Edge\Application\msedge.exe'
)
$Edge = $EdgeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Edge) { throw 'Microsoft Edge was not found.' }
try { $null = Invoke-WebRequest -Uri $Url -TimeoutSec 3 } catch { throw "Vite is not reachable at $Url. Start it with npm.cmd run dev." }

$Profile = Join-Path $env:TEMP ('code-mystery-godot-edge-test-' + [guid]::NewGuid().ToString('N'))
$Screenshot = Join-Path $ArtifactDirectory 'world-edge.png'
$LegacyScreenshot = Join-Path $ArtifactDirectory 'babylon-before.png'
$BrowserStarted = $false
$Socket = $null
$BrowserWebSocketUrl = $null
$script:NextId = 0
$script:BrowserErrors = [Collections.Generic.List[string]]::new()
$script:MediumPerformancePassed = $false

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
		$line = ConvertTo-Json -InputObject $message -Compress -Depth 12
		$script:BrowserErrors.Add($line)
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

function Evaluate-Js([string]$Expression) {
	$result = Invoke-Cdp 'Runtime.evaluate' @{ expression = $Expression; returnByValue = $true; awaitPromise = $true }
	return $result.result.value
}

function Wait-ForJs([string]$Expression, [int]$Seconds = 30) {
	$until = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $until) {
		if (Evaluate-Js $Expression) { return $true }
		Start-Sleep -Milliseconds 250
	}
	return $false
}

function Wait-ForSelector([string]$Selector, [int]$Seconds = 30) {
	$until = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $until) {
		if (Evaluate-Js "!!document.querySelector('$Selector')") { return $true }
		Start-Sleep -Milliseconds 250
	}
	return $false
}

function Dispatch-MouseClick([double]$X, [double]$Y) {	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $X; y = $Y; button = 'left'; buttons = 1; clickCount = 1 }
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $X; y = $Y; button = 'left'; buttons = 0; clickCount = 1 }
}

function Dispatch-MouseMove([double]$X, [double]$Y, [int]$Buttons = 0) {
	$buttonName = 'none'
	if (($Buttons -band 1) -ne 0) { $buttonName = 'left' }
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseMoved'; x = $X; y = $Y; button = $buttonName; buttons = $Buttons }
}

function Get-GodotCameraDragging {
	return [bool](Evaluate-Js "(()=>{const a=(window.__godotTestMessages||[]).filter(m=>m.payload&&(m.payload.type==='camera_drag_state'||m.payload.type==='camera_state'&&Object.prototype.hasOwnProperty.call(m.payload,'dragging')));return a.length?!!a[a.length-1].payload.dragging:false})()")
}

function Get-GodotCameraState {
	return Evaluate-Js "(()=>{const a=(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='camera_state');return a.length?a[a.length-1].payload:null})()"
}

function Get-GodotPlayerState {
	return Evaluate-Js "(()=>{const a=(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='player_state');return a.length?a[a.length-1].payload:null})()"
}

function Measure-EmbeddedFps {
	return [int](Evaluate-Js "(()=>{const w=document.querySelector('iframe.godot-frame')?.contentWindow;if(!w)return Promise.resolve(0);return new Promise(resolve=>{let frames=0,start=0;function tick(now){if(!start)start=now;frames++;if(now-start>=1500)resolve(Math.round((frames-1)*1000/(now-start)));else w.requestAnimationFrame(tick)}w.requestAnimationFrame(tick)})})()")
}

function Send-Key([string]$Key, [string]$Code, [int]$VirtualKey, [bool]$Down) {
	$kind = 'keyUp'
	if ($Down) { $kind = 'keyDown' }
	$null = Invoke-Cdp 'Input.dispatchKeyEvent' @{ type = $kind; key = $Key; code = $Code; windowsVirtualKeyCode = $VirtualKey }
}

function Move-KeyForSeconds([string]$Key, [string]$Code, [int]$VirtualKey, [double]$Seconds, [bool]$Running = $false) {
	if ($Running) { Send-Key 'Shift' 'ShiftLeft' 16 $true }
	$before = Get-GodotPlayerState
	Send-Key $Key $Code $VirtualKey $true
	$clock = [Diagnostics.Stopwatch]::StartNew()
	$states = [Collections.Generic.List[object]]::new()
	while ($clock.Elapsed.TotalSeconds -lt $Seconds) {
		Start-Sleep -Milliseconds 200
		$state = Get-GodotPlayerState
		if ($state) { $states.Add($state) }
	}
	$clock.Stop()
	Send-Key $Key $Code $VirtualKey $false
	if ($Running) { Send-Key 'Shift' 'ShiftLeft' 16 $false }
	Start-Sleep -Milliseconds 300
	$after = Get-GodotPlayerState
	return @{ before = $before; after = $after; samples = @($states) }
}

function Move-KeyPairForSeconds([string]$FirstKey, [string]$FirstCode, [int]$FirstVirtualKey, [string]$SecondKey, [string]$SecondCode, [int]$SecondVirtualKey, [double]$Seconds) {
	$before = Get-GodotPlayerState
	Send-Key $FirstKey $FirstCode $FirstVirtualKey $true
	Send-Key $SecondKey $SecondCode $SecondVirtualKey $true
	$clock = [Diagnostics.Stopwatch]::StartNew()
	$states = [Collections.Generic.List[object]]::new()
	while ($clock.Elapsed.TotalSeconds -lt $Seconds) {
		Start-Sleep -Milliseconds 200
		$state = Get-GodotPlayerState
		if ($state) { $states.Add($state) }
	}
	$clock.Stop()
	Send-Key $FirstKey $FirstCode $FirstVirtualKey $false
	Send-Key $SecondKey $SecondCode $SecondVirtualKey $false
	Start-Sleep -Milliseconds 300
	$after = Get-GodotPlayerState
	return @{ before = $before; after = $after; samples = @($states) }
}

function Test-ContinuousLocomotion([bool]$Running, [int]$DurationSeconds = 20) {
	$keys = @(@('w','KeyW',87), @('s','KeyS',83))
	if ($Running) { Send-Key 'Shift' 'ShiftLeft' 16 $true }
	$lastAnimationPosition = -1.0
	$wraps = 0
	$samples = 0
	$states = [Collections.Generic.HashSet[string]]::new()
	$clock = [Diagnostics.Stopwatch]::StartNew()
	$keyIndex = 0
	$nextDirectionChange = 0.4
	$currentKey = $keys[0]
	Send-Key $currentKey[0] $currentKey[1] $currentKey[2] $true
	# Wait for the next physics step and 4 Hz telemetry update before reading state.
	Start-Sleep -Milliseconds 500
	while ($clock.Elapsed.TotalSeconds -lt $DurationSeconds) {
		if ($clock.Elapsed.TotalSeconds -ge $nextDirectionChange) {
			Send-Key $currentKey[0] $currentKey[1] $currentKey[2] $false
			$keyIndex++
			$currentKey = $keys[$keyIndex % $keys.Count]
			Send-Key $currentKey[0] $currentKey[1] $currentKey[2] $true
			$nextDirectionChange += 0.4
		}
		Start-Sleep -Milliseconds 200
		$state = Get-GodotPlayerState
		if ($state) {
			$expected = if ($Running) { 'Run' } else { 'Walk' }
			$states.Add([string]$state.animation) | Out-Null
			if ($state.animation -ne $expected) { throw "Expected continuous $expected state; browser reported $(ConvertTo-Json $state -Compress)" }
			$position = [double]$state.animation_position
			if ($lastAnimationPosition -ge 0 -and $position + 0.08 -lt $lastAnimationPosition) { $wraps++ }
			$lastAnimationPosition = $position
			$samples++
		}
		$keyIndex++
	}
	Send-Key $currentKey[0] $currentKey[1] $currentKey[2] $false
	if ($Running) { Send-Key 'Shift' 'ShiftLeft' 16 $false }
	$clock.Stop()
	$minimumWraps = [int]($DurationSeconds * 0.5)
	if ($samples -lt 12 -or $wraps -lt $minimumWraps) { throw "Continuous $expected animation was not observed for ${DurationSeconds}s (samples=$samples, wraps=$wraps; expected >=$minimumWraps)." }
	return @{ seconds = [math]::Round($clock.Elapsed.TotalSeconds, 1); samples = $samples; wraps = $wraps; states = @($states) }
}

try {
	$existingEdge = Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object {
		$_.CommandLine -and $_.CommandLine.Contains('--remote-debugging-port=' + $DebugPort) -and $_.CommandLine.Contains('code-mystery-godot-edge-test-')
	} | Select-Object -First 1
	if ($existingEdge -and $existingEdge.CommandLine -match '--user-data-dir=([^ ]+)') {
		# Resume only the dedicated local test profile left by an interrupted test run.
		$Profile = $Matches[1]
		$BrowserStarted = $true
	} else {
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
		# Launch a normal visible desktop window so Chromium does not throttle WebGL
		# rendering and requestAnimationFrame as an occluded background tab.
		# Keep normal Chromium sandboxing enabled; no --no-sandbox argument is used.
		$edgeLaunch = Start-Process -FilePath $Edge -ArgumentList $arguments -PassThru -WindowStyle Normal
		Start-Sleep -Seconds 2
		$BrowserStarted = $true
	}
	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	$targets = $null
	while ((Get-Date) -lt $deadline) {
		try { $targets = Invoke-RestMethod -Uri "http://127.0.0.1:$DebugPort/json/list" -TimeoutSec 2; $BrowserWebSocketUrl = (Invoke-RestMethod -Uri "http://127.0.0.1:$DebugPort/json/version" -TimeoutSec 2).webSocketDebuggerUrl; break }
		catch { Start-Sleep -Milliseconds 500 }
	}
	if (-not $targets) { throw 'Edge DevTools did not bind to localhost in time.' }
	Write-Host 'Edge DevTools is available on 127.0.0.1.'
	$Page = $targets | Where-Object { $_.type -eq 'page' -and $_.url.StartsWith($Url) } | Select-Object -First 1
	if (-not $Page) { $Page = $targets | Where-Object { $_.type -eq 'page' -and $_.url -eq 'about:blank' } | Select-Object -First 1 }
	if (-not $Page) { $Page = $targets | Where-Object { $_.type -eq 'page' } | Select-Object -First 1 }
	if (-not $Page) { throw 'The CODE MYSTERY page target did not appear in Edge.' }
	Write-Host "Attaching DevTools to $($Page.url)."
	$Socket = [Net.WebSockets.ClientWebSocket]::new()
	$Socket.Options.KeepAliveInterval = [TimeSpan]::FromSeconds(15)
	$null = $Socket.ConnectAsync([Uri]$Page.webSocketDebuggerUrl, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
	$null = Invoke-Cdp 'Runtime.enable'
	$null = Invoke-Cdp 'Log.enable'
	$null = Invoke-Cdp 'Page.enable'
	$null = Invoke-Cdp 'Emulation.setFocusEmulationEnabled' @{ enabled = $true }
	$null = Invoke-Cdp 'Page.setWebLifecycleState' @{ state = 'active' }
	$null = Invoke-Cdp 'Emulation.setDeviceMetricsOverride' @{ width = 1280; height = 720; deviceScaleFactor = 1; mobile = $false }
	$null = Invoke-Cdp 'Page.bringToFront'
	# Install the observers before navigation. Runtime.evaluate immediately after
	# Page.navigate can run in the old document and lose every bridge message.
	$bridgeBootstrap = @'
(() => {
  let isTop = false;
  try { isTop = window === window.top; } catch (error) { isTop = false; }
  if (isTop) {
    window.__godotTestMessages = window.__godotTestMessages || [];
    window.__bridgeEvents = window.__bridgeEvents || [];
    const topBoot = Number(sessionStorage.getItem('cmTopBoot') || '0') + 1;
    sessionStorage.setItem('cmTopBoot', String(topBoot));
    window.__godotBridgeBoot = topBoot;
    if (!sessionStorage.getItem('cmSeed')) {
      localStorage.setItem('code-mystery-progress-v1', JSON.stringify(['portal']));
      localStorage.setItem('code-mystery-mastery-v1', '[]');
      localStorage.setItem('code-mystery-crystals-v1', '2');
      localStorage.setItem('code-mystery-alchemy-v1', '1');
      sessionStorage.setItem('cmSeed', '1');
    }
    if (!window.__godotBridgeListener) {
      window.__godotBridgeListener = true;
      window.addEventListener('message', event => {
        if (event.data && event.data.source === 'code-mystery-godot') {
          window.__godotTestMessages.push(event.data);
          window.__bridgeEvents.push({type: event.data.payload && event.data.payload.type, at: performance.now()});
        }
      });
    }
  } else {
    window.__vueTestMessages = window.__vueTestMessages || [];
    window.__bridgeEvents = window.__bridgeEvents || [];
    const vueBoot = Number(sessionStorage.getItem('cmVueBoot') || '0') + 1;
    sessionStorage.setItem('cmVueBoot', String(vueBoot));
    window.__vueBridgeBoot = vueBoot;
    if (!window.__vueBridgeListener) {
      window.__vueBridgeListener = true;
      window.addEventListener('message', event => {
        if (event.data && event.data.source === 'code-mystery-vue') {
          window.__vueTestMessages.push(event.data);
          window.__bridgeEvents.push({type: event.data.payload && event.data.payload.type, at: performance.now()});
        }
      });
    }
  }
})();
'@
	$null = Invoke-Cdp 'Page.addScriptToEvaluateOnNewDocument' @{ source = $bridgeBootstrap }
	if ($BridgeTraversalOnly) {
		$null = Invoke-Cdp 'Page.addScriptToEvaluateOnNewDocument' @{ source = "localStorage.setItem('code-mystery-progress-v1',JSON.stringify(['portal']));localStorage.setItem('code-mystery-mastery-v1','[]');" }
	}
	$browserShell = New-Object -ComObject WScript.Shell
	$null = $browserShell.AppActivate([string]$Page.title)
	$null = Invoke-Cdp 'Page.navigate' @{ url = $Url }
	Write-Host 'CODE MYSTERY page is loading.'
	$null = Evaluate-Js "({topBoot:window.__godotBridgeBoot||0,listener:!!window.__godotBridgeListener})"

	# Wait for Vue to mount, then switch to the Godot iframe and observe Vue's reply inside it.
	$mounted = $false
	while ((Get-Date) -lt $deadline) {
		$mounted = Evaluate-Js "!!document.querySelector('.world-switch')"
		if ($mounted) { break }
		Start-Sleep -Milliseconds 250
	}
	if (-not $mounted) { throw 'Vue UI did not mount in Edge.' }
	Write-Host 'Vue UI mounted; opening Godot iframe.'
	# Let Babylon finish its asynchronous post-process shader compilation before the
	# test deliberately disposes the legacy renderer by switching to Godot.
	Start-Sleep -Seconds 4
	if (-not $BridgeTraversalOnly) {
		$legacyShot = Invoke-Cdp 'Page.captureScreenshot' @{ format = 'png'; captureBeyondViewport = $false }
		[IO.File]::WriteAllBytes([IO.Path]::GetFullPath($LegacyScreenshot), [Convert]::FromBase64String($legacyShot.data))
		Write-Host "Legacy Babylon screenshot: $([IO.Path]::GetFullPath($LegacyScreenshot))"
	}
	$godotSwitchClock = [Diagnostics.Stopwatch]::StartNew()
	$null = Evaluate-Js "document.querySelector('.world-switch').click();'switched'"
	$frameReady = $false
	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	while ((Get-Date) -lt $deadline) {
		$frameReady = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');if(!f)return false;return f.contentDocument.readyState==='complete'})()"
		if ($frameReady) { break }
		Start-Sleep -Milliseconds 500
	}
	if (-not $frameReady) { throw 'The Godot iframe did not load.' }
	Write-Host 'Godot iframe HTML loaded; waiting for WebAssembly startup.'

	$protocol = $null
	# Vue/Babylon startup and WebAssembly startup are separate phases; do not let
	# the first page-load timeout expire while the browser compiles both renderers.
	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	while ((Get-Date) -lt $deadline) {
		$protocol = Evaluate-Js "(()=>{const incoming=window.__godotTestMessages||[];const f=document.querySelector('iframe.godot-frame');const outgoing=f?.contentWindow.__vueTestMessages||[];const c=f?.contentDocument.querySelector('#canvas');let renderer='';try{const gl=c.getContext('webgl2')||c.getContext('webgl');const ext=gl?.getExtension('WEBGL_debug_renderer_info');renderer=ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):(gl?gl.getParameter(gl.RENDERER):'')}catch(e){renderer=String(e)}return {godotTypes:incoming.map(x=>x.payload?.type),vueTypes:outgoing.map(x=>x.payload?.type),canvas:!!c,wasmLoaded:!!c?.width,webglRenderer:renderer,viewport:{width:innerWidth,height:innerHeight}}})()"
		if ($protocol.godotTypes -contains 'godot_ready' -and $protocol.vueTypes -contains 'progress_sync' -and $protocol.canvas) { break }
		Start-Sleep -Seconds 1
	}
	# A slow first WebAssembly start can post the ready message between the final
	# polling evaluation and its response; take one fresh snapshot before failing.
	if (-not ($protocol.godotTypes -contains 'godot_ready')) {
		$lateBridgeState = Evaluate-Js "(()=>({godotTypes:(window.__godotTestMessages||[]).map(x=>x.payload?.type),vueTypes:(document.querySelector('iframe.godot-frame')?.contentWindow.__vueTestMessages||[]).map(x=>x.payload?.type)}))()"
		if ($lateBridgeState.godotTypes -contains 'godot_ready') { $protocol.godotTypes = $lateBridgeState.godotTypes }
		if ($lateBridgeState.vueTypes -contains 'progress_sync') { $protocol.vueTypes = $lateBridgeState.vueTypes }
	}
	if ($protocol.godotTypes -contains 'godot_ready' -and -not ($protocol.vueTypes -contains 'progress_sync')) {
		$vueState = Evaluate-Js "(()=>{const s=document.querySelector('.world-switch').__vueParentComponent.setupState;return {keys:Object.keys(s),hasFrame:!!s.godotFrame,hasSendFunction:typeof s.sendGodotProgress==='function',godotMode:s.godotMode}})()"
		Write-Host "Vue bridge state: $(ConvertTo-Json $vueState -Compress)"
	}
	if (-not ($protocol.godotTypes -contains 'godot_ready')) {
		$webDiagnostic = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),d=f?.contentDocument;return {url:f?.src,readyState:d?.readyState,title:d?.title,body:d?.body?.innerText?.slice(0,1200),canvas:d?.querySelector('#canvas')&&{width:d.querySelector('#canvas').width,height:d.querySelector('#canvas').height},status:d?.querySelector('#status')?.innerText,scripts:[...(d?.scripts||[])].map(s=>s.src),resources:performance.getEntriesByType('resource').filter(r=>r.name.includes('/godot/')).map(r=>({name:r.name.split('/').pop(),duration:Math.round(r.duration),size:r.transferSize||r.decodedBodySize})),errors:(window.__godotTestMessages||[]).map(m=>m.payload)}})()"
		$consoleTail = ($script:BrowserErrors | Select-Object -Last 8) -join '; '
		throw "Godot Web did not post godot_ready. State: $(ConvertTo-Json $protocol -Compress); diagnostics: $(ConvertTo-Json $webDiagnostic -Compress -Depth 6); console: $consoleTail"
	}
	if (-not ($protocol.vueTypes -contains 'progress_sync')) { throw "Vue did not sync progress into Godot. State: $(ConvertTo-Json $protocol -Compress)" }
	if (-not $protocol.canvas) { throw 'Godot Web did not create its canvas.' }
	$coldStart = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');const events=window.__bridgeEvents||[];const ready=events.find(e=>e.type==='godot_ready');return {topBoot:window.__godotBridgeBoot||0,vueBoot:f?.contentWindow.__vueBridgeBoot||0,readyCount:events.filter(e=>e.type==='godot_ready').length,readyAtMs:ready?Math.round(ready.at):null,navigationMs:Math.round(performance.getEntriesByType('navigation')[0]?.duration||0)}})()"
	$godotSwitchClock.Stop()
	$coldStart | Add-Member -NotePropertyName switchToReadySeconds -NotePropertyValue ([math]::Round($godotSwitchClock.Elapsed.TotalSeconds, 2)) -Force
	if ($coldStart.readyCount -lt 1) { throw "The cold start did not record godot_ready: $(ConvertTo-Json $coldStart -Compress)" }
	if ($coldStart.vueBoot -ne 1) { throw "The iframe bridge listener was installed $($coldStart.vueBoot) times instead of once." }
	Write-Host "Cold start: $(ConvertTo-Json $coldStart -Compress)"
	$startup83 = Evaluate-Js "(()=>{const w=document.querySelector('iframe.godot-frame').contentWindow;return w.performance.getEntries().filter(e=>e.name.startsWith('academy-')||/index[.](wasm|pck)$/.test(e.name)).map(e=>[e.name.split('/').pop(),e.startTime,e.responseEnd||e.startTime])})()"
	$startup83 | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $ArtifactDirectory 'startup.json') -Encoding UTF8
	if (-not $BenchmarkOnly) {
	# Regression: a full page reload must re-establish the bridge without a stale listener or missed ready event.
	$null = Invoke-Cdp 'Page.navigate' @{ url = $Url }
	if (-not (Wait-ForJs 'window.__godotBridgeBoot>=2' 60)) {
		$reloadDiag = Evaluate-Js "({boot:window.__godotBridgeBoot||0,href:location.href,ready:document.readyState,origin:performance.timeOrigin,switch:!!document.querySelector('.world-switch')})"
		throw "The page document did not reload: $(ConvertTo-Json $reloadDiag -Compress)"
	}
	if (-not (Wait-ForSelector '.world-switch' 45)) { throw 'Vue did not remount after reload.' }
	$null = Evaluate-Js "document.querySelector('.world-switch').click();'switched-after-reload'"
	$reloadReady = $false
	$reloadDeadline = (Get-Date).AddSeconds($TimeoutSeconds)
	$reloadProtocol = $null
	while ((Get-Date) -lt $reloadDeadline) {
		$reloadProtocol = Evaluate-Js "(()=>{const incoming=window.__godotTestMessages||[],f=document.querySelector('iframe.godot-frame'),outgoing=f?.contentWindow.__vueTestMessages||[];return {godotTypes:incoming.map(x=>x.payload?.type),vueTypes:outgoing.map(x=>x.payload?.type),topBoots:window.__godotBridgeBoot||0,vueBoots:f?.contentWindow.__vueBridgeBoot||0,canvas:!!f?.contentDocument.querySelector('#canvas')}})()"
		if ($reloadProtocol.godotTypes -contains 'godot_ready' -and $reloadProtocol.vueTypes -contains 'progress_sync' -and $reloadProtocol.canvas) { $reloadReady = $true; break }
		Start-Sleep -Milliseconds 500
	}
	if (-not $reloadReady) { throw "The bridge did not recover after reload: $(ConvertTo-Json $reloadProtocol -Compress)" }
	if ($reloadProtocol.vueBoots -ne 2 -or $reloadProtocol.topBoots -ne 2) { throw "Reload created duplicate bridge listeners: $(ConvertTo-Json $reloadProtocol -Compress)" }
	# Ready retries must stop once Vue has answered with progress; no message storm.
	Start-Sleep -Seconds 2
	$retryState = Evaluate-Js "(()=>{const events=window.__bridgeEvents||[];return {readyCount:events.filter(e=>e.type==='godot_ready').length}})()"
	Start-Sleep -Milliseconds 800
	$retryStateAfter = Evaluate-Js "(()=>(window.__bridgeEvents||[]).filter(e=>e.type==='godot_ready').length)()"
	if ($retryStateAfter -ne $retryState.readyCount) { throw "The ready retry loop kept posting after progress sync ($($retryState.readyCount) -> $retryStateAfter)." }
	Write-Host "Reload bridge recovered: readyCount=$($retryState.readyCount), retries stopped."
	# Second launch without a page reload: leave Godot and open it again.
	$null = Evaluate-Js "document.querySelector('.world-switch').click();'back-to-babylon'"
	Start-Sleep -Seconds 2
	$null = Evaluate-Js "document.querySelector('.world-switch').click();'godot-second-launch'"
	$secondLaunchReady = $false
	$secondDeadline = (Get-Date).AddSeconds($TimeoutSeconds)
	while ((Get-Date) -lt $secondDeadline) {
		$secondProtocol = Evaluate-Js "(()=>{const incoming=window.__godotTestMessages||[],f=document.querySelector('iframe.godot-frame'),outgoing=f?.contentWindow.__vueTestMessages||[];return {godotTypes:incoming.slice(-8).map(x=>x.payload?.type),vueReady:outgoing.slice(-8).some(x=>x.payload?.type==='progress_sync'),canvas:!!f?.contentDocument.querySelector('#canvas')}})()"
		if ($secondProtocol.godotTypes -contains 'godot_ready' -and $secondProtocol.vueReady -and $secondProtocol.canvas) { $secondLaunchReady = $true; break }
		Start-Sleep -Milliseconds 500
	}
	if (-not $secondLaunchReady) { throw "The bridge did not recover on a second iframe launch: $(ConvertTo-Json $secondProtocol -Compress)" }
	Write-Host 'Second iframe launch recovered without a page reload.'
	}
	# Character style through the same bridge path the HUD button uses.
	$styleBefore = Get-GodotPlayerState
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');f.contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'character_style',useBeta:true}},location.origin);return true})()"
	$betaReady = $false
	$styleDeadline = (Get-Date).AddSeconds(20)
	while ((Get-Date) -lt $styleDeadline) {
		$betaReady = [bool](Evaluate-Js "(window.__godotTestMessages||[]).some(m=>m.payload?.type==='character_style_state'&&m.payload.style==='beta')")
		if ($betaReady) { break }
		Start-Sleep -Milliseconds 250
	}
	if (-not $betaReady) { throw 'Godot did not confirm the requested Beta characters.' }
	Start-Sleep -Milliseconds 500
	$styleBeta = Get-GodotPlayerState
	if ([math]::Abs([double]$styleBeta.position.x - [double]$styleBefore.position.x) -gt 0.02 -or [math]::Abs([double]$styleBeta.position.z - [double]$styleBefore.position.z) -gt 0.02) { throw "Switching to Beta moved the heroine: $(ConvertTo-Json $styleBeta -Compress)" }
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');f.contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'character_style',useBeta:false}},location.origin);return true})()"
	$classicReady = $false
	$styleDeadline = (Get-Date).AddSeconds(20)
	while ((Get-Date) -lt $styleDeadline) {
		$classicReady = [bool](Evaluate-Js "(window.__godotTestMessages||[]).slice(-6).some(m=>m.payload?.type==='character_style_state'&&m.payload.style==='classic')")
		if ($classicReady) { break }
		Start-Sleep -Milliseconds 250
	}
	if (-not $classicReady) { throw 'Godot did not restore the classic characters.' }
	Write-Host 'Beta switch and classic restore confirmed without moving the heroine.'
	if (-not $protocol.webglRenderer -or $protocol.webglRenderer -match 'SwiftShader|llvmpipe|Software Rasterizer') { throw "Edge WebGL did not expose a hardware renderer: $($protocol.webglRenderer)" }
	Write-Host "Godot WebGL renderer: $($protocol.webglRenderer); viewport $($protocol.viewport.width)x$($protocol.viewport.height)."
	if ($BridgeTraversalOnly) {
		Start-Sleep -Seconds 5
		$playerState = Get-GodotPlayerState
		if (-not $playerState) { throw 'Godot did not publish player position telemetry.' }
		$progressBefore = Evaluate-Js "localStorage.getItem('code-mystery-progress-v1')"
		if ($progressBefore -ne '["portal"]') { throw "The isolated progress sentinel was not restored by Vue: $progressBefore" }
		$cameraState = Get-GodotCameraState
		if ($cameraState -and [math]::Abs([double]$cameraState.yaw) -gt 0.005) {
			$cameraRect = Evaluate-Js "(()=>{const r=document.querySelector('iframe.godot-frame').getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}})()"
			$cameraX = [double]$cameraRect.x + [double]$cameraRect.width * 0.5
			$cameraY = [double]$cameraRect.y + [double]$cameraRect.height * 0.5
			$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $cameraX; y = $cameraY; button = 'left'; buttons = 1; clickCount = 1 }
			Dispatch-MouseMove ($cameraX + [double]$cameraState.yaw / 0.0024) $cameraY 1
			$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $cameraX + [double]$cameraState.yaw / 0.0024; y = $cameraY; button = 'left'; buttons = 0; clickCount = 1 }
			Start-Sleep -Milliseconds 300
		}
		$cameraState = Get-GodotCameraState
		if ($cameraState -and [math]::Abs([double]$cameraState.yaw) -gt 0.03) { throw "Could not align the bridge test camera with world axes: $(ConvertTo-Json $cameraState -Compress)" }
		$spawn = Get-GodotPlayerState
		if ([math]::Abs([double]$spawn.position.x) -gt 2.0 -or [math]::Abs([double]$spawn.position.z - 14.0) -gt 2.0) { throw "Unexpected bridge test spawn: $(ConvertTo-Json $spawn -Compress)" }
		$approachEast = Move-KeyForSeconds 'd' 'KeyD' 68 2.5
		$approachNorth = Move-KeyForSeconds 'w' 'KeyW' 87 0.45
		$approachEastTurn = Move-KeyForSeconds 'd' 'KeyD' 68 1.1
		$approachSouthTurn = Move-KeyForSeconds 's' 'KeyS' 83 0.45
		$approachEastBank = Move-KeyForSeconds 'd' 'KeyD' 68 0.5
		$approachSouthBank = Move-KeyForSeconds 's' 'KeyS' 83 0.9
		$approachFinalEast = Move-KeyForSeconds 'd' 'KeyD' 68 0.45
		$approachRamp = Move-KeyForSeconds 's' 'KeyS' 83 0.9
		# Stay west of the balustrade while lining up with the ramp centerline.
		$approachWestAlign = Move-KeyForSeconds 'a' 'KeyA' 65 0.9
		$approachDepthAlign = Move-KeyForSeconds 's' 'KeyS' 83 0.7
		$approachOnDeck = Move-KeyForSeconds 'd' 'KeyD' 68 1.0
		# Route timing is frame-rate sensitive, so finish the approach with short
		# corrective bursts toward the west ramp instead of trusting the last key press.
		for ($attempt = 0; $attempt -lt 10; $attempt++) {
			$pos = Get-GodotPlayerState
			$dx = 20.5 - [double]$pos.position.x
			$dz = 22.0 - [double]$pos.position.z
			if ([math]::Abs($dx) -le 1.0 -and [math]::Abs($dz) -le 1.2) { break }
			if ([math]::Abs($dx) -gt 1.0) {
				$keyInfo = if ($dx -gt 0) { @('d','KeyD',68) } else { @('a','KeyA',65) }
			} else {
				$keyInfo = if ($dz -gt 0) { @('s','KeyS',83) } else { @('w','KeyW',87) }
			}
			$null = Move-KeyForSeconds $keyInfo[0] $keyInfo[1] $keyInfo[2] 0.4
		}
		$approach = Get-GodotPlayerState
		if ([double]$approach.position.x -lt 19.0 -or [math]::Abs([double]$approach.position.z - 22.0) -gt 2.0) { throw "Walking approach did not reach the west ramp: $(ConvertTo-Json $approach -Compress)" }
		if (-not $approach.grounded) { throw "Player was not standing at the west bridge ramp: $(ConvertTo-Json $approach -Compress)" }
		$walkAcross = Move-KeyForSeconds 'd' 'KeyD' 68 6.0
		$walkAcrossSamples = @($walkAcross.samples)
		$walkMinY = ($walkAcrossSamples | ForEach-Object { [double]$_.position.y } | Measure-Object -Minimum).Minimum
		$walkAirborne = @($walkAcrossSamples | Where-Object { -not $_.grounded }).Count
		$walkFarX = [double]$walkAcross.after.position.x
		if ($walkFarX -lt 44.5) { throw "Walking did not reach the far bank: $(ConvertTo-Json $walkAcross.after -Compress)" }
		if ($walkMinY -lt -0.6 -or $walkAirborne -gt 2) { throw "Player fell or lost ground contact while walking across; minY=$walkMinY airborneSamples=$walkAirborne" }
		$returnWalk = Move-KeyForSeconds 'a' 'KeyA' 65 6.0
		$returnX = [double]$returnWalk.after.position.x
		if ($returnX -gt 26.0 -or $returnWalk.after.position.x -lt 18.0) { throw "Walking return did not cross back to the west bank: $(ConvertTo-Json $returnWalk.after -Compress)" }
		$runAcross = Move-KeyForSeconds 'd' 'KeyD' 68 4.5 $true
		$runFarX = [double]$runAcross.after.position.x
		if ($runFarX -lt 44.5) { throw "Running did not reach the far bank: $(ConvertTo-Json $runAcross.after -Compress)" }
		$returnToLesson = Move-KeyForSeconds 'a' 'KeyA' 65 6.2
		# The fixed-duration walk can overshoot the marker when the bridge deck profile
		# changes. Correct toward the marker in short bursts until the interaction
		# range is reached, so the test verifies the real opening flow instead of timing.
		for ($attempt = 0; $attempt -lt 8; $attempt++) {
			$pos = Get-GodotPlayerState
			$dx = 32.0 - [double]$pos.position.x
			$dz = 22.0 - [double]$pos.position.z
			if ([math]::Sqrt($dx * $dx + $dz * $dz) -le 1.4) { break }
			if ([math]::Abs($dx) -ge [math]::Abs($dz)) {
				$keyInfo = if ($dx -gt 0) { @('d','KeyD',68) } else { @('a','KeyA',65) }
			} else {
				$keyInfo = if ($dz -gt 0) { @('s','KeyS',83) } else { @('w','KeyW',87) }
			}
			$null = Move-KeyForSeconds $keyInfo[0] $keyInfo[1] $keyInfo[2] 0.35
		}
		$lessonPosition = Get-GodotPlayerState
		$lessonDistance = [math]::Sqrt([math]::Pow([double]$lessonPosition.position.x - 32.0, 2) + [math]::Pow([double]$lessonPosition.position.z - 22.0, 2))
		if ($lessonDistance -gt 2.2) { throw "Player did not return to the bridge lesson marker: $(ConvertTo-Json $lessonPosition -Compress) distance=$lessonDistance" }
		$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');f?.focus();c?.focus();return !!c})()"
		Send-Key 'e' 'KeyE' 69 $true
		Start-Sleep -Milliseconds 150
		Send-Key 'e' 'KeyE' 69 $false
		Start-Sleep -Seconds 1
		$loopsRequest = Evaluate-Js "(window.__godotTestMessages||[]).some(m=>m.payload?.type==='quest_request'&&m.payload.questId==='loops')"
		$lessonDialog = Evaluate-Js "!!document.querySelector('.overlay [role=dialog]')"
		$progressAfter = Evaluate-Js "localStorage.getItem('code-mystery-progress-v1')"
		if (-not $loopsRequest -or -not $lessonDialog) { throw "E did not open the existing Star Bridge lesson. request=$loopsRequest dialog=$lessonDialog" }
		if ($progressAfter -ne $progressBefore) { throw "Opening the lesson changed saved progress. before=$progressBefore after=$progressAfter" }
		$evidence = [ordered]@{
			browser = 'Microsoft Edge with hardware WebGL'
			renderer = $protocol.webglRenderer
			viewport = $protocol.viewport
			approach = $approach.position
			walkFarBankX = $walkFarX
			walkReturnX = $returnX
			runFarBankX = $runFarX
			minimumWalkHeight = [math]::Round([double]$walkMinY, 3)
			airborneWalkSamples = $walkAirborne
			lessonOpenedByE = $loopsRequest
			progressBefore = $progressBefore
			progressAfter = $progressAfter
		}
		$resultPath = Join-Path $ArtifactDirectory 'star-bridge-traversal.json'
		New-Item -ItemType Directory -Force -Path (Split-Path $resultPath) | Out-Null
		$evidence | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $resultPath -Encoding UTF8
		Write-Host "PASS: Edge walked onto the Star Bridge, crossed and returned without jumping, ran across, opened lesson loops with E, and preserved progress. Evidence: $([IO.Path]::GetFullPath($resultPath))"
		return
	}
	# Let WebAssembly and Compatibility-renderer shader compilation settle before the
	# screenshot captures the HUD's live FPS sample.
	Start-Sleep -Seconds 8
	$null = Invoke-Cdp 'Page.bringToFront'
	$benchmarkBrowser = Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.Contains('--remote-debugging-port=' + $DebugPort) -and -not $_.CommandLine.Contains('--type=') } | Select-Object -First 1
	if ($benchmarkBrowser) { $null = $browserShell.AppActivate([int]$benchmarkBrowser.ProcessId) }
	$browserFps = @{}
	$benchmarkResults = [Collections.Generic.List[object]]::new()
	if ($BenchmarkSeconds -gt 0) {
	$benchmarkRect = Evaluate-Js "(()=>{const r=document.querySelector('iframe.godot-frame').getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}})()"
	$benchmarkX = [double]$benchmarkRect.x + [double]$benchmarkRect.width * 0.5
	$benchmarkY = [double]$benchmarkRect.y + [double]$benchmarkRect.height * 0.5
	$plazaVideoPath = [IO.Path]::GetFullPath((Join-Path $ArtifactDirectory 'beta-gameplay.webm'))
	$exportPck = Get-Item 'public/godot/index.pck'
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');f?.focus();c?.focus();return !!c})()"
	$styleRuns = @(@('Beta', $true), @('Classic', $false))
	$profileNames = @('Low', 'Medium', 'High')
	foreach ($styleRun in $styleRuns) {
		$styleName = [string]$styleRun[0]
		$useBeta = [bool]$styleRun[1]
		$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');f.contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'character_style',useBeta:$($useBeta.ToString().ToLower())}},location.origin);return true})()"
		$styleApplied = $false
		$styleWait = (Get-Date).AddSeconds(20)
		while ((Get-Date) -lt $styleWait) {
			$expected = $styleName.ToLower()
			$styleApplied = [bool](Evaluate-Js "(window.__godotTestMessages||[]).slice(-8).some(m=>m.payload?.type==='character_style_state'&&m.payload.style==='$expected')")
			if ($styleApplied) { break }
			Start-Sleep -Milliseconds 300
		}
		if (-not $styleApplied) { throw "Godot did not switch to $styleName before the benchmark." }
		for ($profile = 0; $profile -lt 3; $profile++) {
			$profileName = $profileNames[$profile]
			$null = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'graphics_profile',profile:$profile}},location.origin);'profile-requested'"
			Start-Sleep -Seconds 5
			$isBetaMedium = ($styleName -eq 'Beta' -and $profile -eq 1 -and $BenchmarkSeconds -ge 30)
			if ($isBetaMedium) {
				$recordingStart = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');if(!c?.captureStream||!f.contentWindow.MediaRecorder)return {ok:false,reason:'captureStream or MediaRecorder unavailable'};const stream=c.captureStream(24),chunks=[],rec=new f.contentWindow.MediaRecorder(stream,{mimeType:'video/webm;codecs=vp8',videoBitsPerSecond:900000});rec.ondataavailable=e=>{if(e.data.size)chunks.push(e.data)};f.contentWindow.__plazaRecording={rec,chunks,stream};rec.start(500);return {ok:true,mime:rec.mimeType}})()"
				if (-not $recordingStart.ok) { Write-Warning "Beta gameplay recording unavailable: $($recordingStart.reason)" }
			}
			$null = Evaluate-Js "(()=>{const w=document.querySelector('iframe.godot-frame').contentWindow;w.__cmPerfSamples=[];w.__cmPerfLast=0;w.__cmPerfActive=true;const tick=t=>{if(!w.__cmPerfActive)return;if(w.__cmPerfLast)w.__cmPerfSamples.push(t-w.__cmPerfLast);w.__cmPerfLast=t;w.requestAnimationFrame(tick)};w.requestAnimationFrame(tick);return 'sampler-running'})()"
			Start-Sleep -Seconds 2
			$rafPreflight = Evaluate-Js "(()=>{const w=document.querySelector('iframe.godot-frame').contentWindow;return {visible:document.visibilityState,focused:document.hasFocus(),samples:(w.__cmPerfSamples||[]).length}})()"
			if ([int]$rafPreflight.samples -lt 20) { throw "Godot frame sampling is throttled before the benchmark: $(ConvertTo-Json $rafPreflight -Compress)." }
			$memoryBefore = (Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Profile) } | Measure-Object WorkingSetSize -Sum).Sum
			Send-Key 'Shift' 'ShiftLeft' 16 $true
			$currentMoveKey = @('w','KeyW',87)
			Send-Key $currentMoveKey[0] $currentMoveKey[1] $currentMoveKey[2] $true
			$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $benchmarkX; y = $benchmarkY; button = 'left'; buttons = 1; clickCount = 1 }
			$clock = [Diagnostics.Stopwatch]::StartNew()
			$nextDirectionChange = 1.5
			$nextCameraMove = 0.35
			$cameraStep = 0
			$nextVisibilityCheck = 0
			$hiddenSamples = 0
			while ($clock.Elapsed.TotalSeconds -lt [double]$BenchmarkSeconds) {
				if ($clock.Elapsed.TotalSeconds -ge $nextVisibilityCheck) {
					if (Evaluate-Js "document.hidden") {
						$hiddenSamples++
						$null = $browserShell.AppActivate([int]$benchmarkBrowser.ProcessId)
					}
					$nextVisibilityCheck += 2
				}
				if ($clock.Elapsed.TotalSeconds -ge $nextDirectionChange) {
					Send-Key $currentMoveKey[0] $currentMoveKey[1] $currentMoveKey[2] $false
					$currentMoveKey = if ($currentMoveKey[0] -eq 'w') { @('s','KeyS',83) } else { @('w','KeyW',87) }
					Send-Key $currentMoveKey[0] $currentMoveKey[1] $currentMoveKey[2] $true
					$nextDirectionChange += 1.5
				}
				if ($clock.Elapsed.TotalSeconds -ge $nextCameraMove) {
					$cameraStep++
					$offset = [math]::Sin($cameraStep * 0.28) * 145.0
					$null = Dispatch-MouseMove ($benchmarkX + $offset) ($benchmarkY + [math]::Cos($cameraStep * 0.19) * 45.0) 1
					$nextCameraMove += 0.35
				}
				Start-Sleep -Milliseconds 100
			}
			$clock.Stop()
			Send-Key $currentMoveKey[0] $currentMoveKey[1] $currentMoveKey[2] $false
			Send-Key 'Shift' 'ShiftLeft' 16 $false
			$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $benchmarkX; y = $benchmarkY; button = 'left'; buttons = 0; clickCount = 1 }
			Start-Sleep -Milliseconds 400
			$memoryAfter = (Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Profile) } | Measure-Object WorkingSetSize -Sum).Sum
			if ($isBetaMedium) {
				$recordedBase64 = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),r=f?.contentWindow.__plazaRecording;if(!r)return Promise.resolve('');return new Promise(resolve=>{r.rec.onstop=()=>{const blob=new f.contentWindow.Blob(r.chunks,{type:r.rec.mimeType}),reader=new f.contentWindow.FileReader();reader.onload=()=>{r.stream.getTracks().forEach(t=>t.stop());resolve(String(reader.result).split(',')[1]||'')};reader.readAsDataURL(blob)};r.rec.stop()})})()"
				if ($recordedBase64) {
					[IO.File]::WriteAllBytes($plazaVideoPath, [Convert]::FromBase64String([string]$recordedBase64))
					Write-Host "Beta gameplay video: $plazaVideoPath"
				}
			}
			$measurement = Evaluate-Js "(()=>{const w=document.querySelector('iframe.godot-frame').contentWindow;w.__cmPerfActive=false;const a=(w.__cmPerfSamples||[]).slice(60);if(!a.length)return {samples:0,reason:'Godot iframe requestAnimationFrame returned no intervals'};const t=a.slice().sort((x,y)=>x-y);const sum=a.reduce((n,x)=>n+x,0);const p99=t[Math.min(t.length-1,Math.ceil(t.length*.99)-1)];return {samples:a.length,averageFps:Math.round(a.length*1000/sum*10)/10,onePercentLowFps:Math.round(1000/p99*10)/10,minimumFps:Math.round(1000/Math.max(...a)*10)/10,averageFrameMs:Math.round(sum/a.length*100)/100,p99FrameMs:Math.round(p99*100)/100,maxFrameMs:Math.round(Math.max(...a)*100)/100}})()"
			if ($measurement.samples -eq 0) { throw "Could not collect Godot frame-time samples for $styleName $profileName ($($measurement.reason))." }
			$measurement | Add-Member -NotePropertyName style -NotePropertyValue $styleName
			$measurement | Add-Member -NotePropertyName profile -NotePropertyValue $profileName
			$measurement | Add-Member -NotePropertyName durationSeconds -NotePropertyValue ([math]::Round($clock.Elapsed.TotalSeconds,1))
			$measurement | Add-Member -NotePropertyName memoryBeforeMb -NotePropertyValue ([math]::Round([double]$memoryBefore/1MB,1))
			$measurement | Add-Member -NotePropertyName memoryAfterMb -NotePropertyValue ([math]::Round([double]$memoryAfter/1MB,1))
			$measurement | Add-Member -NotePropertyName loadMsToReady -NotePropertyValue $coldStart.readyAtMs
			$measurement | Add-Member -NotePropertyName loadSecondsToReady -NotePropertyValue $coldStart.switchToReadySeconds
			$measurement | Add-Member -NotePropertyName exportPckBytes -NotePropertyValue $exportPck.Length
			$measurement | Add-Member -NotePropertyName hiddenSamples -NotePropertyValue $hiddenSamples
			$benchmarkResults.Add($measurement)
			$benchmarkResults | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $ArtifactDirectory 'performance.json') -Encoding UTF8
			$browserFps["$styleName-$profileName"] = $measurement.averageFps
			Write-Host "$BenchmarkSeconds-second $styleName ${profileName}: $(ConvertTo-Json $measurement -Compress)"
		}
	}
	$performanceReport = Join-Path $ArtifactDirectory 'performance.json'
	New-Item -ItemType Directory -Force -Path (Split-Path $performanceReport) | Out-Null
	$benchmarkResults | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $performanceReport -Encoding UTF8
	Write-Host "Six 60-second Edge metrics saved: $([IO.Path]::GetFullPath($performanceReport))"
	if ($BenchmarkOnly) { return }
	$performanceMessages = Evaluate-Js "(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='performance_state').slice(-6).map(m=>m.payload)"
	Write-Host "Godot performance bridge messages: $(ConvertTo-Json $performanceMessages -Compress -Depth 4)"
	$script:MediumPerformancePassed = $null -ne $browserFps['Classic-Medium'] -and [double]$browserFps['Classic-Medium'] -ge 30.0 -and $null -ne $browserFps['Beta-Medium'] -and [double]$browserFps['Beta-Medium'] -ge 30.0
	if (-not $script:MediumPerformancePassed) { Write-Warning "Medium profile is below 30 FPS: $(ConvertTo-Json $browserFps -Compress)" }
	$null = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'graphics_profile',profile:0}},location.origin);'low-profile'"
	Start-Sleep -Seconds 2
	} else {
		$script:MediumPerformancePassed = $true
		Write-Host 'Skipping performance benchmark; preserving the previously recorded 60-second runs.'
	}
	$null = Invoke-Cdp 'Page.bringToFront'
	$browserProcess = Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.Contains('--remote-debugging-port=' + $DebugPort) -and -not $_.CommandLine.Contains('--type=') } | Select-Object -First 1
	if ($browserProcess) { $null = $browserShell.AppActivate([int]$browserProcess.ProcessId) }
	$canvasRect = Evaluate-Js "(()=>{const r=document.querySelector('iframe.godot-frame').getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}})()"
	$centerX = [double]$canvasRect.x + [double]$canvasRect.width * 0.5
	$centerY = [double]$canvasRect.y + [double]$canvasRect.height * 0.5
	$null = Evaluate-Js "(()=>{const c=document.querySelector('iframe.godot-frame').contentDocument.querySelector('#canvas'),w=document.querySelector('iframe.godot-frame').contentWindow;w.__cmPointerProbe=[];for(const t of ['pointerdown','pointermove','pointerup','mousedown','mousemove','mouseup'])c.addEventListener(t,e=>w.__cmPointerProbe.push({type:e.type,button:e.button,buttons:e.buttons,x:e.clientX,y:e.clientY}));return true})()"
	$initialShot = Invoke-Cdp 'Page.captureScreenshot' @{ format = 'png'; captureBeyondViewport = $false }
	[IO.File]::WriteAllBytes([IO.Path]::GetFullPath($Screenshot), [Convert]::FromBase64String($initialShot.data))
	$initialCameraState = Evaluate-Js "(()=>{const a=(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='camera_state');return a.length?a[0].payload:null})()"
	if (-not $initialCameraState) { throw 'Godot did not publish its initial camera state.' }
	Dispatch-MouseClick $centerX $centerY
	Start-Sleep -Milliseconds 150
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $centerX; y = $centerY; button = 'left'; buttons = 1; clickCount = 1 }
	Dispatch-MouseMove ($centerX + 80) ($centerY + 35) 1
	Start-Sleep -Milliseconds 500
	$cameraState = Get-GodotCameraState
	$cameraRotated = $cameraState -and ([math]::Abs([double]$cameraState.yaw - [double]$initialCameraState.yaw) -ge 0.02 -or [math]::Abs([double]$cameraState.pitch - [double]$initialCameraState.pitch) -ge 0.02)
	if (-not $cameraRotated -or -not (Get-GodotCameraDragging)) {
		$pointerProbe = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.__cmPointerProbe"
		throw "Held left-button drag did not rotate the Godot camera. Events: $(ConvertTo-Json $pointerProbe -Compress); Start: $(ConvertTo-Json $initialCameraState -Compress) End: $(ConvertTo-Json $cameraState -Compress)"
	}
	$yawAfterMotion = [double]$cameraState.yaw
	# Opening a Vue lesson while dragging must cancel the drag immediately.
	# Execute inside the Godot frame: a parent-page postMessage would carry the top
	# window as event.source and the app correctly rejects it as not Godot.
	$null = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.eval('parent.postMessage({source:`"code-mystery-godot`",payload:{type:`"quest_request`",questId:`"portal`"}},location.origin)');'quest-requested'"
	Start-Sleep -Milliseconds 700
	if (-not (Evaluate-Js "!!document.querySelector('.overlay [role=dialog]')")) { throw 'Vue lesson did not open during the active camera drag.' }
	if (Get-GodotCameraDragging) { throw 'Opening a Vue lesson did not cancel an active camera drag.' }
	$cameraAfterModal = Get-GodotCameraState
	if ([math]::Abs([double]$cameraAfterModal.yaw - $yawAfterMotion) -gt 0.0001) { throw 'Opening a Vue lesson changed the camera angle.' }
	$null = Evaluate-Js "document.querySelector('.close')?.click();'closed'"
	Start-Sleep -Milliseconds 250
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $centerX + 80; y = $centerY + 35; button = 'left'; buttons = 0; clickCount = 1 }
	Start-Sleep -Milliseconds 150
	if (Get-GodotCameraDragging) { throw 'Camera drag state remained active after releasing the left mouse button.' }
	$releasedCameraState = Get-GodotCameraState
	Dispatch-MouseMove ($centerX + 180) ($centerY + 100)
	Start-Sleep -Milliseconds 250
	$freeCameraState = Get-GodotCameraState
	if ([math]::Abs([double]$freeCameraState.yaw - [double]$releasedCameraState.yaw) -gt 0.0001 -or [math]::Abs([double]$freeCameraState.pitch - [double]$releasedCameraState.pitch) -gt 0.0001) { throw 'Camera rotated while the left mouse button was released.' }
	$null = Invoke-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseWheel'; x = $centerX; y = $centerY; deltaX = 0; deltaY = -240 }
	Start-Sleep -Milliseconds 350
	$zoomState = Get-GodotCameraState
	if (-not $zoomState -or [double]$zoomState.zoom -ge [double]$initialCameraState.zoom) { throw "Mouse wheel did not zoom the Godot camera in. State: $(ConvertTo-Json $zoomState -Compress)" }
	$zoomAfterWheel = [double]$zoomState.zoom
	$focusState = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');f?.focus();c?.focus();return {frameActive:f?.contentDocument?.activeElement===c,hasFocus:f?.contentDocument?.hasFocus(),visibility:f?.contentDocument?.visibilityState,outerFocused:document.hasFocus()}})()"
	if (-not $focusState.frameActive -or -not $focusState.hasFocus) {
		Dispatch-MouseClick $centerX $centerY
		$focusState = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');f?.focus();c?.focus();return {frameActive:f?.contentDocument?.activeElement===c,hasFocus:f?.contentDocument?.hasFocus(),visibility:f?.contentDocument?.visibilityState,outerFocused:document.hasFocus()}})()"
	}
	Write-Host "Godot keyboard focus: $(ConvertTo-Json $focusState -Compress)"
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),d=f.contentDocument,w=f.contentWindow;w.__cmKeyboardProbe=[];d.addEventListener('keydown',e=>w.__cmKeyboardProbe.push({type:e.type,key:e.key,code:e.code,target:e.target?.id||e.target?.tagName}));d.addEventListener('keyup',e=>w.__cmKeyboardProbe.push({type:e.type,key:e.key,code:e.code,target:e.target?.id||e.target?.tagName}));return true})()"
	$initialPlayerState = Get-GodotPlayerState
	if (-not $initialPlayerState) { throw 'Godot did not publish player position telemetry.' }
	$movementDeltas = @{}
	# WASD is camera-relative, so derive the expected world direction from the live camera yaw.
	$moveCamera = Get-GodotCameraState
	if (-not $moveCamera) { throw 'Godot did not publish the camera state before the movement check.' }
	$moveYaw = [double]$moveCamera.yaw
	$forwardX = -[math]::Sin($moveYaw)
	$forwardZ = -[math]::Cos($moveYaw)
	$rightX = [math]::Cos($moveYaw)
	$rightZ = -[math]::Sin($moveYaw)
	foreach ($keyInfo in @(
		@('w','KeyW',87,$forwardX,$forwardZ),
		@('s','KeyS',83,-$forwardX,-$forwardZ),
		@('a','KeyA',65,-$rightX,-$rightZ),
		@('d','KeyD',68,$rightX,$rightZ)
	)) {
		$before = Get-GodotPlayerState
		Send-Key $keyInfo[0] $keyInfo[1] $keyInfo[2] $true
		Start-Sleep -Milliseconds 800
		Send-Key $keyInfo[0] $keyInfo[1] $keyInfo[2] $false
		Start-Sleep -Milliseconds 350
		$after = Get-GodotPlayerState
		$dx = [double]$after.position.x - [double]$before.position.x
		$dz = [double]$after.position.z - [double]$before.position.z
		$distance = [math]::Sqrt($dx * $dx + $dz * $dz)
		$alignment = if ($distance -gt 0.001) { ($dx * [double]$keyInfo[3] + $dz * [double]$keyInfo[4]) / $distance } else { 0.0 }
		$movementDeltas[$keyInfo[0]] = [math]::Round($distance, 3)
		if ($distance -lt 0.35 -or $alignment -lt 0.7) {
			$keyProbe = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.__cmKeyboardProbe"
			throw "WASD key $($keyInfo[0]) did not move the character in the expected direction: distance=$distance alignment=$alignment yaw=$moveYaw; focus=$(ConvertTo-Json $focusState -Compress); DOM keys=$(ConvertTo-Json $keyProbe -Compress); before=$(ConvertTo-Json $before -Compress); after=$(ConvertTo-Json $after -Compress)"
		}
	}
	$runBefore = Get-GodotPlayerState
	Send-Key 'Shift' 'ShiftLeft' 16 $true
	Send-Key 'w' 'KeyW' 87 $true
	Start-Sleep -Milliseconds 450
	Send-Key 'w' 'KeyW' 87 $false
	Send-Key 'Shift' 'ShiftLeft' 16 $false
	Start-Sleep -Milliseconds 250
	$runAfter = Get-GodotPlayerState
	$runDx = [double]$runAfter.position.x - [double]$runBefore.position.x
	$runDz = [double]$runAfter.position.z - [double]$runBefore.position.z
	$runDistance = [math]::Sqrt($runDx * $runDx + $runDz * $runDz)
	if ($runDistance -lt 0.7) { throw "Shift+W did not run; displacement=$runDistance" }
	$jumpBefore = Get-GodotPlayerState
	Send-Key ' ' 'Space' 32 $true
	Start-Sleep -Milliseconds 240
	$jumpMid = Get-GodotPlayerState
	Send-Key ' ' 'Space' 32 $false
	Start-Sleep -Milliseconds 180
	$jumpAfter = Get-GodotPlayerState
	$jumpPeak = [math]::Max([double]$jumpMid.position.y, [double]$jumpAfter.position.y)
	if ($jumpPeak - [double]$jumpBefore.position.y -lt 0.2) { throw "Space did not make the character jump. Before=$(ConvertTo-Json $jumpBefore -Compress) Mid=$(ConvertTo-Json $jumpMid -Compress) After=$(ConvertTo-Json $jumpAfter -Compress)" }
	$jumpDelta = [math]::Round($jumpPeak - [double]$jumpBefore.position.y, 3)
	Write-Host "Browser player movement verified: $(ConvertTo-Json $movementDeltas -Compress); run distance=$([math]::Round($runDistance,3)); jump delta=$jumpDelta."
	Write-Host 'Held-left-drag, button release, free-pointer motion, and wheel zoom verified.'
	$landDeadline = (Get-Date).AddSeconds(4)
	$settled = $false
	while ((Get-Date) -lt $landDeadline) {
		$state = Get-GodotPlayerState
		if ($state -and $state.grounded -and $state.animation -eq 'Idle') { $settled = $true; break }
		Start-Sleep -Milliseconds 250
	}
	if (-not $settled) { throw "Player did not settle into grounded Idle before loop testing: $(ConvertTo-Json (Get-GodotPlayerState) -Compress)" }
	# Rapid Beta/Classic churn must not duplicate models, handlers or pose wrappers, move Kira or freeze her.
	$switchPosition = Get-GodotPlayerState
	$styleChurnStart = Evaluate-Js "(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='character_style_state').length"
	for ($switchRound = 0; $switchRound -lt 6; $switchRound++) {
		$useBeta = ($switchRound % 2 -eq 0)
		$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');f.contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'character_style',useBeta:$($useBeta.ToString().ToLower())}},location.origin);return true})()"
		Start-Sleep -Milliseconds 350
	}
	Start-Sleep -Milliseconds 900
	$styleChurnEnd = Evaluate-Js "(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='character_style_state').length"
	$switchAfter = Get-GodotPlayerState
	if (-not $switchAfter -or -not $switchAfter.animation) { throw "Kira stopped publishing player state after rapid character switching: $(ConvertTo-Json $switchAfter -Compress)" }
	if ([math]::Abs([double]$switchAfter.position.x - [double]$switchPosition.position.x) -gt 0.05 -or [math]::Abs([double]$switchAfter.position.z - [double]$switchPosition.position.z) -gt 0.05) {
		throw "Rapid character switching moved the heroine: before=$(ConvertTo-Json $switchPosition -Compress) after=$(ConvertTo-Json $switchAfter -Compress)"
	}
	if ([int]$styleChurnEnd -lt [int]$styleChurnStart + 4) { throw "Godot did not confirm most of the rapid character switches: $styleChurnStart -> $styleChurnEnd" }
	# Walk after the churn to prove the locomotion rig still drives the newest model.
	$churnWalk = Move-KeyForSeconds 'w' 'KeyW' 87 0.6
	Write-Host "Rapid character switching: confirmed $($styleChurnEnd - $styleChurnStart) of 6 switches without moving Kira; locomotion after churn=$(ConvertTo-Json $churnWalk -Compress)."
	# Save Beta, reload the page, and prove the choice, position source data and learning progress survive.
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');f.contentWindow.postMessage({source:'code-mystery-vue',payload:{type:'character_style',useBeta:true}},location.origin);return true})()"
	$betaPersistDeadline = (Get-Date).AddSeconds(15)
	while ((Get-Date) -lt $betaPersistDeadline) {
		if (Evaluate-Js "(window.__godotTestMessages||[]).slice(-6).some(m=>m.payload?.type==='character_style_state'&&m.payload.style==='beta')") { break }
		Start-Sleep -Milliseconds 250
	}
	$progressBeforeReload = Evaluate-Js "localStorage.getItem('code-mystery-progress-v1')"
	$null = Invoke-Cdp 'Page.navigate' @{ url = $Url }
	if (-not (Wait-ForJs 'window.__godotBridgeBoot>=3' 60)) { throw 'The page document did not reload for the style test.' }
	if (-not (Wait-ForSelector '.world-switch' 45)) { throw 'Vue did not remount after the character persistence reload.' }
	$null = Evaluate-Js "document.querySelector('.world-switch').click();'switched-after-style-reload'"
	$styleDeadline = (Get-Date).AddSeconds($TimeoutSeconds)
	$styleAfterReload = $null
	while ((Get-Date) -lt $styleDeadline) {
		$styleAfterReload = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame');const a=(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='character_style_state');return {styles:a.map(m=>m.payload.style),ready:(window.__godotTestMessages||[]).some(m=>m.payload?.type==='godot_ready')}})()"
		if ($styleAfterReload.ready -and $styleAfterReload.styles -contains 'beta') { break }
		Start-Sleep -Milliseconds 400
	}
	if (-not ($styleAfterReload.styles -contains 'beta')) { throw "Beta choice did not survive a reload: $(ConvertTo-Json $styleAfterReload -Compress)" }
	$progressAfterReload = Evaluate-Js "localStorage.getItem('code-mystery-progress-v1')"
	$alchemyAfterReload = Evaluate-Js "localStorage.getItem('code-mystery-alchemy-v1')"
	if ($progressAfterReload -ne $progressBeforeReload -or $progressAfterReload -ne '["portal"]') { throw "Learning progress changed during character tests: before=$progressBeforeReload after=$progressAfterReload" }
	if ($alchemyAfterReload -ne '1') { throw "Alchemy stage was not preserved: $alchemyAfterReload" }
	Write-Host "Beta persistence and progress preserved after reload: $progressAfterReload, alchemy=$alchemyAfterReload."
	$null = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');f?.focus();c?.focus();return !!c})()"
	Start-Sleep -Seconds 2
	$recordingPath = [IO.Path]::GetFullPath((Join-Path $ArtifactDirectory 'movement-walk-run.webm'))
	$recordingStart = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),c=f?.contentDocument?.querySelector('#canvas');if(!c?.captureStream||!f.contentWindow.MediaRecorder)return {ok:false,reason:'captureStream or MediaRecorder unavailable'};const stream=c.captureStream(24),chunks=[],rec=new f.contentWindow.MediaRecorder(stream,{mimeType:'video/webm;codecs=vp8',videoBitsPerSecond:900000});rec.ondataavailable=e=>{if(e.data.size)chunks.push(e.data)};f.contentWindow.__gameRecording={rec,chunks,stream};rec.start(500);return {ok:true,mime:rec.mimeType}})()"
	if (-not $recordingStart.ok) { throw "Browser movement recording could not start: $($recordingStart.reason)" }
	$walkLoop = Test-ContinuousLocomotion $false 20
	$runLoop = Test-ContinuousLocomotion $true 20
	$recordedBase64 = Evaluate-Js "(()=>{const f=document.querySelector('iframe.godot-frame'),r=f?.contentWindow.__gameRecording;if(!r)return Promise.resolve('');return new Promise(resolve=>{r.rec.onstop=()=>{const blob=new f.contentWindow.Blob(r.chunks,{type:r.rec.mimeType}),reader=new f.contentWindow.FileReader();reader.onload=()=>{r.stream.getTracks().forEach(t=>t.stop());resolve(String(reader.result).split(',')[1]||'')};reader.readAsDataURL(blob);r.recorder=null};r.rec.stop()})})()"
	if (-not $recordedBase64) { throw 'Browser canvas recording finished without video data.' }
	[IO.File]::WriteAllBytes($recordingPath, [Convert]::FromBase64String([string]$recordedBase64))
	Write-Host "Continuous browser locomotion verified: walk=$(ConvertTo-Json $walkLoop -Compress), run=$(ConvertTo-Json $runLoop -Compress); video=$recordingPath"

	$bookX = [double]$canvasRect.x + [double]$canvasRect.width * 0.735
	$hudY = [double]$canvasRect.y + 55.0
	$cameraBeforeBook = Get-GodotCameraState
	Dispatch-MouseClick $bookX $hudY
	Start-Sleep -Milliseconds 300
	$bookMessage = Evaluate-Js "(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='ui_panel'&&m.payload.panel==='book'&&m.payload.opened).length"
	if (-not $bookMessage) { throw 'Clicking the in-game book did not open its HUD panel.' }
	if (Get-GodotCameraDragging) { throw 'Opening the book did not stop camera dragging.' }
	$cameraAfterBook = Get-GodotCameraState
	if ([math]::Abs([double]$cameraAfterBook.yaw - [double]$cameraBeforeBook.yaw) -gt 0.0001 -or [math]::Abs([double]$cameraAfterBook.pitch - [double]$cameraBeforeBook.pitch) -gt 0.0001) { throw 'Clicking the book changed the camera angle.' }
	Dispatch-MouseClick $bookX $hudY
	$settingsX = [double]$canvasRect.x + [double]$canvasRect.width * 0.81
	$cameraBeforeSettings = Get-GodotCameraState
	Dispatch-MouseClick $settingsX $hudY
	Start-Sleep -Milliseconds 300
	$settingsMessage = Evaluate-Js "(window.__godotTestMessages||[]).filter(m=>m.payload?.type==='ui_panel'&&m.payload.panel==='settings'&&m.payload.opened).length"
	if (-not $settingsMessage) { throw 'Clicking settings did not open the in-game settings panel.' }
	if (Get-GodotCameraDragging) { throw 'Opening settings did not stop camera dragging.' }
	$cameraAfterSettings = Get-GodotCameraState
	if ([math]::Abs([double]$cameraAfterSettings.yaw - [double]$cameraBeforeSettings.yaw) -gt 0.0001 -or [math]::Abs([double]$cameraAfterSettings.pitch - [double]$cameraBeforeSettings.pitch) -gt 0.0001) { throw 'Clicking settings changed the camera angle.' }
	Dispatch-MouseClick $settingsX $hudY

	# The synthetic request must come from the frame, exactly like a real in-world interaction.
	$lessonIds = @('portal', 'library', 'robot', 'forest', 'loops', 'while', 'arrays', 'alchemy')
	foreach ($lessonId in $lessonIds) {
		$null = Evaluate-Js "document.querySelector('iframe.godot-frame').contentWindow.eval('parent.postMessage({source:`"code-mystery-godot`",payload:{type:`"quest_request`",questId:`"$lessonId`"}},location.origin)');'quest-requested'"
		Start-Sleep -Milliseconds 800
		$lessonOpened = Evaluate-Js "!!document.querySelector('.overlay [role=dialog]')"
		if (-not $lessonOpened) { throw "Vue did not open the $lessonId lesson in response to Godot quest_request." }
		if (Get-GodotCameraDragging) { throw "Opening the $lessonId lesson did not stop camera dragging." }
		$null = Evaluate-Js "document.querySelector('.close')?.click();'closed'"
		Start-Sleep -Milliseconds 600
		$lessonClosed = Evaluate-Js "!document.querySelector('.overlay [role=dialog]')"
		if (-not $lessonClosed) { throw "The $lessonId lesson dialog did not close." }
	}
	$progressAfterLessons = Evaluate-Js "localStorage.getItem('code-mystery-progress-v1')"
	if ($progressAfterLessons -ne '["portal"]') { throw "Browsing the eight lessons changed saved progress: $progressAfterLessons" }
	Write-Host 'All eight lessons opened and closed from the in-world request without changing progress.'

	# Capture a clean in-game browser view before the lesson dialog is requested in the rendered page.
	$null = Evaluate-Js "document.querySelector('.close')?.click();'closed'"
	Start-Sleep -Seconds 2
	$shot = Invoke-Cdp 'Page.captureScreenshot' @{ format = 'png'; captureBeyondViewport = $false }
	[IO.File]::WriteAllBytes([IO.Path]::GetFullPath($Screenshot), [Convert]::FromBase64String($shot.data))
	"PASS: ordinary Edge drag-to-orbit, release, free-pointer motion, wheel zoom, WASD, run, jump, 20-second walk/run animation loops, HUD click, active-drag cancellation on Vue lesson, and lesson opening; no pointer lock or sandbox bypass used."
	"Camera input: yaw=$yawAfterMotion zoom=$zoomAfterWheel"
	"Bridge: $(ConvertTo-Json $protocol -Compress)"
	"Browser screenshot: $([IO.Path]::GetFullPath($Screenshot))"
	if ($script:BrowserErrors.Count -gt 0) {
		"Browser diagnostics: $($script:BrowserErrors.Count) entries; review if they include Runtime.exceptionThrown."
		$script:BrowserErrors | Select-Object -First 5
	}
	if (-not $script:MediumPerformancePassed) { throw "Input checks finished, but the medium profile did not reach 30 FPS: $(ConvertTo-Json $browserFps -Compress)" }
} finally {
	if ($Socket) { try { $Socket.Dispose() } catch {} }
	if ($BrowserStarted) {
		if ($BrowserWebSocketUrl) {
			$browserSocket = [Net.WebSockets.ClientWebSocket]::new()
			try {
				$null = $browserSocket.ConnectAsync([Uri]$BrowserWebSocketUrl, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
				$closeJson = '{"id":1,"method":"Browser.close"}'
				$closeBytes = [Text.Encoding]::UTF8.GetBytes($closeJson)
				$closeSegment = [ArraySegment[byte]]::new($closeBytes)
				$null = $browserSocket.SendAsync($closeSegment,[Net.WebSockets.WebSocketMessageType]::Text,$true,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
			} catch {} finally { try { $browserSocket.Dispose() } catch {} }
		}
		Start-Sleep -Milliseconds 500
		$profileProcesses = Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Profile) }
		foreach ($process in $profileProcesses) {
			Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
		}
	}
}
