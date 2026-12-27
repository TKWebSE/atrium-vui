import {test} from "node:test";
import assert from "node:assert/strict";
import {presentationMode, createPresentationLifecycle} from "../src/presentation.js";
test("full screen room stays default, projection modes are explicit",()=>{
  assert.equal(presentationMode(),"room");
  assert.equal(presentationMode("?mode=wallpaper"),"wallpaper");
  assert.equal(presentationMode("?mode=overlay&host=desktop"),"overlay");
  assert.equal(presentationMode("?mode=unknown"),"room");
});
test("hidden view pauses separately from explicit user pause",()=>{
  const states=[];const l=createPresentationLifecycle(v=>states.push(v));
  l.refresh();l.setHidden(true);l.setPaused(true);l.setHidden(false);
  assert.equal(l.active,false);
  assert.equal(l.manuallyPaused,true);
  l.setPaused(false);assert.equal(l.active,true);
  assert.deepEqual(states,[true,false,false,false,true]);
});
