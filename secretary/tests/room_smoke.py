"""Run against local built room view: python tests/room_smoke.py --chromium PATH."""
import argparse
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser()
p.add_argument("--url",default="http://127.0.0.1:8770/")
p.add_argument("--chromium",default=None)
args=p.parse_args()
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=args.chromium,headless=True,args=["--no-sandbox","--single-process"])
    page=browser.new_page(viewport={"width":1280,"height":720})
    bad=[]; external=[]
    page.on("pageerror",lambda e:bad.append(str(e)))
    page.on("request",lambda r:external.append(r.url) if not r.url.startswith((args.url,"blob:","data:")) else None)
    page.goto(args.url)
    assert page.locator("#sceneBoard").is_hidden()
    page.get_by_role("button",name="Notionを開く").click()
    page.locator("#sceneBoard").wait_for(state="visible")
    page.get_by_text("こちらが作業進行表です。どれを進めましょう？").wait_for()
    assert page.locator("#reachOverlay").evaluate("e=>!e.classList.contains('active')")
    page.locator("#taskCard").click()
    page.locator(".carried-card").wait_for(state="visible")
    assert page.locator("#reachOverlay").evaluate("e=>e.classList.contains('active')")
    page.get_by_text("進行中へ移して、今日の予定にも加える演出です。実データは変更していません。").wait_for()
    assert page.locator("#doingCol #taskCard").count()==1
    assert page.locator("#todayMemo").is_visible()
    page.locator("#mic").click()
    assert page.locator("#mic").get_attribute("aria-pressed")=="true"
    assert "録音なし" in page.locator("#micState").inner_text()
    page.locator("#mic").click()
    assert page.locator("#mic").get_attribute("aria-pressed")=="false"
    assert "録音は開始しません" in page.locator("#roomSpeech").inner_text()
    page.set_viewport_size({"width":768,"height":1024})
    assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
    page.set_viewport_size({"width":390,"height":844})
    assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
    page.locator(".room-settings summary").click()
    page.locator("#mockDelay").check()
    page.locator("#utterance").select_option("mail")
    page.locator("#runDemo").click()
    page.get_by_text("模擬相づち · 受け止め").wait_for()
    page.get_by_text("模擬相づち · 考え中").wait_for()
    page.get_by_text("模擬相づち · 準備中").wait_for()
    page.get_by_text("模擬相づち · 待機中").wait_for()
    page.get_by_text("メールの演出を表示しました。実メールは未接続です。").wait_for()
    assert not bad,bad
    assert not external,external
    browser.close()
print("PASS: visual room, icon cue, contextual board, local card transition, today memo, disconnected mic and responsive layout")
