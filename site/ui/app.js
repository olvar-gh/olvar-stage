'use strict'
const $ = sel => document.querySelector(sel)
const deck = $('#deck')
const root = deck.attachShadow({mode:'open'})
root.append($('#slides-template').content.cloneNode(true))
const scenes = Array.from(root.querySelectorAll('section'))
const web = scenes.findIndex(s => s.dataset.view === 'web')
const phone = scenes.findIndex(s => s.dataset.view === 'ios')
const qa = scenes.length - 1
const curtain = $('#demo')
const viewport = $('#viewport')
const nav = $('#tools')
const help = $('#instructions')
const action = name => document.querySelector('[data-action="'+name+'"]')
let mode = 'home'
let scene = 0
let frame
let menuTimer, timeout, touch, previousFocus
let ready = false

function resize() {
  if (curtain.hidden) return
  const compact = scene === phone
  const {clientWidth:w,clientHeight:h} = curtain
  viewport.classList.toggle('mobile',compact)
  if (!compact && w >= 520) {
    viewport.removeAttribute('style')
    return
  }
  const narrow = w < 520
  const inset = narrow ? 0 : (mode === 'demo' ? 24 : 10)
  const width = compact ? (narrow ? w : 402) : 820
  const height = compact ? (narrow ? h : 874) : Math.min(1050,Math.round(h*width/w))
  const scale = Math.max(.1,Math.min((w-2*inset)/width, (h-2*inset)/height))
  Object.assign(viewport.style, {
    position:'absolute',left:'50%',top:'50%',width:width+'px',height:height+'px',
    transform:'translate(-50%,-50%) scale('+scale+')',
    borderRadius:narrow?'0':'42px',boxShadow:narrow?'none':''
  })
}
new ResizeObserver(resize).observe(curtain)

function launch(fresh = false) {
  if (frame && !fresh) return
  clearTimeout(timeout)
  ready = false
  $('#busy').hidden = false
  $('#failed').hidden = true
  viewport.classList.add('loading')
  frame = document.createElement('iframe')
  frame.title = 'Olvar · 스파크스와 대화하기'
  frame.src = 'runtime.html'
  frame.allow = 'camera \'none\'; microphone \'none\'; geolocation \'none\''
  viewport.replaceChildren(frame)
  timeout = setTimeout(() => {
    if (ready) return
    $('#busy').hidden = true
    $('#failed').hidden = false
  }, 18000)
}
window.addEventListener('message', event => {
  if (event.origin !== location.origin || event.source !== frame?.contentWindow || event.data?.type !== 'olvar.stage') return
  switch (event.data.action) {
    case 'ready':
      ready = true
      clearTimeout(timeout)
      viewport.classList.remove('loading')
      $('#busy').hidden = $('#failed').hidden = true
      break
    case 'edge': showMenu(); break
    case 'key': handleKey(event.data); break
  }
})

function hideMenu() {
  document.body.classList.remove('reveal')
  clearTimeout(menuTimer)
  nav.inert = mode === 'talk'
}
function showMenu() {
  if (mode !== 'talk' || help.open) return
  clearTimeout(menuTimer)
  nav.inert = false
  document.body.classList.add('reveal')
  menuTimer = setTimeout(hideMenu, 3800)
}
nav.addEventListener('pointermove',showMenu)
nav.addEventListener('focusin',showMenu)
$('#edge').addEventListener('focus',() => {
  showMenu()
  if (mode === 'talk') action('home').focus()
})
window.addEventListener('pointermove', e => {
  if (e.clientY <= 9 && e.pointerType === 'mouse') showMenu()
})
function update(target, n = 0) {
  if (help.open) help.close()
  const wasHome = mode === 'home'
  mode = target
  scene = Math.max(0, Math.min(qa, n))
  hideMenu()
  const live = mode !== 'home' && (scene === web || scene === phone)
  document.body.dataset.mode = mode
  document.body.dataset.live = live ? 'yes':'no'
  $('#home').hidden = mode !== 'home'
  action('home').tabIndex = mode === 'home' ? -1 : 0
  $('#edge').hidden = mode !== 'talk'
  curtain.hidden = !live
  deck.hidden = live || mode !== 'talk'
  for (const [i, slide] of scenes.entries()) {
    slide.classList.toggle('active', i === scene)
    slide.setAttribute('aria-hidden', String(i !== scene))
  }
  action('web').setAttribute('aria-pressed', String(scene === web))
  action('mobile').setAttribute('aria-pressed', String(scene === phone))
  $('#prev').disabled = scene === 0
  $('#place').textContent = (scene+1)+' / '+scenes.length
  $('#next').textContent = scene === qa ? '마치기' : '다음'
  $('#announcement').textContent = ''
  if (live) {
    resize()
    launch()
    $('#announcement').textContent = scene === web ? '웹 데모' : '모바일 데모'
    if (mode === 'talk') frame.focus({preventScroll:true})
  } else if (mode === 'talk') {
    deck.focus({preventScroll:true})
  } else if (!wasHome) {
    action('demo').focus({preventScroll:true})
  }
  const url = new URL(location.href)
  for (const key of ['demo','show']) url.searchParams.delete(key)
  if (mode === 'talk') url.searchParams.set('show', String(scene + 1))
  if (mode === 'demo') url.searchParams.set('demo', scene === phone ? 'mobile' : 'web')
  history.replaceState(null, '', url)
}
function step(by) {
  if (mode === 'talk') {
    if (scene === qa && by === 1) update('home')
    else update('talk', scene + by)
  } else if (mode === 'demo') {
    if (scene === phone && by > 0) update('home')
    else update('demo',by > 0 ? phone : web)
  }
}
function fullscreenElement() { return document.fullscreenElement || document.webkitFullscreenElement }
function fullscreenUI() {
  const button = action('full')
  button.hidden = !(document.fullscreenEnabled || document.webkitFullscreenEnabled)
  button.title = fullscreenElement() ? '전체 화면 종료' : '전체 화면'
  button.setAttribute('aria-label',button.title)
  button.querySelector('use').setAttribute('href', fullscreenElement() ? '#shrink' : '#full')
  resize()
}
async function toggleFull() {
  const element = document.documentElement
  try {
    if (fullscreenElement()) await (document.exitFullscreen || document.webkitExitFullscreen).call(document)
    else await (element.requestFullscreen || element.webkitRequestFullscreen).call(element)
  } catch {
    action('full').hidden = true
  }
}
document.addEventListener('fullscreenchange',fullscreenUI)
document.addEventListener('webkitfullscreenchange',fullscreenUI)

