import "./room.css";
import {presentationMode, createPresentationLifecycle} from "./presentation.js";
import {createMockNotion, createMockVoicevox, acknowledgements} from "./room-adapters.js";
const $=id=>document.getElementById(id);
let busy=false, moved=false, localUrl=null, generation=0, mockMic=false, clockTimer=null;
const mode=presentationMode(location.search);
document.documentElement.dataset.presentation=mode;
const passive=mode!=="room";
const nativeHost=new URLSearchParams(location.search).get("host")==="desktop";
const passiveMemo=$("passiveMemo"), toggle=$("presentationToggle");
passiveMemo.hidden=mode!=="wallpaper";
toggle.hidden=!passive||nativeHost;
const reduced=()=>matchMedia("(prefers-reduced-motion: reduce)").matches;
const sleep=ms=>new Promise(r=>setTimeout(r,reduced()?Math.min(ms,50):ms));
const notion=createMockNotion();
function clock(){const d=new Date();$("roomClock").textContent=d.toLocaleTimeString("ja-JP",{hour12:false,hour:"2-digit",minute:"2-digit"});$("roomDate").textContent=d.toLocaleDateString("ja-JP",{month:"long",day:"numeric",weekday:"short"})}
function say(text,state="ほしぐが"){$("roomSpeech").textContent=text;$("speakerState").textContent=state}
function state(value){$("actorState").textContent=value;$("actor").dataset.state=value;}
const voice=createMockVoicevox((text,kind)=>{say(text,"模擬相づち · "+kind);state(kind)});
const acks=acknowledgements((text,kind)=>{if($("aizuchi").checked&&busy)void voice.speak(text,kind)});
const center=id=>{const b=$(id).getBoundingClientRect();return {x:b.left+b.width/2,y:b.top+b.height/2}};
function setHand(x,y){const a=$("actor").getBoundingClientRect(), sx=a.left+a.width*.64, sy=a.top+a.height*.62;const elbowX=sx+(x-sx)*.45, elbowY=sy+(y-sy)*.45+25;$("reachArm").setAttribute("d",`M ${sx} ${sy} Q ${elbowX} ${elbowY} ${x} ${y}`);$("reachHand").setAttribute("cx",x);$("reachHand").setAttribute("cy",y);}
function hideHand(){$("reachOverlay").classList.remove("active");$("gesture").classList.remove("active");$("actor").classList.remove("reaching");}
async function moveHand(from,to,ms,run){if(reduced()){if(run===generation)setHand(to.x,to.y);return;}
  await new Promise(resolve=>{let start;const frame=now=>{if(run!==generation){resolve();return;}start??=now;const t=Math.min(1,(now-start)/ms),v=t*t*(3-2*t);setHand(from.x+(to.x-from.x)*v,from.y+(to.y-from.y)*v);if(t<1)requestAnimationFrame(frame);else resolve();};requestAnimationFrame(frame)});
}
async function point(id,run,hold=false){state("操作中");$("actor").classList.add("reaching");const a=$("actor").getBoundingClientRect();const from={x:a.left+a.width*.64,y:a.top+a.height*.62};$("reachOverlay").classList.add("active");setHand(from.x,from.y);await moveHand(from,center(id),380,run);if(run!==generation)return;const target=center(id);const g=$("gesture");g.style.left=target.x-20+"px";g.style.top=target.y-20+"px";g.classList.add("active");await sleep(220);if(run===generation&&!hold)hideHand();}
async function openNotion(run){await point("notionObject",run);if(run!==generation)return;const board=await notion.board();if(run!==generation)return;$("todayMemo").hidden=true;$("sceneBoard").hidden=false;say(board.source==="mock"?"こちらが作業進行表です。どれを進めましょう？":"未接続");}
async function moveTask(run){if($("sceneBoard").hidden)await openNotion(run);if(run!==generation)return;if(moved){say("設計タスクは進行中のサンプル状態です。");return;}await point("taskCard",run,true);if(run!==generation)return;
  // Animate a temporary visual card, but only change its canonical local state after adapter success.
  const card=$("taskCard"),from=card.getBoundingClientRect(),lane=$("doingCol").getBoundingClientRect();
  const to={x:lane.left+lane.width/2,y:lane.top+from.height/2+32};
  const ghost=card.cloneNode(true);ghost.removeAttribute("id");ghost.setAttribute("aria-hidden","true");ghost.tabIndex=-1;ghost.classList.add("carried-card");Object.assign(ghost.style,{left:from.left+"px",top:from.top+"px",width:from.width+"px",height:from.height+"px"});document.body.append(ghost);card.classList.add("carried-source");$("gesture").classList.remove("active");
  const animation=!reduced()&&ghost.animate?.([{transform:"translate(0,0)"},{transform:`translate(${to.x-from.left-from.width/2}px,${to.y-from.top-from.height/2}px)`}],{duration:620,fill:"forwards",easing:"ease-in-out"});
  try{await moveHand(center("taskCard"),to,620,run);if(run!==generation)return;const result=await notion.move();if(run!==generation||result.source!=="mock"||result.status!=="進行中")return;$("doingCol").append(card);moved=true;card.querySelector("small").textContent="進行中・今日の予定（模擬）";$("todayMemo").hidden=false;$("memoText").textContent="✓ キャラクターの設計";say("進行中へ移して、今日の予定にも加える演出です。実データは変更していません。");}
  finally{animation?.cancel();ghost.remove();card.classList.remove("carried-source");if(run===generation)hideHand();}
}
async function act(action){if(passive||!lifecycle.active||busy||!["notion","move","mail","today"].includes(action))return;busy=true;const run=++generation;state("確認中");if($("aizuchi").checked)acks.start();try{if($("mockDelay").checked)await sleep(6000);else await sleep(380);if(run!==generation)return;acks.cancel();voice.cancel();if(action==="notion")await openNotion(run);else if(action==="move")await moveTask(run);else {await point(action==="mail"?"mailObject":"calendarObject",run);if(run!==generation)return;$("sceneBoard").hidden=true;$("todayMemo").hidden=action==="mail";if(action==="mail")say("メールの演出を表示しました。実メールは未接続です。");else{$("memoText").textContent=moved?"✓ キャラクターの設計":"今日の予定のサンプル。";say("今日の予定はこちらです。");}}}
catch{if(run===generation)say("模擬操作に失敗しました。再度お試しください。");}finally{if(run===generation){acks.cancel();voice.cancel();hideHand();busy=false;state(mockMic?"模擬受付中":"待機中");}}}
function cancel(){generation++;acks.cancel();voice.cancel();hideHand();busy=false;document.querySelectorAll(".carried-card").forEach(n=>n.remove());$("taskCard").classList.remove("carried-source");state(mockMic?"模擬受付中":"待機中");say("演出を中止しました。実データへの変更はありません。");}
document.querySelectorAll("[data-action]").forEach(b=>b.addEventListener("click",()=>act(b.dataset.action)));
$("taskCard").onclick=()=>act("move");$("closeBoard").onclick=()=>{if(!busy){$("sceneBoard").hidden=true;say("作業部屋へ戻りました。")}};$("runDemo").onclick=()=>{$("runDemo").closest("details").open=false;act($("utterance").value)};
$("mic").onclick=()=>{if(passive||!lifecycle.active)return;mockMic=!mockMic;$("mic").setAttribute("aria-pressed",String(mockMic));$("mic").textContent=mockMic?"🎙 模擬マイクON":"🎙 模擬マイクOFF";$("micState").textContent=mockMic?"模擬受付：ON · 録音なし":"音声認識：未接続";if(!mockMic)cancel();else if(!busy)state("模擬受付中");say(mockMic?"模擬マイクをONにしました。音声認識は未接続で、録音は開始しません。設定のテスト発話で確認できます。":"模擬マイクOFF。録音は開始しません。");};
$("mute").onchange=e=>{voice.setMuted(e.target.checked);if(e.target.checked)acks.cancel();};$("aizuchi").onchange=e=>{if(!e.target.checked){acks.cancel();voice.cancel();}};$("cancel").onclick=()=>{cancel();$("cancel").closest("details").open=false;};
$("localActor").onchange=e=>{const f=e.target.files[0];if(!f)return;if(f.size>20*1024*1024||!["image/png","image/jpeg","image/webp"].includes(f.type)){say("対応する画像はPNG・JPEG・WebP（20MBまで）です。");return;}if(localUrl)URL.revokeObjectURL(localUrl);localUrl=URL.createObjectURL(f);$("actorImage").src=localUrl;$("actorImage").hidden=false;$("actorPlaceholder").hidden=true;$("localActor").closest("details").open=false;say("仮の立ち絵を設定しました。");};
function stopClock(){if(clockTimer!==null)clearInterval(clockTimer);clockTimer=null;}
function disableMockMic(){mockMic=false;$("mic").setAttribute("aria-pressed","false");$("mic").textContent="🎙 模擬マイクOFF";$("micState").textContent="音声認識：未接続";}
const lifecycle=createPresentationLifecycle(active=>{
  document.documentElement.dataset.paused=String(!active);
  toggle.textContent=lifecycle.manuallyPaused?"演出を再開":"演出を停止";
  toggle.setAttribute("aria-pressed",String(lifecycle.manuallyPaused));
  if(active){clock();stopClock();clockTimer=setInterval(clock,30000);state("待機中");}
  else{stopClock();disableMockMic();cancel();state("演出停止中");}
});
function syncVisibility(){lifecycle.setHidden(document.hidden);}
toggle.onclick=()=>lifecycle.setPaused(!lifecycle.manuallyPaused);
document.addEventListener("visibilitychange",syncVisibility);
if(window.atriumDesktop?.onPause) window.atriumDesktop.onPause(paused=>lifecycle.setPaused(paused));
window.addEventListener("pagehide",()=>{lifecycle.setHidden(true);});
window.addEventListener("pageshow",syncVisibility);
syncVisibility();lifecycle.refresh();
