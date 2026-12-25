' Petit serveur HTTP : le telephone envoie ses commandes en GET, la tele repond avec son etat.
'   /          page de demarrage (charge le jeu depuis Internet, pour tout telephone)
'   /s         etat de lecture
'   /c?d=...   commande (JSON encode dans l'adresse)
sub init()
    m.top.functionName = "serve"
end sub

sub serve()
    port = CreateObject("roMessagePort")
    listen = CreateObject("roStreamSocket")
    listen.setMessagePort(port)
    addr = CreateObject("roSocketAddress")
    addr.setPort(m.top.port)
    listen.setAddress(addr)
    listen.notifyReadable(true)
    listen.listen(8)
    conns = {}
    buf = CreateObject("roByteArray")
    buf[4095] = 0
    xfer = CreateObject("roUrlTransfer")
    crlf = Chr(13) + Chr(10)
    while true
        ev = wait(0, port)
        if type(ev) = "roSocketEvent"
            id = ev.getSocketID()
            if id = listen.getID()
                if listen.isReadable()
                    c = listen.accept()
                    if c <> invalid
                        c.setMessagePort(port)
                        c.notifyReadable(true)
                        conns[id2key(c.getID())] = { sock: c, data: "" }
                    end if
                end if
            else
                key = id2key(id)
                e = conns[key]
                if e <> invalid
                    done = false
                    if e.sock.isReadable()
                        n = e.sock.receive(buf, 0, 4096)
                        if n > 0
                            got = n
                            while got > 0
                                part = CreateObject("roByteArray")
                                for i = 0 to got - 1
                                    part.push(buf[i])
                                end for
                                e.data = e.data + part.ToAsciiString()
                                got = 0
                                if e.sock.getCountRcvBuf() > 0 then got = e.sock.receive(buf, 0, 4096)
                            end while
                            if Instr(1, e.data, crlf + crlf) > 0
                                reply(e.sock, e.data, xfer)
                                done = true
                            else if Len(e.data) > 60000
                                done = true
                            end if
                        else
                            done = true
                        end if
                    end if
                    if done or not e.sock.eOK()
                        e.sock.close()
                        conns.delete(key)
                    end if
                end if
            end if
        end if
    end while
end sub

function id2key(id as integer) as string
    return "c" + id.toStr()
end function

sub reply(sock as object, req as string, xfer as object)
    crlf = Chr(13) + Chr(10)
    line = req
    p = Instr(1, req, crlf)
    if p > 0 then line = Left(req, p - 1)
    parts = line.Tokenize(" ")
    path = "/"
    if parts.Count() > 1 then path = parts[1]
    query = ""
    q = Instr(1, path, "?")
    if q > 0
        query = Mid(path, q + 1)
        path = Left(path, q - 1)
    end if
    ctype = "application/json"
    body = "{}"
    if path = "/c"
        if Left(query, 2) = "d="
            m.top.cmd = xfer.Unescape(Mid(query, 3))
        end if
        body = m.top.st
    else if path = "/s"
        body = m.top.st
    else if path = "/"
        ctype = "text/html; charset=utf-8"
        body = bootPage()
    else
        body = "{}"
    end if
    out = CreateObject("roByteArray")
    out.FromAsciiString(body)
    head = "HTTP/1.1 200 OK" + crlf
    head = head + "Content-Type: " + ctype + crlf
    head = head + "Access-Control-Allow-Origin: *" + crlf
    head = head + "Cache-Control: no-store" + crlf
    head = head + "Connection: close" + crlf
    head = head + "Content-Length: " + out.Count().toStr() + crlf + crlf
    all = CreateObject("roByteArray")
    all.FromAsciiString(head + body)
    sent = 0
    tries = 0
    while sent < all.Count() and tries < 200
        k = sock.send(all, sent, all.Count() - sent)
        if k > 0
            sent = sent + k
        else
            tries = tries + 1
            sleep(5)
        end if
    end while
end sub

function bootPage() as string
    q = Chr(34)
    h = "<!doctype html><html><head><meta charset=" + q + "utf-8" + q + "><meta name=" + q + "viewport" + q + " content=" + q + "width=device-width,initial-scale=1" + q + "><title>Pif !</title></head>"
    h = h + "<body style=" + q + "font-family:sans-serif;padding:24px;background:#fdf1dc" + q + "><p id=" + q + "m" + q + ">Pif ! ...</p><script>"
    h = h + "var B='https://frosted123456.github.io/pif-l-annee/';window.PIF_TV=location.origin;"
    h = h + "fetch(B+'index.html?'+Date.now()).then(function(r){return r.text()}).then(function(t){"
    h = h + "t=t.replace('<head>','<head><base href='+JSON.stringify(B)+'>');document.open();document.write(t);document.close()})"
    h = h + ".catch(function(e){document.getElementById('m').textContent='Internet ? '+e})"
    h = h + "</script></body></html>"
    return h
end function
