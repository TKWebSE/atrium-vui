export const SAMPLE = {
events:[{time:"09:00",title:"朝の予定を確認"},{time:"13:00",title:"制作・練習時間"},{time:"21:30",title:"夜のお知らせ"}],
tasks:[{agent:"GPT",title:"キャラクターデザイン案",status:"待機中"},{agent:"Codex",title:"アプリの実装とテスト",status:"進行中"},{agent:"Claude",title:"原稿の見直し",status:"要確認"}]
};
export function validateData(value){
 if(!value||typeof value!=="object"||!Array.isArray(value.events)||!Array.isArray(value.tasks))throw Error("events と tasks の配列が必要です");
 if(value.events.length>100||value.tasks.length>100)throw Error("各100件まで");
 const str=(v,max)=>{if(typeof v!=="string"||!v.trim()||v.length>max)throw Error("文字列の形式が正しくありません");return v.trim()};
 return {events:value.events.map(x=>({time:str(x?.time,30),title:str(x?.title,180)})),tasks:value.tasks.map(x=>({agent:str(x?.agent,40),title:str(x?.title,180),status:str(x?.status,40)}))};
}
export function briefing(data){const events=data.events.slice(0,5).map(x=>x.time+"、"+x.title).join("。");const tasks=data.tasks.slice(0,5).map(x=>x.agent+"、"+x.title+"、"+x.status).join("。");return [events?"今日の予定です。"+events:"今日の予定はありません。",tasks?"AIの作業状況です。"+tasks:"AIのタスクはありません。"].join("。")}
export function timeKey(date){return date.getFullYear()+"-"+(date.getMonth()+1)+"-"+date.getDate()+"@"+String(date.getHours()).padStart(2,"0")+":"+String(date.getMinutes()).padStart(2,"0")}

export const SCENES = Object.freeze({idle:{title:"おかえりなさい。",label:"待機",detail:"今日のこと、ここにまとめますね。",animation:"Idle"},mail:{title:"メールを確認中",label:"メール",detail:"手紙を読む演出。実メールは未接続。",animation:"ReadMail"},tasks:{title:"タスクを整理中",label:"Notion",detail:"作業内容・進捗を表示する演出。",animation:"Work"},briefing:{title:"今日のお知らせ",label:"予定通知",detail:"こちらを向いて報告する演出。",animation:"Talk"}});
export function sceneFor(key){if(!Object.prototype.hasOwnProperty.call(SCENES,key))throw Error("未対応のシーン");return SCENES[key]}
