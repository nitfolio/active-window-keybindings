# Builds the key sections for the Active Window Keybindings overlay.
# Inputs (via --argjson / --arg): $binds (hyprctl binds -j), $apps (app shortcut
# entries, user entries first), $cls (active window class), $colors, $config
# (optional user settings object from config.json; anything invalid is ignored).

def has_bit($n; $k): ((($n / $k) | floor) % 2) == 1;

def modnames($m):
  [ (if has_bit($m; 64) then "Super" else empty end),
    (if has_bit($m; 4)  then "Ctrl"  else empty end),
    (if has_bit($m; 8)  then "Alt"   else empty end),
    (if has_bit($m; 1)  then "Shift" else empty end) ];

# X11/evdev keycodes (what Hyprland reports for code:N binds) -> key names, US layout.
def codemap: {"10":"1", "11":"2", "12":"3", "13":"4", "14":"5", "15":"6", "16":"7", "17":"8", "18":"9", "19":"0", "20":"-", "21":"=", "24":"Q", "25":"W", "26":"E", "27":"R", "28":"T", "29":"Y", "30":"U", "31":"I", "32":"O", "33":"P", "34":"[", "35":"]", "38":"A", "39":"S", "40":"D", "41":"F", "42":"G", "43":"H", "44":"J", "45":"K", "46":"L", "47":";", "48":"'", "49":"`", "51":"\\", "52":"Z", "53":"X", "54":"C", "55":"V", "56":"B", "57":"N", "58":"M", "59":",", "60":".", "61":"/"};

