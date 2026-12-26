import test from "node:test";import assert from "node:assert/strict";import {SAMPLE,validateData,briefing,timeKey} from "../src/data.js";
test("sample schema",()=>assert.deepEqual(validateData(SAMPLE),SAMPLE));
test("invalid schema rejected",()=>{for(const x of [null,{events:[],tasks:null},{events:[{}],tasks:[]},{events:Array(101).fill({time:"9",title:"a"}),tasks:[]}])assert.throws(()=>validateData(x))});
test("briefing includes all expected categories",()=>{assert.match(briefing(SAMPLE),/今日の予定/);assert.match(briefing(SAMPLE),/AIの作業状況/);assert.match(briefing({events:[],tasks:[]}),/予定はありません/)});
test("deduplication key minute",()=>assert.equal(timeKey(new Date(2026,11,26,9,10,1)),timeKey(new Date(2026,11,26,9,10,59))));
import {sceneFor} from "../src/data.js";
test("scene actions allowlisted, no arbitrary script",()=>{assert.equal(sceneFor("mail").animation,"ReadMail");assert.throws(()=>sceneFor("constructor"));assert.throws(()=>sceneFor("script"))});
