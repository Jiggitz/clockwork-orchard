extends Node
## Plays GitHub for the update checks: /list is the releases, /file/... the installer.

var port := 0
var list: Array = []
var file := PackedByteArray()
var slow := false                   ## the file trickles in
var cut := false                    ## the file is promised a little longer than it is, then breaks off
var _srv := TCPServer.new()
var _open: Array[Dictionary] = []


func _ready() -> void:
	_srv.listen(0, "127.0.0.1")
	port = _srv.get_local_port()


func _process(_dt: float) -> void:
	while _srv.is_connection_available():
		_open.append({"peer": _srv.take_connection(), "asked": "", "body": PackedByteArray(), "sent": -1})
	for c: Dictionary in _open.duplicate():
		var p: StreamPeerTCP = c.peer
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_open.erase(c)
			continue
		if c.sent < 0:
			c.asked += p.get_utf8_string(p.get_available_bytes())
			if not "\r\n\r\n" in c.asked:
				continue
			_answer(c)
		var piece: PackedByteArray = c.body.slice(c.sent, c.sent + (20000 if slow and "/file/" in c.asked else 400000))
		if not piece.is_empty():
			c.sent += int(p.put_partial_data(piece)[1])
		elif cut and "/file/" in c.asked:
			p.disconnect_from_host()


func _answer(c: Dictionary) -> void:
	var path: String = c.asked.get_slice(" ", 1)
	var ok := not path.begins_with("/missing")
	if path.begins_with("/file/"):
		c.body = file
	elif path.begins_with("/list"):
		c.body = JSON.stringify(list).to_utf8_buffer()
	else:
		c.body = "<html>{".to_utf8_buffer()
	var size: int = c.body.size() + (1000 if cut and path.begins_with("/file/") else 0)
	var head := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % ["200 OK" if ok else "404 Not Found", size]
	c.body = head.to_utf8_buffer() + c.body
	c.sent = 0
