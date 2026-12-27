const path=require("node:path");
function resolveAsset(root, href) {
  let url;try{url=new URL(href);}catch{return null;}
  if(url.protocol!=="atrium:"||url.hostname!=="local"||url.port||url.username||url.password)return null;
  const requested=url.pathname;
  if(requested==="/"||requested==="/index.html")return path.join(root,"index.html");
  // Vite hashes assets. Restrict the native wrapper to the room entry and packaged bundles.
  if(!/^\/assets\/[A-Za-z0-9_-]+\.(?:js|css|png|svg|webp|woff2)$/.test(requested))return null;
  return path.join(root,requested.slice(1));
}
module.exports={resolveAsset};
