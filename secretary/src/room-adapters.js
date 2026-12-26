// Explicitly simulated adapters. No fetch, media permissions, real identifiers or credentials.
export function createMockNotion() {
  let status = "未着手";
  return {
    async board() { return Object.freeze({ title:"キャラクターの設計", status, source:"mock" }); },
    async move() { status = "進行中"; return Object.freeze({status, source:"mock"}); }
  };
}
export const ACKS = Object.freeze([
  [300, "はい、承りました。", "受け止め"],
  [1000, "確認しています。", "考え中"],
  [2500, "必要な表示を準備しますね。", "準備中"],
  [4500, "少しお待ちください。", "待機中"],
]);
export function createMockVoicevox(onCaption) {
  let muted=false, token=0;
  return {
    get muted(){return muted;},
    setMuted(value){muted=Boolean(value);token++;},
    cancel(){token++;},
    async speak(text, state){const id=++token;if(muted)return false;await Promise.resolve();if(id!==token||muted)return false;onCaption(text,state);return true;}
  };
}
export function acknowledgements(emit,{schedule=setTimeout,clear=clearTimeout}={}) {
  let pending=[];
  return {
    start(){this.cancel();pending=ACKS.map(([ms,text,state])=>schedule(()=>emit(text,state),ms));},
    cancel(){pending.forEach(clear);pending=[];}
  };
}
