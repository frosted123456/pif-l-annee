sub init()
    m.bg = m.top.findNode("bg")
    m.rows = m.top.findNode("rows")
    m.info = m.top.findNode("info")
    m.au = m.top.findNode("au")
    m.tick = m.top.findNode("tick")
    m.srv = m.top.findNode("srv")
    m.fade = m.top.findNode("fade")
    m.curId = 0
    m.loaded = false
    m.seekTo = 0
    m.started = false
    m.ip = ""
    di = CreateObject("roDeviceInfo")
    ips = di.GetIPAddrs()
    for each k in ips
        m.ip = ips[k]
    end for
    m.addr = "http://" + m.ip + ":8787"
    welcome()
    m.au.observeField("state", "onAudio")
    m.srv.observeField("cmd", "onCmd")
    m.tick.observeField("fire", "pushState")
    m.srv.control = "RUN"
    m.tick.control = "start"
    m.top.setFocus(true)
end sub

sub welcome()
    card = { head: "Pif !", bg: "#221a16", rows: [["Sur ton telephone, ouvre :", 0.7], [m.addr, 1.5], ["meme Wi-Fi que la tele", 0.6]] }
    show(card)
    m.info.text = ""
end sub

sub onCmd()
    c = ParseJson(m.srv.cmd)
    if c = invalid then return
    op = c.op
    if op = "load"
        m.curId = c.id
        card = c.card
        if card = invalid
            card = { head: "Pif !", bg: "#221a16", rows: [[c.title, 1.3], [c.sub, 0.8]] }
        end if
        show(card)
        m.info.text = m.addr
        m.au.control = "stop"
        content = CreateObject("roSGNode", "ContentNode")
        content.url = c.url
        fmt = "mp3"
        if Instr(1, c.url, ".m4a") > 0 or Instr(1, c.url, ".mp4") > 0 or Instr(1, c.url, ".aac") > 0 then fmt = "mp4"
        content.streamformat = fmt
        m.au.content = content
        m.au.loop = isTrue(c.loop)
        m.loaded = true
        m.seekTo = 0
        if c.at <> invalid then m.seekTo = c.at
        m.started = false
        if isTrue(c.autoplay)
            m.started = true
            m.au.control = "play"
        end if
    else if op = "play"
        if m.loaded
            if m.au.state = "paused"
                m.au.control = "resume"
            else if m.au.state <> "playing" and m.au.state <> "buffering"
                m.started = true
                m.au.control = "play"
            end if
        end if
    else if op = "pause"
        if m.au.state = "playing" or m.au.state = "buffering" then m.au.control = "pause"
    else if op = "bye"
        m.au.control = "stop"
        m.loaded = false
        welcome()
    end if
    pushState()
end sub

sub onAudio()
    s = m.au.state
    if s = "playing" and m.seekTo > 1
        t = m.seekTo
        m.seekTo = 0
        m.au.seek = t
    else if s = "finished" or s = "error"
        m.loaded = false
    end if
    pushState()
end sub

sub pushState()
    s = m.au.state
    st = "IDLE"
    if m.loaded
        if s = "playing"
            st = "PLAYING"
        else if s = "buffering"
            st = "BUFFERING"
        else
            st = "PAUSED"
        end if
    end if
    apos = m.au.position
    if apos = invalid then apos = 0
    if m.loaded and not m.started then apos = m.seekTo
    dur = m.au.duration
    if dur = invalid then dur = 0
    m.srv.st = FormatJson({ op: "st", s: st, t: apos, d: dur, l: m.loaded, id: m.curId })
end sub

function isTrue(x as dynamic) as boolean
    if x = invalid then return false
    t = type(x)
    if t = "roBoolean" or t = "Boolean" then return x
    return false
end function

function hexColor(c as dynamic) as string
    if c = invalid then return "0x221A16FF"
    s = c
    if Left(s, 1) = "#" then s = Mid(s, 2)
    if Len(s) <> 6 then return "0x221A16FF"
    return "0x" + s + "FF"
end function

sub show(card as object)
    m.bg.color = hexColor(card.bg)
    m.rows.opacity = 0
    while m.rows.getChildCount() > 0
        m.rows.removeChildIndex(0)
    end while
    list = []
    if card.head <> invalid and card.head <> "" then list.push([card.head, 0.6])
    if card.rows <> invalid
        for each r in card.rows
            if r <> invalid and r.Count() > 1 and r[0] <> invalid then list.push(r)
        end for
    end if
    tot = 0.0
    for each r in list
        tot = tot + r[1]
    end for
    if tot <= 0 then tot = 1
    u = 560.0 / tot
    if u > 130 then u = 130
    first = true
    for each r in list
        txt = r[0]
        if type(txt) <> "roString" and type(txt) <> "String" then txt = FormatJson(txt)
        size = Int(u * r[1] * 0.8)
        est = Len(txt) * size * 0.58
        if est > 1180 then size = Int(size * 1180 / est)
        if size < 14 then size = 14
        lab = m.rows.createChild("Label")
        f = CreateObject("roSGNode", "Font")
        f.uri = "font:BoldSystemFontFile"
        f.size = size
        lab.font = f
        lab.width = 1240
        lab.height = Int(u * r[1])
        lab.horizAlign = "center"
        lab.vertAlign = "center"
        lab.text = txt
        if first
            lab.color = "0xFFC93CFF"
            first = false
        else
            lab.color = "0xFFF6E3FF"
        end if
    end for
    m.fade.control = "start"
end sub
