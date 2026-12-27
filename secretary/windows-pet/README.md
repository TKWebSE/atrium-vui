# Windows desktop pet (native, offline)
No install, Electron, browser, external API or automatic startup. Uses the existing Windows PowerShell 5.1 and WPF/.NET Framework. The character image is a user-owned local transparent PNG, not distributed in this public repository.

1. Put your approved `hoshiguga.png` next to `Start-Pet.ps1` (`-ImagePath` may specify another local PNG). The supplied private package includes the exact existing ChatGPT pet idle frame, not a newly generated or cropped look-alike.
2. Double-click `Start-Pet.cmd` to launch. If script execution is blocked by local policy, use the normal approved Windows workflow; the launcher does not bypass policy.
3. The pet is a static, transparent, click-through companion, on the bottom right. The notification-area icon has Show, Hide, four corners, move to current monitor, Always on top and Exit. Double-click the tray icon to toggle display. No start-up registration; relaunch explicitly after logout/reboot.
4. `powershell -NoProfile -STA -File .\Start-Pet.ps1 -ValidateOnly` checks local asset/positioning. `-SmokeTest` creates only a hidden HWND, verifies passive styles and closes. Neither starts a visible resident pet.
5. Static first version: no animation timer, no polling, network, mic, real Notion, credentials, 3D or Live2D. CPU/RAM must still be measured on actual Windows. Position/overlay behavior with mixed DPI and full-screen apps needs real testing. The iPad/Android Web UI and Electron/WIP projection modes are independent.

If you do not see the tray icon, check the notification-area overflow. Choose Exit before replacing files. No user data is saved.
