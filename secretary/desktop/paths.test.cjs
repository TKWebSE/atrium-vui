const {test}=require("node:test");
const assert=require("node:assert/strict");
const path=require("node:path");
const {resolveAsset}=require("./paths.cjs");
test("overlay protocol serves only bundled entries and static assets",()=>{
  const root=path.resolve("dist");
  assert.equal(resolveAsset(root,"atrium://local/index.html?mode=overlay"),path.join(root,"index.html"));
  assert.equal(resolveAsset(root,"atrium://local/assets/room-abc.js"),path.join(root,"assets","room-abc.js"));
  for(const u of ["https://local/index.html","atrium://evil/index.html","atrium://local/debug.html","atrium://local/assets/%2fetc%2fpasswd","atrium://local/%2e%2e/package.json","atrium://local/assets/a.exe"])assert.equal(resolveAsset(root,u),null,u);
});