function helpToggle() {
  if (help.open) { help.close(); return }
  previousFocus = document.activeElement
  help.showModal()
  help.scrollTop = 0
}
help.addEventListener('close', () => {
  if (previousFocus && previousFocus.isConnected) previousFocus.focus({preventScroll:true})
})
help.addEventListener('click',e => {
  if (e.target !== help) return
  const box = help.getBoundingClientRect()
  if (e.clientX<box.left || e.clientX>box.right || e.clientY<box.top || e.clientY>box.bottom) help.close()
})
document.addEventListener('click', e => {
  const control = e.target.closest('[data-action]')
  if (!control) return
  switch (control.dataset.action) {
    case 'demo': update('demo',innerWidth < 620 ? phone : web);break
    case 'home': update('home');break
    case 'show': update('talk');break
    case 'web': update('demo',web);break
    case 'mobile': update('demo',phone);break
    case 'previous': step(-1);break
    case 'next': step(1);break
    case 'menu': showMenu();break
    case 'reset': launch(true);hideMenu();break
    case 'help': helpToggle();break
    case 'dismiss': help.close();break
    case 'full': toggleFull();break
  }
})
let swiped = false
deck.addEventListener('pointerdown', e => {
  swiped=false
  if (e.pointerType !== 'mouse') touch = [e.clientX,e.clientY]
})
deck.addEventListener('pointerup', e => {
  if (!touch) return
  const [x,y] = touch
  touch=null
  if (Math.abs(x-e.clientX) > 55 && Math.abs(y-e.clientY) < 70) {
    swiped=true
    step(x>e.clientX ? 1 : -1)
  }
})
deck.addEventListener('pointercancel',()=>{touch=null})
deck.addEventListener('click', () => {
  if (swiped || mode !== 'talk') return
  if (document.body.classList.contains('reveal')) hideMenu()
  else step(1)
})
function handleKey(e) {
  if (help.open) return
  if (e.repeat || e.isComposing) return
  const key = e.key
  const shortcut = e.metaKey || e.ctrlKey
  let run
  if (key === '?') run = helpToggle
  else if (key === 'Escape' && mode !== 'home') run = () => update('home')
  else if (key === 'Enter' && shortcut && mode !== 'home') run = () => step(e.shiftKey?-1:1)
  else if (shortcut || e.altKey) return
  else if (key === 'PageDown' && mode !== 'home') run = () => step(1)
  else if (key === 'PageUp' && mode !== 'home') run = () => step(-1)
  else if (mode === 'talk') {
    if (e.target?.closest?.('button') && ['Enter',' '].includes(key)) return
    if (['ArrowRight','ArrowDown','Enter',' '].includes(key)) run = () => step(1)
    else if (['ArrowLeft','ArrowUp','Backspace'].includes(key)) run = () => step(-1)
    else if (key === 'Home') run = () => update('talk')
    else if (key === 'End') run = () => update('talk',qa)
    else if (key === 'm') run = showMenu
  }
  if (run) {
    e.preventDefault?.()
    run()
  }
}
document.addEventListener('keydown', handleKey)
fullscreenUI()
const query = new URLSearchParams(location.search)
if (query.has('demo')) update('demo',query.get('demo')==='mobile'?phone:web)
else if (query.has('show')) update('talk', (Number.parseInt(query.get('show'),10)||1)-1)
else update('home')
