const {app,BrowserWindow,Menu,Tray,screen,nativeImage,protocol,net,session}=require("electron");
const path=require("node:path");
const fs=require("node:fs");
const {pathToFileURL}=require("node:url");
const {resolveAsset}=require("./paths.cjs");
const dist=path.resolve(__dirname,"../dist");
protocol.registerSchemesAsPrivileged([{scheme:"atrium",privileges:{standard:true,secure:true,supportFetchAPI:true}}]);
let win,tray,paused=false,left=false,quitting=false;
function sendPause(){if(win&&!win.isDestroyed())win.webContents.send("atrium:pause",paused||!win.isVisible());}
function place(){
  if(!win||win.isDestroyed())return;
  const a=screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea;
  const width=Math.min(320,a.width),height=Math.min(270,a.height);
  const x=left?a.x+8:a.x+a.width-width-8;
  win.setBounds({x:Math.max(a.x,x),y:Math.max(a.y,a.y+a.height-height-8),width,height});
}
function updateMenu(){
  tray.setContextMenu(Menu.buildFromTemplate([
    {label:"ATRIUM VUI · 試作",enabled:false},
    {label:"表示",click:()=>{place();win.showInactive();sendPause();}},
    {label:"隠す",click:()=>{win.hide();sendPause();}},
    {label:"演出を停止",type:"checkbox",checked:paused,click:item=>{paused=item.checked;sendPause();updateMenu();}},
    {label:"左下に配置",type:"checkbox",checked:left,click:item=>{left=item.checked;place();updateMenu();}},
    {label:"終了",click:()=>{quitting=true;app.quit();}}
  ]));
}
const ready=async()=>{
  if(!fs.existsSync(path.join(dist,"index.html")))throw new Error("先に secretary で npm run build を実行してください。");
  // Isolated in-memory session; deny camera, microphone and all requested permissions.
  const ses=session.fromPartition("atrium-overlay");
  ses.setPermissionCheckHandler(()=>false);
  ses.setPermissionRequestHandler((_wc,_permission,callback)=>callback(false));
  ses.webRequest.onBeforeRequest({urls:["http://*/*","https://*/*"]},(_details,callback)=>callback({cancel:true}));
  win=new BrowserWindow({show:false,width:320,height:270,transparent:true,backgroundColor:"#00000000",frame:false,alwaysOnTop:true,skipTaskbar:true,resizable:false,focusable:false,
    webPreferences:{session:ses,preload:path.join(__dirname,"preload.cjs"),sandbox:true,contextIsolation:true,nodeIntegration:false,webSecurity:true,backgroundThrottling:true}});
  win.setIgnoreMouseEvents(true);
  win.webContents.setWindowOpenHandler(()=>({action:"deny"}));
  win.webContents.on("will-navigate",e=>e.preventDefault());
  win.webContents.on("did-finish-load",()=>sendPause());
  win.on("close",e=>{if(!quitting){e.preventDefault();win.hide();sendPause();}});
  // Use a local original icon; no external assets or account credentials.
  tray=new Tray(nativeImage.createFromPath(path.join(__dirname,"tray.png")));
  tray.setToolTip("ATRIUM VUI（試作／マイクOFF）");
  updateMenu();
  tray.on("double-click",()=>{if(win.isVisible())win.hide();else{place();win.showInactive();}sendPause();});
  screen.on("display-metrics-changed",()=>place());
  screen.on("display-removed",()=>place());
  app.on("before-quit",()=>{quitting=true;});
  // Custom protocol handlers are session-specific.
  ses.protocol.handle("atrium",request=>{
    const file=resolveAsset(dist,request.url);
    if(!file||!fs.existsSync(file))return new Response("Not found",{status:404});
    return net.fetch(pathToFileURL(file).href);
  });
  await win.loadURL("atrium://local/index.html?mode=overlay&host=desktop");
  place();win.showInactive();sendPause();
};
if(!app.requestSingleInstanceLock())app.quit();
else app.whenReady().then(ready).catch(err=>{console.error(err.message);quitting=true;app.exit(1);});
