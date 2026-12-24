// node readme.mjs: shows README.md the way GitHub does (offline), and checks every local image and link in it.
import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs'
import { fileURLToPath, pathToFileURL } from 'node:url'
const root = fileURLToPath(new URL('../../', import.meta.url)), { marked } = await import(pathToFileURL(process.env.MARKED).href)
const css = `:root{color-scheme:light;--fg:#1f2328;--mute:#59636e;--bg:#fff;--line:#d1d9e0;--code:#818b981f;--pre:#f6f8fa;--link:#0969da}
.dark{color-scheme:dark;--fg:#f0f6fc;--mute:#9198a1;--bg:#0d1117;--line:#3d444d;--code:#656c7633;--pre:#151b23;--link:#4493f8}
body{margin:0;font:16px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI","Noto Sans",Helvetica,Arial,sans-serif;color:var(--fg);background:var(--bg)}
article{width:838px;margin:24px auto;padding:32px;border:1px solid var(--line);border-radius:6px;background:var(--bg);box-sizing:border-box}
h1,h2{padding-bottom:.3em;border-bottom:1px solid var(--line)}h1,h2,h3{margin:24px 0 16px;font-weight:600;line-height:1.25}h1{font-size:2em;margin-top:0}h2{font-size:1.5em}h3{font-size:1.25em}
p,ul,ol,pre,table,blockquote,details{margin:0 0 16px}ul,ol{padding-left:2em}li+li{margin-top:.25em}a{color:var(--link)}img{max-width:100%;box-sizing:content-box}
code{font:85%/1.45 ui-monospace,SFMono-Regular,"SF Mono",Menlo,monospace;background:var(--code);padding:.2em .4em;border-radius:6px}pre{background:var(--pre);padding:16px;border-radius:6px;overflow:auto}pre code{background:none;padding:0;font-size:13.6px}
table{border-collapse:collapse;display:block;width:max-content;max-width:100%;overflow:auto}th,td{padding:6px 13px;border:1px solid var(--line)}tr:nth-child(2n){background:var(--pre)}blockquote{padding:0 1em;color:var(--mute);border-left:.25em solid var(--line)}hr{height:.25em;border:0;background:var(--line);margin:24px 0}`
const page = (body, theme) => `<!doctype html><meta charset="utf-8"><base href="file://${root}"><title>README preview</title><style>${css}</style><body class="${theme}"><article>${body}</article>`
for (const folder of ['previews', 'gifs']) mkdirSync(root + '.build/' + folder, { recursive: true })
const text = readFileSync(root + 'README.md', 'utf8'), html = marked.parse(text, { gfm: true })
for (const theme of ['light', 'dark']) writeFileSync(root + `.build/previews/55-readme-${theme}.html`, page(html, theme))
const gifs = ['hero', 'calm', 'busy', 'empty', 'refueled', 'asleep'].map(n => `<p><img src="docs/${n}.gif" width="400"></p>`).join('')
for (const theme of ['light', 'dark']) writeFileSync(root + `.build/gifs/gifs-${theme}.html`, page(gifs, theme))
const paths = [...html.matchAll(/(?:src|srcset|href)="([^"#]+)"/g)].map(m => m[1]).filter(p => !/^(https?:|mailto:|\.\.\/\.\.\/)/.test(p))
console.log('README.md references:'); for (const p of new Set(paths)) console.log(existsSync(root + decodeURI(p)) ? '  exists ' : '  MISSING', p)
