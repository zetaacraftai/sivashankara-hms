#!/usr/bin/env python3
"""Builds website/index.html as ONE self-contained file (styles, scripts and fonts inside),
so it looks right however it is opened: double-click, a zip preview, any web host.

Edit files in src/ (config.js = phone numbers, address, HMS link), then run:  python3 build.py
"""
import base64, pathlib, re
root = pathlib.Path(__file__).parent
src = root / 'src'
html = (src / 'index.src.html').read_text(encoding='utf-8')

fonts = (src / 'fonts.css').read_text(encoding='utf-8')
fonts = re.sub(r"url\(\.\./assets/fonts/([^)]+)\)",
               lambda m: "url(data:font/woff2;base64," + base64.b64encode((src / 'fonts' / m.group(1)).read_bytes()).decode() + ")", fonts)
css = fonts + "\n" + (src / 'site.css').read_text(encoding='utf-8')
js = "\n".join((src / f).read_text(encoding='utf-8') for f in ['config.js', 'i18n.js', 'site.js'])
icon = "data:image/svg+xml;base64," + base64.b64encode((root / 'assets' / 'favicon.svg').read_bytes()).decode()

html = html.replace('<!--STYLE-->', f'<style>\n{css}\n</style>').replace('<!--SCRIPT-->', f'<script>\n{js}\n</script>').replace('assets/favicon.svg', icon)
(root / 'index.html').write_text(html, encoding='utf-8')
print(f"index.html written ({len(html)//1024} KB, self-contained)")