def friendly_key:
  ((.key // "") | ascii_downcase) as $k
  | if ($k | test("^code:[0-9]+$")) then (codemap[$k[5:]] // $k)
    elif $k == "" then (if (.keycode // 0) > 0 then (codemap[(.keycode | tostring)] // "code:\(.keycode)") else "?" end)
    else ({
      "return": "Enter", "space": "Space", "escape": "Esc", "tab": "Tab",
      "left": "←", "right": "→", "up": "↑", "down": "↓",
      "minus": "-", "equal": "=", "print": "PrtSc", "backspace": "Backspace",
      "delete": "Delete", "grave": "`", "bracketleft": "[", "bracketright": "]",
      "comma": ",", "period": ".", "slash": "/", "semicolon": ";", "apostrophe": "'",
      "mouse:272": "Drag (left)", "mouse:273": "Drag (right)",
      "mouse_down": "Wheel ↓", "mouse_up": "Wheel ↑"
    }[$k]) // (if ($k | length) == 1 then ($k | ascii_upcase) else .key end)
    end;

def friendly_desc:
  if ((.description // "") != "") then .description
  else ({
    "killactive": "Close window", "togglefloating": "Toggle floating",
    "fullscreen": "Fullscreen", "pin": "Pin window", "togglesplit": "Toggle split",
    "movewindow": "Move window", "resizewindow": "Resize window",
    "resizeactive": "Resize window", "swapwindow": "Swap window",
    "movefocus": "Move focus", "togglegroup": "Toggle group",
    "centerwindow": "Center window", "pseudo": "Pseudo-tile",
    "cyclenext": "Cycle windows"
  }[(.dispatcher // "")]) // (((.dispatcher // "") + " " + (.arg // "")) | sub("\\s+$"; ""))
  end;

def window_dispatchers:
  ["killactive","closewindow","togglefloating","setfloating","settiled","fullscreen",
   "fullscreenstate","pin","togglesplit","swapwindow","movewindow","resizewindow",
   "resizeactive","resizewindowpixel","movefocus","movewindoworgroup","togglegroup",
   "changegroupactive","lockactivegroup","moveintogroup","moveoutofgroup",
   "movegroupwindow","centerwindow","pseudo","movetoworkspace","movetoworkspacesilent",
   "bringactivetotop","alterzorder","cyclenext","focuswindow","tagwindow","layoutmsg"];

# A bind is "window relevant" if it runs a window dispatcher, or its description
# talks about windows. Plain workspace switching is excluded.
def relevant:
  ((.description // "") | ascii_downcase) as $d
  | ((.dispatcher // "") | ascii_downcase) as $p
  | (($p | IN(window_dispatchers[]))
      or ($d | test("\\bwindow\\b|float|fullscreen|\\bpin\\b|\\bsplit|\\bgroup|\\bswap\\b|resize|\\bclose\\b|\\bkill\\b|maximi")))
    and (
      (($d | test("workspace")) and (($d | test("window")) | not)
        and (($p | IN("movetoworkspace","movetoworkspacesilent")) | not))
      | not
    );

def dkey($arrow):
  gsub("[0-9]+"; "#")
  | (if $arrow then gsub("\\b(left|right|above|below|up|down|top|bottom)\\b"; "") else . end)
  | gsub("\\s+"; " ") | sub("^ "; "") | sub(" $"; "")
  | (if $arrow then sub("( (to|on|the|in|towards|at|of))+$"; "") else . end);

# Lower number = shown first.
def prio:
  ascii_downcase as $d
  | if ($d | test("workspace")) then 8
    elif ($d | test("group")) then 4
    elif ($d | test("close|kill|full ?screen|float|pop")) then 0
    elif ($d | test("focus|split|pin")) then 1
    elif ($d | test("swap|move|resize|width|size")) then 2
    else 5 end;

def prefix($ms): if $ms == "" then "" else $ms + "+" end;

def safe_items:
  (. // [])
  | map(select(type == "object")
        | {keys: ((.keys // "") | tostring), desc: ((.desc // "") | tostring)});

( ($binds | if type == "array" then . else [] end)
  | map(select(
      (.submap // "") == ""
      and ((.release // false) | not)
      and relevant))
  | map({ms: (modnames(.modmask // 0) | join("+")), key: friendly_key, desc: friendly_desc,
         arrow: (((.key // "") | ascii_downcase) | IN("left","right","up","down"))})
) as $items

# Collapse families: numbered binds -> "1…0", arrow binds -> "←/→/↑/↓".
| ( reduce $items[] as $i ({order: [], m: {}};
      ($i.desc | dkey($i.arrow)) as $dk
      | "\($i.ms)|\($dk)" as $g
      | if .m[$g] == null
        then .order += [$g]
             | .m[$g] = {ms: $i.ms, dk: $dk, desc: $i.desc, keys: [$i.key],
                         num: ($i.desc | test("[0-9]")), arrow: $i.arrow}
        else .m[$g].keys += [$i.key] end)
  ) as $acc

| ( $acc.order | map($acc.m[.]) | map(
      ( if (.keys | length) == 1 then
          {keys: (prefix(.ms) + .keys[0]), desc: .desc}
        elif .num then
          {keys: (prefix(.ms) + .keys[0] + "…" + .keys[-1]), desc: (.dk | gsub("#"; "N"))}
        elif .arrow then
          {keys: (prefix(.ms) + (.keys | join("/"))), desc: .dk}
        else
          (. as $e | {keys: ($e.keys | map(prefix($e.ms) + .) | join(" / ")), desc: $e.desc})
        end )
      | . + {pri: (.desc | prio)} )
    | sort_by(.pri)
    | map({keys, desc})
  ) as $win

| ( ($apps | if type == "array" then . else [] end)
    | map(select(
        type == "object"
        and ((.match | type) == "string")
        and (.match as $re | (try ($cls | test($re; "i")) catch false))))
    | .[0]
  ) as $app

| ( if $app != null then ($app.shortcuts | safe_items) else [] end ) as $appItems

| ( $config | if type == "object" then . else {} end ) as $c
| ( $c.maxPerSection | if type == "number" and . >= 1 and . <= 50 then floor else 12 end ) as $max
| ( $c.showApp       | if . == false then false else true end ) as $showApp
| ( $c.showWindow    | if . == false then false else true end ) as $showWin
| ( $c.workspaceBinds | if . == false then false else true end ) as $showWs
| ( if $showWs then $win
    else ($win | map(select(.desc | ascii_downcase | test("workspace") | not))) end ) as $winShown
| ( [
      (if $app != null and $showApp then {title: ($app.name // $cls), items: $appItems} else empty end),
      (if ($winShown | length) > 0 and $showWin then {title: "Window", items: $winShown} else empty end)
    ] ) as $sections

| {
    cls: $cls,
    hasApp: ($app != null),
    colors: $colors,
    maxPerSection: $max,
    hint: (
      if ($sections | length) == 0 and (($app != null and ($showApp | not)) or (($win | length) > 0 and ($showWin | not))) then
        "All sections are hidden by config.json (~/.config/omarchy/active-window-keybindings/config.json)."
      elif $app == null and ($win | length) == 0 then
        "No shortcuts known for “\($cls)” and no window keybindings found. Add the app to ~/.config/omarchy/active-window-keybindings/apps.json."
      elif $app == null then
        "No app shortcuts for “\($cls)” yet. Add them in ~/.config/omarchy/active-window-keybindings/apps.json."
      else "" end
    ),
    sections: $sections
  }
