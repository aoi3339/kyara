param([string]$ChromePath = 'C:/Program Files/Google/Chrome/Application/chrome.exe')
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$outputPath = Join-Path $repoRoot 'qa-output'
[IO.Directory]::CreateDirectory($outputPath) | Out-Null
$profilePath = Join-Path ([IO.Path]::GetTempPath()) ('kyara-submission-qa-' + [guid]::NewGuid().ToString('N'))
$chromeArgs = @('--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--remote-debugging-port=0',('--user-data-dir="' + $profilePath + '"'),'about:blank')
$browserProcess = Start-Process -FilePath $ChromePath -ArgumentList $chromeArgs -WindowStyle Hidden -PassThru
$script:socket = $null
$script:sequence = 0
$script:exceptions = [Collections.Generic.List[string]]::new()
$script:externalRequests = [Collections.Generic.HashSet[string]]::new()
$checks = [Collections.Generic.List[object]]::new()
function Send-Cdp([string]$method, [hashtable]$parameters = @{}) {
    $script:sequence++
    $requestId = $script:sequence
    $json = @{id=$requestId;method=$method;params=$parameters} | ConvertTo-Json -Compress -Depth 30
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $tokenSource = [Threading.CancellationTokenSource]::new(20000)
    try {
        $script:socket.SendAsync([ArraySegment[byte]]::new($bytes), [Net.WebSockets.WebSocketMessageType]::Text, $true, $tokenSource.Token).GetAwaiter().GetResult() | Out-Null
        while ($true) {
            $message = [IO.MemoryStream]::new()
            do {
                $buffer = [byte[]]::new(65536)
                $received = $script:socket.ReceiveAsync([ArraySegment[byte]]::new($buffer), $tokenSource.Token).GetAwaiter().GetResult()
                $message.Write($buffer, 0, $received.Count)
            } while (-not $received.EndOfMessage)
            $response = [Text.Encoding]::UTF8.GetString($message.ToArray()) | ConvertFrom-Json
            $message.Dispose()
            if ($response.method -eq 'Runtime.exceptionThrown') { $script:exceptions.Add(($response.params | ConvertTo-Json -Compress -Depth 10)) }
            if ($response.method -eq 'Network.requestWillBeSent') {
                $requestUrl = $response.params.request.url
                if ($requestUrl -match '^https?://' -and $requestUrl -notmatch '^https?://127\.0\.0\.1[:/]') { [void]$script:externalRequests.Add($requestUrl) }
            }
            if ($response.id -eq $requestId) {
                if ($response.error) { throw ($response.error | ConvertTo-Json -Compress) }
                return $response.result
            }
        }
    } finally { $tokenSource.Dispose() }
}
function Evaluate([string]$expression) {
    $result = Send-Cdp 'Runtime.evaluate' @{expression=$expression;returnByValue=$true;awaitPromise=$true}
    if ($result.exceptionDetails) { throw ($result.exceptionDetails | ConvertTo-Json -Depth 8) }
    return $result.result.value
}
function Check([string]$name, [bool]$passed) {
    $checks.Add(@{name=$name;passed=$passed})
    if (-not $passed) { throw ('Check failed: ' + $name) }
}
function Open-Page([string]$relativePath) {
    $parts = $relativePath -split '#', 2
    $url = ([uri](Join-Path $repoRoot $parts[0])).AbsoluteUri
    if ($parts.Count -gt 1) { $url += '#' + $parts[1] }
    Send-Cdp 'Page.navigate' @{url=$url} | Out-Null
    for ($attempt=0; $attempt -lt 40; $attempt++) {
        Start-Sleep -Milliseconds 100
        if (Evaluate ('location.href === ' + ($url | ConvertTo-Json -Compress) + ' && document.readyState === "complete"')) { return }
    }
    throw ('Page did not load: ' + $relativePath)
}
function Capture([string]$name, [int]$width, [int]$height, [double]$y = 0) {
    Evaluate 'window.scrollTo(0,0)' | Out-Null
    $screenshot = Send-Cdp 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=0;y=$y;width=$width;height=$height;scale=1}}
    [IO.File]::WriteAllBytes((Join-Path $outputPath ($name + '.png')), [Convert]::FromBase64String($screenshot.data))
}
try {
    $portFile = Join-Path $profilePath 'DevToolsActivePort'
    for ($attempt=0; $attempt -lt 80 -and -not (Test-Path -LiteralPath $portFile); $attempt++) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path -LiteralPath $portFile)) { throw 'Chrome did not start' }
    $portNumber = (Get-Content -LiteralPath $portFile)[0]
    $target = $null
    for ($attempt=0; $attempt -lt 30 -and -not $target; $attempt++) {
        $targetList = Invoke-RestMethod -Uri ('http://127.0.0.1:' + $portNumber + '/json/list')
        $target = $targetList | Where-Object type -EQ 'page' | Select-Object -First 1
        if (-not $target) { Start-Sleep -Milliseconds 100 }
    }
    if (-not $target) { throw 'Chrome page target was not available' }
    $script:socket = [Net.WebSockets.ClientWebSocket]::new()
    $script:socket.ConnectAsync([uri]$target.webSocketDebuggerUrl, [Threading.CancellationToken]::None).GetAwaiter().GetResult() | Out-Null
    Send-Cdp 'Page.enable' | Out-Null
    Send-Cdp 'Runtime.enable' | Out-Null
    Send-Cdp 'Network.enable' | Out-Null
    $pages = @('index.html','proposal/index.html','market-research/index.html','persona/index.html','sitemap/index.html','wireframe/index.html','design-guideline/index.html','app/index.html')
    foreach ($width in @(1440,390,320)) {
        Send-Cdp 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=$false} | Out-Null
        foreach ($page in $pages) {
            Open-Page $page
            Check ($width.ToString() + 'px layout: ' + $page) (Evaluate 'document.documentElement.scrollWidth <= innerWidth + 1')
            Check ($width.ToString() + 'px resources: ' + $page) (Evaluate '[...document.styleSheets].length > 0 && [...document.images].every(i=>!i.getAttribute("src") || (i.complete && i.naturalWidth>0))')
            if ($page -ne 'app/index.html') {
                Check ($width.ToString() + 'px notice: ' + $page) (Evaluate '!!document.querySelector(".document-banner") && !!document.querySelector("footer")')
                if ($width -ne 320) {
                    $fileName = ($page -replace '/index.html','' -replace '.html','' -replace '/', '-')
                    Capture ($fileName + '-' + $width) $width 1000
                }
            }
        }
        foreach ($route in @('home','make','atelier','diagnosis','workshop','booking')) {
            Open-Page ('app/index.html#' + $route)
            Check ($width.ToString() + 'px app route ' + $route) (Evaluate ('document.querySelector("[data-view=' + $route + ']").hidden === false && [...document.querySelectorAll("[data-view]")].filter(v=>!v.hidden).length === 1 && document.documentElement.scrollWidth <= innerWidth + 1'))
        }
    }
    Send-Cdp 'Emulation.setDeviceMetricsOverride' @{width=1440;height=1000;deviceScaleFactor=1;mobile=$false} | Out-Null
    Open-Page 'wireframe/index.html'
    Check 'Six desktop and six mobile wireframes' (Evaluate 'document.querySelectorAll(".wire-spec").length===6 && document.querySelectorAll(".phone-spec").length===6')
    $wireY = Evaluate 'document.querySelector(".phone-gallery").getBoundingClientRect().top + scrollY - 70'
    Capture 'wireframe-mobile-diagrams' 1440 1000 $wireY
    Open-Page 'app/index.html#make'
    Check 'Avatar choice updates and is selected' (Evaluate '(()=>{const b=document.querySelector("#make-controls button:not([aria-pressed=true])");b.click();return b.getAttribute("aria-pressed")==="true"})()')
    Open-Page 'app/index.html#diagnosis'
    Check 'Diagnosis result and twelve note choices' (Evaluate '(()=>{state.avatarStatus="created";save();render();document.querySelector("[data-select-recipe=clear-floral]").click();return !document.querySelector("#diagnosis-result").hidden && document.querySelectorAll("#scent-options button").length===12})()')
    Check 'Four-note upper bound' (Evaluate '(()=>{state.notes=[];render();for(let i=0;i<5;i++)document.querySelectorAll("#scent-options button")[i].click();return document.querySelectorAll("#scent-options button[aria-pressed=true]").length===4})()')
    Open-Page 'app/index.html#workshop'
    Check 'Selected scent notes reach workshop memo' (Evaluate 'document.querySelector("#workshop-memo").textContent.length > 25')
    Open-Page 'app/index.html#booking'
    Check 'Booking input reaches review' (Evaluate '(()=>{const d=document.querySelector("#booking-date");d.value=d.min;document.querySelector("#booking-time").value="11:00";document.querySelector("#demo-consent").checked=true;document.querySelector("#booking-form").requestSubmit();return !document.querySelector("#booking-review").hidden && document.querySelector("#booking-form").hidden})()')
    Check 'Booking edit returns to input' (Evaluate '(()=>{document.querySelector("#edit-booking").click();return !document.querySelector("#booking-form").hidden && document.querySelector("#booking-review").hidden})()')
    Check 'Demo booking completes' (Evaluate '(()=>{document.querySelector("#booking-form").requestSubmit();document.querySelector("#finish-booking").click();return !document.querySelector("#booking-complete").hidden && document.querySelector("#booking-review").hidden})()')
    Check 'No personal information form fields' (Evaluate '!document.querySelector("input[type=email],input[type=tel],input[type=text],textarea")')
    Check 'No JavaScript exceptions' ($script:exceptions.Count -eq 0)
    Check 'No external runtime requests' ($script:externalRequests.Count -eq 0)
    Write-Output ('PASS: ' + $checks.Count + ' browser checks')
} finally {
    $report = @{date='2026-12-08';checks=@($checks.ToArray());exceptions=@($script:exceptions.ToArray());externalRequests=@($script:externalRequests);profile=$profilePath}
    [IO.File]::WriteAllText((Join-Path $outputPath 'submission-results.json'), ($report | ConvertTo-Json -Depth 20), [Text.UTF8Encoding]::new($false))
    if ($script:socket) { $script:socket.Dispose() }
    if ($browserProcess -and -not $browserProcess.HasExited) { Stop-Process -Id $browserProcess.Id -ErrorAction SilentlyContinue }
}

