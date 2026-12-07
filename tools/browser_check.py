"""Chromeの独立したheadlessプロファイルで検証する。利用者のブラウザには接続しない。

検証専用依存 websocket-client は reference/.tools に配置する。
実行例: python tools/browser_check.py
"""
import base64
import functools
import http.server
import json
import os
from pathlib import Path
import subprocess
import sys
import threading
import time
import urllib.request
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'reference/.tools'))
import websocket

OUT=ROOT/'reference/qa';OUT.mkdir(exist_ok=True)
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*args):pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT)))
threading.Thread(target=server.serve_forever,daemon=True).start()
BASE=f'http://127.0.0.1:{server.server_port}'
chrome=Path(os.environ.get('PROGRAMFILES','C:/Program Files'))/'Google/Chrome/Application/chrome.exe'
profile=ROOT/'reference/qa/chrome-profile'
(profile/'DevToolsActivePort').unlink(missing_ok=True)
proc=subprocess.Popen([str(chrome),'--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--remote-debugging-port=0',f'--user-data-dir={profile}','about:blank'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,creationflags=0x08000000)
events=[];counter=0;checks=[];ws=None
def record(name,value):
    if not value:raise AssertionError(name)
    checks.append(name)
def cmd(method,params=None):
    global counter
    counter+=1;ident=counter
    ws.send(json.dumps({'id':ident,'method':method,'params':params or {}}))
    while True:
        response=json.loads(ws.recv())
        if response.get('id')==ident:
            if 'error' in response:raise RuntimeError(response)
            return response.get('result',{})
        if 'method' in response:events.append(response)
def evaluate(expression):
    result=cmd('Runtime.evaluate',{'expression':expression,'returnByValue':True,'awaitPromise':True})
    if result.get('exceptionDetails'):raise RuntimeError(result['exceptionDetails'])
    return result.get('result',{}).get('value')
def go(path):
    cmd('Page.navigate',{'url':BASE+path})
    for _ in range(60):
        time.sleep(.05)
        if evaluate("document.readyState==='complete'"):break
def route(name):
    evaluate(f"location.hash='{name}'");time.sleep(.1)
def click(selector):evaluate(f"document.querySelector({json.dumps(selector)}).click()")
def screenshot(name,width,height=950):
    cmd('Emulation.setDeviceMetricsOverride',{'width':width,'height':height,'deviceScaleFactor':1,'mobile':width<800})
    time.sleep(.8)
    data=cmd('Page.captureScreenshot',{'format':'png','captureBeyondViewport':False})
    (OUT/f'{name}.png').write_bytes(base64.b64decode(data['data']))
try:
    for _ in range(100):
        if (profile/'DevToolsActivePort').exists():break
        time.sleep(.1)
    port=(profile/'DevToolsActivePort').read_text().splitlines()[0]
    for attempt in range(50):
        try:
            targets=json.load(urllib.request.urlopen(f'http://127.0.0.1:{port}/json',timeout=1));break
        except Exception:
            if attempt==49:raise
            time.sleep(.1)
    ws=websocket.create_connection(next(t for t in targets if t['type']=='page')['webSocketDebuggerUrl'],timeout=15,suppress_origin=True)
    cmd('Page.enable');cmd('Runtime.enable');cmd('Network.enable')
    go('/app/index.html')
    record('home renders SVG',evaluate("document.querySelector('[data-view=home] svg')!==null"))
    screenshot('app-home-desktop',1440)
    route('make');click('[data-key=hair][data-value=long]');click('[data-key=outfit][data-value=rose]');click('[data-key=accessory][data-value=earrings]')
    record('avatar selections saved',evaluate("JSON.parse(localStorage.getItem('kyara-demo-v1')).hair==='long'"))
    screenshot('app-make-desktop',1440)
    cmd('Page.reload');time.sleep(.25)
    record('selection restored after reload',evaluate("document.querySelector('[data-key=hair][data-value=long]').getAttribute('aria-pressed')==='true'"))
    route('room');click('[data-key=wall][data-value=rose]');click('#visit-demo')
    record('sample room shown',evaluate("!document.querySelector('#return-room').hidden"))
    click('#return-room');click('#bottle-demo')
    record('gift bottle shown',evaluate("!document.querySelector('#room-preview .bottle').hidden"))
    screenshot('app-room-mobile',390)
    route('diagnosis')
    record('incomplete diagnosis rejected',evaluate("!document.querySelector('#diagnosis-form').checkValidity()"))
    for name in ['scene','mood','time']:click(f'input[name={name}][value=woody]')
    click('#diagnosis-form button[type=submit]')
    record('diagnosis result woody',evaluate("document.querySelector('#diagnosis-result').textContent.includes('ウッディ')"))
    for note in ['rose','jasmine','lavender','geranium','bergamot']:click(f'[data-note={note}]')
    record('four note limit',evaluate("JSON.parse(localStorage.getItem('kyara-demo-v1')).notes.length===4 && document.querySelector('#notes-count').textContent.includes('4つまで')"))
    click('[data-note=rose]');click('[data-note=bergamot]')
    route('workshop');click('[data-key=bottle][data-value=leaf]')
    record('memo transferred',evaluate("document.querySelector('#workshop-memo').textContent.includes('ウッディ') && document.querySelector('#workshop-memo').textContent.includes('リーフ')"))
    route('booking')
    record('incomplete booking rejected',evaluate("!document.querySelector('#booking-form').checkValidity()"))
    evaluate("document.querySelector('#booking-date').value='2000-01-01'")
    record('past date rejected',evaluate("document.querySelector('#booking-date').validity.rangeUnderflow"))
    evaluate("document.querySelector('#booking-date').value=document.querySelector('#booking-date').min;document.querySelector('#booking-time').value='13:00';document.querySelector('#booking-people').value='2'")
    click('#demo-consent');click('#booking-form button[type=submit]')
    record('review and memo displayed',evaluate("!document.querySelector('#booking-review').hidden && document.querySelector('#review-content').textContent.includes('リーフ')"))
    click('#edit-booking');record('return to edit',evaluate("!document.querySelector('#booking-form').hidden"));click('#booking-form button[type=submit]');click('#finish-booking')
    record('demo completed',evaluate("!document.querySelector('#booking-complete').hidden"))
    record('booking not persisted',evaluate("!Object.keys(JSON.parse(localStorage.getItem('kyara-demo-v1'))).some(x=>['date','time','people','booking'].includes(x))"))
    screenshot('app-booking-mobile',390)
    click('#new-booking');record('booking restart clears form',evaluate("document.querySelector('#booking-date').value==='' && !document.querySelector('#demo-consent').checked"))
    # 6系統の診断と同点時ルール。
    route('diagnosis')
    for scent in ['floral','citrus','woody','aqua','oriental','gourmand']:
        for name in ['scene','mood','time']:click(f'input[name={name}][value={scent}]')
        click('#diagnosis-form button[type=submit]')
        record(f'diagnosis {scent}',evaluate(f"JSON.parse(localStorage.getItem('kyara-demo-v1')).scent==='{scent}'"))
    click('input[name=scene][value=aqua]');click('input[name=mood][value=woody]');click('input[name=time][value=floral]');click('#diagnosis-form button[type=submit]')
    record('diagnosis tie uses first answer',evaluate("JSON.parse(localStorage.getItem('kyara-demo-v1')).scent==='aqua'"))
    # 既存保存値に未知の文字列・壊れたJSONがあっても表示・実行しない。
    evaluate("localStorage.setItem('kyara-demo-v1',JSON.stringify({hair:'<script>',notes:['rose','unknown','rose'],scent:'__proto__'}))")
    cmd('Page.reload');time.sleep(.2)
    record('invalid stored IDs sanitized',evaluate("state.hair==='bob' && state.scent===null && state.notes.length===1"))
    evaluate("localStorage.setItem('kyara-demo-v1','{broken')");cmd('Page.reload');time.sleep(.2)
    record('malformed JSON recovers',evaluate("document.querySelector('#save-status').textContent.includes('読み込めません')"))
    # 保存APIが例外を投げる環境を模擬。
    cmd('Page.addScriptToEvaluateOnNewDocument',{'source':"Storage.prototype.setItem=function(){throw new DOMException('blocked','SecurityError')}"})
    route('make');cmd('Page.reload');time.sleep(.2);click('[data-key=hair][data-value=short]')
    record('storage failure keeps interaction',evaluate("state.hair==='short' && document.querySelector('#save-status').textContent.includes('保存が利用できません')"))
    click('#reset-demo');click('#cancel-reset');record('reset cancel closes dialog',evaluate("!document.querySelector('#reset-dialog').open"))
    click('#reset-demo');click('#confirm-reset');record('reset restores defaults',evaluate("state.hair==='bob' && state.notes.length===0 && !document.querySelector('#reset-dialog').open"))
    go('/app/index.html#room')
    record('direct hash URL opens room',evaluate("!document.querySelector('[data-view=room]').hidden"))
    route('make');route('workshop');evaluate('history.back()');time.sleep(.15)
    record('browser back changes view',evaluate("!document.querySelector('[data-view=make]').hidden"))
    evaluate('history.forward()');time.sleep(.15)
    record('browser forward changes view',evaluate("!document.querySelector('[data-view=workshop]').hidden"))
    route('unknown');record('unknown hash falls back home',evaluate("!document.querySelector('[data-view=home]').hidden"))
    route('make');evaluate("document.querySelector('#main').focus()")
    cmd('Input.dispatchKeyEvent',{'type':'keyDown','key':'Tab','code':'Tab','windowsVirtualKeyCode':9});cmd('Input.dispatchKeyEvent',{'type':'keyUp','key':'Tab','code':'Tab','windowsVirtualKeyCode':9})
    record('keyboard reaches editor button',evaluate("document.activeElement.matches('button.choice')"))
    # 全ページ・全画面をデスクトップ/モバイルで検査。
    paths=['/index.html','/proposal/index.html','/market-research/index.html','/persona/index.html','/sitemap/index.html','/wireframe/index.html','/design-guideline/index.html']
    for width in [1440,390,320]:
        cmd('Emulation.setDeviceMetricsOverride',{'width':width,'height':950,'deviceScaleFactor':1,'mobile':width<800})
        for path in paths:
            go(path);record(f'no page overflow {width} {path}',evaluate('document.documentElement.scrollWidth<=innerWidth+1'))
            if width in [1440,390]:
                screenshot(path.split('/')[1].replace('index.html','hub')+f'-{width}',width)
                if width==1440:
                    full=cmd('Page.captureScreenshot',{'format':'png','captureBeyondViewport':True,'clip':{'x':0,'y':0,'width':width,'height':evaluate('document.documentElement.scrollHeight'),'scale':1}})
                    (OUT/(path.split('/')[1].replace('index.html','hub')+'-full.png')).write_bytes(base64.b64decode(full['data']))
        go('/app/index.html')
        for name in ['home','make','room','diagnosis','workshop','booking']:
            route(name);record(f'no app overflow {width} {name}',evaluate('document.documentElement.scrollWidth<=innerWidth+1'))
    # 直接HTMLを開く閲覧方法も検証（保存の挙動はブラウザ依存）。
    cmd('Page.navigate',{'url':(ROOT/'app/index.html').as_uri()+'#make'});time.sleep(.25)
    record('local HTML opens editor',evaluate("!document.querySelector('[data-view=make]').hidden && document.querySelector('[data-view=make] svg')!==null"))
    record('no JavaScript exceptions',not any(e['method']=='Runtime.exceptionThrown' for e in events))
    outbound=[e['params']['request']['url'] for e in events if e['method']=='Network.requestWillBeSent' and not e['params']['request']['url'].startswith((BASE,ROOT.as_uri()+'/','data:','about:'))]
    record('no external requests from pages',not outbound)
    result={'passed':len(checks),'checks':checks,'js_errors':[e for e in events if e['method']=='Runtime.exceptionThrown'],'outbound_requests':outbound,'browser':cmd('Browser.getVersion')}
    (OUT/'browser-results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print(f'PASS: {len(checks)} browser checks; no JS errors; no external requests. Screenshots: reference/qa/')
finally:
    if ws:
        try:cmd('Browser.close')
        except Exception:pass
        ws.close()
    try:proc.wait(timeout=5)
    except subprocess.TimeoutExpired:proc.terminate()
    server.shutdown();server.server_close()
