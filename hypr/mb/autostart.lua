-- Oturum açılışında başlayanlar. MB_NO_AUTOSTART=1 ise atlanır (iç içe deneme oturumu için).
if os.getenv("MB_NO_AUTOSTART") == "1" then return end

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -n -c morningbliss")          -- kabuk (~/.config/quickshell/morningbliss)
    hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
    hl.exec_cmd("systemctl --user start skwd-walld.service") -- duvar kâğıdı servisi; kurulu değilse sessizce geçer
    hl.exec_cmd("hypridle")                         -- boşta kalınca kilit ve ekran kapatma (hypridle.conf)
    hl.exec_cmd("wl-paste --watch cliphist store")  -- pano geçmişi
end)
