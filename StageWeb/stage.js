'use strict';
const scenes = Array.from(document.querySelectorAll('section'));
const host = window.webkit?.messageHandlers?.deck;
let current = 0;
function showScene(i) {
  if (!Number.isInteger(i) || i < 0 || i >= scenes.length) return;
  current = i;
  scenes.forEach((s, n) => {
    s.classList.toggle('active', n === i);
    s.setAttribute('aria-hidden', n === i ? 'false' : 'true');
  });
}
showScene(0);
if (host) {
  document.addEventListener('click', () => host.postMessage('next'));
  Promise.allSettled(Array.from(document.images, im => im.decode())).then(() => host.postMessage('ready'));
} else {
  // Browser-only review of the introduction and closing typography.
  // The real web browser and Metal views are mounted by the macOS application.
  const review = scenes.flatMap((s,i)=> s.dataset.view ? [] : [i]);
  function step(direction){
    const index = review.indexOf(current) + direction;
    if(review[index] !== undefined) showScene(review[index]);
  }
  document.addEventListener('click',()=>step(1));
  document.addEventListener('keydown',e=>{
    if(e.repeat)return;
    if(['ArrowRight','PageDown',' ','Enter'].includes(e.key))step(1);
    if(['ArrowLeft','PageUp','Backspace'].includes(e.key))step(-1);
    if(e.key==='Home')showScene(0);
    if(e.key==='End')showScene(8);
    if(e.key.toLowerCase()==='f') document.fullscreenElement? document.exitFullscreen():document.documentElement.requestFullscreen();
  });
}
