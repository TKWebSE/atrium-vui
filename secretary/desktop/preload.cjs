const {contextBridge,ipcRenderer}=require("electron");
// There are no commands from the renderer to the operating system.
contextBridge.exposeInMainWorld("atriumDesktop",Object.freeze({
  onPause(callback){
    if(typeof callback!=="function")return;
    ipcRenderer.on("atrium:pause",(_event,value)=>callback(value===true));
  }
}));
