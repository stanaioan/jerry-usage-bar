# Window of the DMG. Used by dmgbuild; `defines` come from make.sh.
files = [defines["app"]]
symlinks = {"Applications": "/Applications"}
filesystem = "HFS+"
format = "UDZO"
background = defines["background"]
default_view = "icon-view"
window_rect = ((200, 140), (640, int(defines["height"])))
show_toolbar = show_sidebar = show_status_bar = show_pathbar = show_tab_view = False
arrange_by = None
icon_size = 128
text_size = 13
label_pos = "bottom"
icon_locations = {
    "JerryUsageBar.app": (140, int(defines["y"])),
    "Applications": (500, int(defines["y"])),
}
