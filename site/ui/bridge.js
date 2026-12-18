'use strict'
// The packaged web app expects the chat route to be "/". This affects this frame only.
if (window.parent === window) location.replace('/?demo=web')
else {
  history.replaceState(null, '', '/')
  const signal = (action, details = {}) =>
    parent.postMessage({ type: 'olvar.stage', action, ...details }, location.origin)
  document.addEventListener('keydown', event => {
    const { key, ctrlKey, metaKey, shiftKey, repeat } = event
    const editing = event.target.matches('input, textarea, select, [contenteditable="true"]')
    const jump = key === 'Enter' && (ctrlKey || metaKey)
    const turn = ['PageUp', 'PageDown'].includes(key)
    if (key === 'Escape' || jump || (!editing && (turn || key === '?'))) {
      event.preventDefault()
      event.stopPropagation()
      if (!repeat) signal('key', { key, ctrlKey, metaKey, shiftKey })
    }
  }, true)
  document.addEventListener('pointermove', event => {
    if (event.clientY < 9 && event.pointerType === 'mouse') signal('edge')
  }, {passive:true})
  document.addEventListener('DOMContentLoaded', () => {
    const root = document.getElementById('root')
    const observer = new MutationObserver(() => {
      if (root.innerText.includes('Sparks') || root.querySelector('textarea')) {
        observer.disconnect()
        signal('ready')
      }
    })
    observer.observe(root, {subtree:true, childList:true, characterData:true})
  })
}
