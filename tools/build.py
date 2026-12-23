#!/usr/bin/env python3
"""Rebuild the install site from the game's source folder (the same files as the claude.ai version).

usage: python3 tools/build.py /path/to/jupiter   (run from the repository root)

  index.html            the install page: logo, an Install button, nothing else
  play/                 the game itself, opened only by the installed app
  fonts/ icons/ js/three.min.js   shared files the game loads offline
  manifest.webmanifest, sw.js     what makes it installable and offline
"""
import os, re, shutil, sys, hashlib, json

SRC = os.path.abspath(sys.argv[1]); OUT = os.path.abspath('.')
PLAY = os.path.join(OUT, 'play')
shutil.rmtree(PLAY, ignore_errors=True)
shutil.copytree(os.path.join(SRC, 'js'), os.path.join(PLAY, 'js'))
html = open(os.path.join(SRC, 'index.html'), encoding='utf-8').read()

# web fonts and three.js come from this site instead of Google and cdnjs, so the app works offline
html = html.replace('<link rel="preconnect" href="https://fonts.googleapis.com">\n', '')
html = re.sub(r'<link href="https://fonts\.googleapis\.com/css2[^"]*" rel="stylesheet">', '<link href="../fonts/fonts.css" rel="stylesheet">', html)
html = html.replace('<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>', '<script src="../js/three.min.js"></script>')
assert 'googleapis' not in html and 'cdnjs' not in html, 'an outside file is still linked'
html = html.replace('href="icons/', 'href="../icons/')   # the game's own icon links, one folder up from play/
head = ('<link rel="manifest" href="../manifest.webmanifest">\n'
        # outside the installed app this page only sends people to the install page
        "<script>(()=>{const app=matchMedia('(display-mode: fullscreen)').matches||matchMedia('(display-mode: standalone)').matches||navigator.standalone,tv=/Xbox|PlayStation|Nintendo|SMART-TV|SmartTV|Tizen|Web0S|webOS|CrKey|BRAVIA|AFT[A-Z]|OculusBrowser|Quest|Pico|Wolvic/i.test(navigator.userAgent);let web=false;try{if(/[?&]web=1/.test(location.search))localStorage.setItem('j2011-web','1');web=localStorage.getItem('j2011-web')==='1'}catch(e){}if(!(app||tv||web))location.replace('../')})();</script>\n")
html = html.replace('<link href="../fonts/fonts.css"', head + '<link href="../fonts/fonts.css"', 1)
# the app has no use for the full screen button
html = html.replace('</style>', '#bFull{display:none!important}\n</style>', 1)
reg = ("<script>if('serviceWorker' in navigator){let had=!!navigator.serviceWorker.controller,once=0;"
       "navigator.serviceWorker.addEventListener('controllerchange',()=>{if(had&&!once++)location.reload()});"
       "addEventListener('load',()=>navigator.serviceWorker.register('../sw.js',{scope:'../',updateViaCache:'none'}).then(r=>r.update()).catch(()=>{}))}</script>\n")
i = html.rfind('</body>'); html = html[:i] + reg + html[i:]
open(os.path.join(PLAY, 'index.html'), 'w', encoding='utf-8').write(html)

# the offline list: every file of the site, with a version taken from their contents
files = []
for root, dirs, names in os.walk(OUT):
    dirs[:] = [d for d in dirs if not d.startswith('.') and d not in ('tools', 'tan', 'app')]   # DidIt! (tan/, app/) is a separate app
    for n in names:
        rel = os.path.relpath(os.path.join(root, n), OUT).replace(os.sep, '/')
        if rel in ('sw.js',) or n.startswith('.'): continue
        files.append(rel)
files.sort()
h = hashlib.sha1()
for f in files: h.update(f.encode()); h.update(open(os.path.join(OUT, f), 'rb').read())
sw = open(os.path.join(OUT, 'tools', 'sw.template.js'), encoding='utf-8').read()
sw = sw.replace('__VERSION__', 'j2011-' + h.hexdigest()[:10]).replace('__FILES__', json.dumps(['./', 'play/'] + files, indent=1))
open(os.path.join(OUT, 'sw.js'), 'w', encoding='utf-8').write(sw)
print(len(files), 'files, version', h.hexdigest()[:10])
