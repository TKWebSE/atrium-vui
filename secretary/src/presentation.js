// The same room page serves the full app, visual wallpaper and compact desktop projection.
// Unknown query values always fall back to the existing app.
export function presentationMode(search="") {
  const mode=new URLSearchParams(search).get("mode");
  return mode==="wallpaper"||mode==="overlay" ? mode : "room";
}
export function createPresentationLifecycle(onChange) {
  let paused=false, hidden=false;
  const self={
    get active(){return !paused&&!hidden;},
    get manuallyPaused(){return paused;},
    refresh(){onChange(self.active);},
    setPaused(value){if(paused!==Boolean(value)){paused=Boolean(value);self.refresh();}},
    setHidden(value){if(hidden!==Boolean(value)){hidden=Boolean(value);self.refresh();}},
  };
  return self;
}
