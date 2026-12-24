extends Node
## Plays the bug report relay for the checks: keeps what it is sent and answers with `code`.

var port := 0
var code := 200
var got: Array = []                 ## the reports, as sent
var _srv := TCPServer.new()
var _open: Array[Dictionary] = []


func _ready() -> void:
	_srv.listen(0, "127.0.0.1")
	port = _srv.get_local_port()


func _process(_dt: float) -> void:
	while _srv.is_connection_available():
		_open.append({"peer": _srv.take_connection(), "asked": ""})
	for c: Dictionary in _open.duplicate():
		var p: StreamPeerTCP = c.peer
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_open.erase(c)
			continue
		c.asked += p.get_utf8_string(p.get_available_bytes())
		var cut: int = c.asked.find("\r\n\r\n")
		if cut < 0 or not JSON.parse_string(c.asked.substr(cut + 4)) is Dictionary:
			continue
		if c.asked.begins_with("POST /report "):
			got.append(JSON.parse_string(c.asked.substr(cut + 4)))
		p.put_data(("HTTP/1.1 %d Answer\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % code).to_utf8_buffer())
		_open.erase(c)
