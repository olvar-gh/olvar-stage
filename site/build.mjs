import { mkdir, readFile, writeFile, cp, readdir } from 'node:fs/promises'
import { fileURLToPath } from 'node:url'
import { dirname, resolve, join } from 'node:path'
import assert from 'node:assert/strict'

const here = dirname(fileURLToPath(import.meta.url))
const dest = resolve(process.argv[2] || join(here, 'dist'))
const app = resolve(here, '../RehearsalWeb')
const read = name => readFile(join(here, name), 'utf8')
const emit = (name, value) => writeFile(join(dest, name), value)
assert.ok(![here, dirname(here), app, resolve(here, '../StageWeb')].includes(dest))
await mkdir(dest, { recursive: true })

// Export only a fixture build. A real backend, environment file or sign-in is unnecessary.
const expo = '_expo/static/js/web'
const commons = (await readdir(join(app, expo))).filter(name => name.startsWith('__common-'))
assert.equal(commons.length, 1)
const source = await readFile(join(app, expo, commons[0]), 'utf8')
assert.match(source, /EXPO_PUBLIC_DATA_SOURCE:"fixtures"/)
assert.match(source, /EXPO_PUBLIC_SUPABASE_URL:void 0/)
assert.doesNotMatch(source, /(?:sb_secret_|sb_publishable_)[a-zA-Z0-9_-]{10,}/)
for (const file of ['_expo','assets','favicon.ico']) {
  await cp(join(app,file),join(dest,file),{recursive:true})
}
await cp(join(here,'assets'),join(dest,'media'),{recursive:true})
await cp(join(here,'../Licenses'),join(dest,'licenses'),{recursive:true})
const deck = (await read('../StageWeb/index.html')).match(/<main[\s\S]+?<\/main>/)[0]
  .replaceAll(/media\/([a-z]+)\.(png|jpg)/g, 'media/$1.webp')
assert.equal((deck.match(/<section/g)||[]).length,9)
const style = (await read('../StageWeb/stage.css')).replace(':root{',':host{')
const template = await read('ui/index.html')
const html = template.replace('<!-- DECK -->', '<style>'+style+'\n'+await read('ui/slides.css')+'</style>\n'+deck)
await emit('index.html',html)
for (const name of ['app.js','screen.css','mark.svg','bridge.js']) await cp(join(here,'ui',name),join(dest,name))

// Keep Expo Router on its root chat route while the outer document owns the presentation.
const runtime = (await read('../RehearsalWeb/index.html')).replace(/<!--[\s\S]*?-->/g, '')
  .replace('<head>', '<head>\n    <meta http-equiv="Content-Security-Policy" content="connect-src \'self\' blob: data:; object-src \'none\'; form-action \'none\'; worker-src \'none\'">\n    <script src="/bridge.js"></script>')
await emit('runtime.html', runtime)
const out = new Set(await readdir(dest,{recursive:true}))
for (const m of (html + runtime).matchAll(/(?:href|src)="\/?([^"\s]+)"/g)) {
  if (!m[1].startsWith('#')) assert.ok(out.has(m[1]), 'Missing file '+m[1])
}
assert.ok(!out.has('sw.js') && !out.has('_headers'))
assert.ok(!html.includes('<!-- DECK -->'))
console.log('Olvar Stage · 9 scenes · fixture browser · ' + dest)
