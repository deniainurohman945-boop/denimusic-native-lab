(function(){'use strict';
const $=id=>document.getElementById(id),a=$('demo'),state=$('state'),events=$('events'),loop=$('loop');
let title='Deni Lab · Ambient Test',blob=null,hidden=null;
const fmt=t=>Number.isFinite(t)?`${Math.floor(t/60)}:${String(Math.floor(t%60)).padStart(2,'0')}`:'--';
$('support').textContent=`Mode: ${(navigator.standalone||matchMedia('(display-mode: standalone)').matches)?'Home Screen':'Browser'} · Media Session: ${'mediaSession' in navigator?'tersedia':'tidak tersedia'} · Audio Session: ${'audioSession' in navigator?'tersedia':'tidak tersedia'}`;
function setMetadata(){if(!navigator.mediaSession||!window.MediaMetadata)return;try{navigator.mediaSession.metadata=new MediaMetadata({title,artist:'Deni Music iOS Lab',artwork:[{src:new URL('icons/icon-512.png',location.href).href,sizes:'512x512',type:'image/png'}]})}catch{}}
function sync(){state.textContent=a.error?'Format audio tidak didukung atau gagal dimuat':`${a.ended?'Selesai':a.paused?'Dijeda':'Sedang diputar'} · ${fmt(a.currentTime)} / ${fmt(a.duration)}`;$('start').textContent=a.paused?'Putar audio':'Jeda audio';try{if(navigator.mediaSession){navigator.mediaSession.playbackState=a.paused?'paused':'playing';if(Number.isFinite(a.duration)&&a.duration>0)navigator.mediaSession.setPositionState({duration:a.duration,position:Math.max(0,Math.min(a.currentTime,a.duration)),playbackRate:a.playbackRate});}}catch{}}
async function play(){try{$('session').textContent='Audio Session: '+window.DeniIOSAudio.configure();setMetadata();if(a.ended)a.currentTime=0;await a.play();}catch(e){state.textContent='Gagal memutar: '+e.message}}
function seek(t){if(Number.isFinite(a.duration))a.currentTime=Math.max(0,Math.min(a.duration,t))}
if(navigator.mediaSession){for(const [action,fn] of [['play',play],['pause',()=>a.pause()],['stop',()=>{a.pause();seek(0)}],['seekbackward',d=>seek(a.currentTime-(d.seekOffset||15))],['seekforward',d=>seek(a.currentTime+(d.seekOffset||15))],['seekto',d=>seek(d.seekTime)]]){try{navigator.mediaSession.setActionHandler(action,fn)}catch{}}}
for(const event of ['play','pause','ended','loadedmetadata','timeupdate','error'])a.addEventListener(event,sync);
a.addEventListener('play',()=>{$('session').textContent='Audio Session: '+window.DeniIOSAudio.configure();setMetadata()});
$('start').onclick=()=>a.paused?play():a.pause();
loop.onclick=()=>{a.loop=!a.loop;loop.textContent=`Repeat: ${a.loop?'ON':'OFF'}`;loop.setAttribute('aria-pressed',String(a.loop));};
function replace(src,name,nextBlob=null){a.pause();a.src=src;a.load();if(blob)URL.revokeObjectURL(blob);blob=nextBlob;title=name;$('title').textContent=name;hidden=null;events.textContent='Sumber diubah. Mulai pengujian baru.';setMetadata();sync();}
$('file').onchange=e=>{const file=e.target.files[0];if(!file)return;const url=URL.createObjectURL(file);replace(url,file.name,url);};
$('reset').onclick=()=>{$('file').value='';replace('deni-test.mp3','Deni Lab · Ambient Test');};
document.addEventListener('visibilitychange',()=>{if(document.hidden){hidden={at:Date.now(),pos:a.currentTime,playing:!a.paused,loop:a.loop};}else if(hidden){const elapsed=Math.round((Date.now()-hidden.at)/1000),delta=a.currentTime-hidden.pos;events.textContent=`Background ${elapsed} dtk · posisi ${fmt(hidden.pos)} → ${fmt(a.currentTime)} · perubahan ${Math.round(delta)} dtk · sebelum ${hidden.playing?'play':'pause'}, sesudah ${a.paused?'pause':'play'}${hidden.loop?' · repeat aktif, posisi dapat kembali ke awal':''}.`;hidden=null;sync();}});
setMetadata();sync();
})();
