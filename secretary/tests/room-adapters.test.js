import test from "node:test";
import assert from "node:assert/strict";
import {createMockNotion,createMockVoicevox,acknowledgements,ACKS} from "../src/room-adapters.js";
test("mock Notion explicitly identifies local sample, returns immutable snapshots, idempotent move",async()=>{
 const adapter=createMockNotion();const first=await adapter.board();assert.equal(first.status,"未着手");assert(Object.isFrozen(first));assert.deepEqual(await adapter.move(),{status:"進行中",source:"mock"});assert.equal((await adapter.board()).status,"進行中");assert.equal(first.status,"未着手");assert.equal((await adapter.move()).status,"進行中");assert.equal((await createMockNotion().board()).status,"未着手");
});
test("voice adapter silences muted or cancelled mock caption",async()=>{
 const captions=[];const a=createMockVoicevox((...d)=>captions.push(d));const p=a.speak("first","ack");a.cancel();assert.equal(await p,false);a.setMuted(true);assert.equal(await a.speak("muted","ack"),false);a.setMuted(false);assert.equal(await a.speak("ok","ack"),true);assert.deepEqual(captions,[["ok","ack"]]);
});
test("staged acknowledgements schedule configured delays and cancel all pending tasks",()=>{
 const calls=[],cancelled=[];const a=acknowledgements(()=>{}, {schedule:(_,ms)=>{calls.push(ms);return ms;},clear:id=>cancelled.push(id)});a.start();assert.deepEqual(calls,ACKS.map(i=>i[0]));a.cancel();assert.deepEqual(cancelled,calls);
});
