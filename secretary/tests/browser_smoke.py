import argparse,json,struct,pathlib,tempfile
parser=argparse.ArgumentParser();parser.add_argument('--url',default='http://127.0.0.1:8770/');parser.add_argument('--chromium',default=None);args=parser.parse_args()
temp=tempfile.TemporaryDirectory();root=pathlib.Path(temp.name)
from playwright.sync_api import sync_playwright
p=root/"fixture.glb"
b=struct.pack("<9f3H2x2f6f",0,0,0,1,0,0,0,1,0,0,1,2,0,1,0,0,0,0,.2,0)
j={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0},"indices":1}]}],"buffers":[{"byteLength":len(b)}],"bufferViews":[{"buffer":0,"byteOffset":0,"byteLength":36,"target":34962},{"buffer":0,"byteOffset":36,"byteLength":6,"target":34963},{"buffer":0,"byteOffset":44,"byteLength":8},{"buffer":0,"byteOffset":52,"byteLength":24}],"accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[0,0,0],"max":[1,1,0]},{"bufferView":1,"componentType":5123,"count":3,"type":"SCALAR"},{"bufferView":2,"componentType":5126,"count":2,"type":"SCALAR","min":[0],"max":[1]},{"bufferView":3,"componentType":5126,"count":2,"type":"VEC3"}],"animations":[{"name":"Float","samplers":[{"input":2,"output":3}],"channels":[{"sampler":0,"target":{"node":0,"path":"translation"}}]}]}
a=json.dumps(j,separators=(",",":")).encode();a+=b" "*(-len(a)%4);p.write_bytes(struct.pack("<IIII",0x46546c67,2,12+8+len(a)+8+len(b),len(a))+struct.pack("<I",0x4e4f534a)+a+struct.pack("<II",len(b),0x004e4942)+b)
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path=args.chromium,headless=True,args=["--no-sandbox","--enable-unsafe-swiftshader","--use-angle=swiftshader","--single-process","--disable-setuid-sandbox"])
 page=browser.new_page(viewport={"width":1024,"height":768},device_scale_factor=1)
 errors=[]; requests=[];page.on("pageerror",lambda e:errors.append(str(e)));page.on("request",lambda req:requests.append(req.url))
 page.goto(args.url+"debug.html");page.get_by_text("サンプル表示").wait_for();assert page.locator("#events .item").count()==3
 page.screenshot(path=str(root/"tablet.png"),full_page=True)
 page.set_viewport_size({"width":768,"height":1024});assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
 assert page.locator("#speak").bounding_box()["height"]>=44
 page.set_viewport_size({"width":1024,"height":768})
 page.get_by_role("button",name="メール",exact=True).click();assert page.locator("#sceneTitle").inner_text()=="メールを確認中"
 page.get_by_role("button",name="Notion",exact=True).click();page.get_by_label("キャラクターデザイン案 の状態（模擬変更）").select_option("進行中");assert "Notionは変更していません" in page.locator("#boardInfo").inner_text()
 page.get_by_role("button",name="待機",exact=True).click()
 page.set_viewport_size({"width":390,"height":844});assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
 page.screenshot(path=str(root/"phone.png"),full_page=True)
 page.get_by_text("端末設定",exact=True).click();page.locator("#dataFile").set_input_files({"name":"sample.json","mimeType":"application/json","buffer":json.dumps({"events":[{"time":"10:00","title":"<script>test</script>"}],"tasks":[]}).encode()})
 page.get_by_text("手動取込",exact=True).wait_for();assert page.locator("#events").inner_text().count("<script>test</script>")==1;assert page.locator("#events script").count()==0
 page.locator("#dataFile").set_input_files({"name":"bad.json","mimeType":"application/json","buffer":b"{}"});page.get_by_text("読み込み失敗：",exact=False).wait_for();assert page.locator("#events .item").count()==1
 page.locator("#auto").click();assert not page.locator("#auto").is_checked()
 page.locator("#avatarFile").set_input_files(str(p));page.get_by_text("3Dモデル：内蔵アニメーション 1件（自動再生）",exact=True).wait_for(timeout=30000)
 print("GLB:",page.locator("#avatarInfo").inner_text());assert page.evaluate("document.getElementById('avatarModel').availableAnimations.includes('Float')")
 assert not errors,errors
 assert not [x for x in requests if not x.startswith((args.url,"blob:","data:"))]
 print("External requests:", [x for x in requests if not x.startswith((args.url,"blob:","data:"))])
 print("PASS: desktop/mobile layout, safe JSON, malformed JSON, audio consent, animated GLB")
 browser.close()

temp.cleanup()
