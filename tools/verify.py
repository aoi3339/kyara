"""標準ライブラリで公開HTMLの相対リンク・ID・安全上の必須項目を確認する。"""
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import re
import subprocess

ROOT=Path(__file__).resolve().parents[1]
ROUTES={'home','make','room','diagnosis','workshop','booking','main'}
class Page(HTMLParser):
    def __init__(self):
        super().__init__();self.ids=[];self.links=[]
    def handle_starttag(self,tag,attrs):
        attrs=dict(attrs)
        if 'id' in attrs:self.ids.append(attrs['id'])
        for key in ['href','src']:
            if key in attrs:self.links.append(attrs[key])

def main():
    files=[p for p in ROOT.rglob('*') if p.is_file() and not any(part in ('reference','.git','__pycache__') for part in p.relative_to(ROOT).parts)]
    pages={}
    errors=[]
    for path in files:
        if path.suffix=='.html':
            parser=Page();parser.feed(path.read_text(encoding='utf-8'));pages[path]=parser
            if len(parser.ids)!=len(set(parser.ids)):errors.append(f'Duplicate ID: {path}')
    links=0
    for path,parser in pages.items():
        text=path.read_text(encoding='utf-8')
        for required in ['lang="ja"','name="viewport"','<title>','<main','<h1']:
            if required not in text:errors.append(f'{path}: missing {required}')
        for link in parser.links:
            parts=urlsplit(link)
            if parts.scheme or parts.netloc:continue
            links+=1
            if parts.path.startswith('/'):errors.append(f'Absolute web path: {path} {link}')
            dest=(path.parent/unquote(parts.path)).resolve() if parts.path else path
            if dest.is_dir():dest=dest/'index.html'
            if not dest.is_relative_to(ROOT) or not dest.exists():errors.append(f'Broken path: {path} {link}')
            if 'reference' in dest.relative_to(ROOT).parts:errors.append(f'Private reference linked: {path} {link}')
            if parts.fragment and dest in pages:
                if parts.fragment not in pages[dest].ids and not(dest==ROOT/'app/index.html' and parts.fragment in ROUTES):errors.append(f'Broken fragment: {path} {link}')
        if re.search(r'<(?:script|img)[^>]+(?:src)=["\']https?://',text):errors.append(f'External runtime resource: {path}')
    app=(ROOT/'app/index.html').read_text(encoding='utf-8')
    if app.count('実在企業の公式サービスとは関係ありません')<2:errors.append('App needs top and footer disclaimers')
    if any(x in app for x in ['type="email"','type="tel"','type="text"','<textarea']):errors.append('Unexpected personal/free-text input')
    js=(ROOT/'app/app.js').read_text(encoding='utf-8')
    if re.search(r'\b(fetch|XMLHttpRequest|WebSocket|sendBeacon)\b',js):errors.append('Unexpected application network API')
    ignored=subprocess.run(['git','check-ignore','reference/20261201_総合課題_指示書.txt'],cwd=ROOT,capture_output=True)
    if ignored.returncode!=0:errors.append('reference/ is not ignored')
    tracked=subprocess.run(['git','ls-files','reference'],cwd=ROOT,capture_output=True).stdout
    if tracked.strip():errors.append('reference/ is tracked')
    print(f'HTML pages: {len(pages)}; local links checked: {links}; public files: {len(files)}')
    print('PASS' if not errors else '\n'.join(errors))
    return bool(errors)
if __name__=='__main__':raise SystemExit(main())
