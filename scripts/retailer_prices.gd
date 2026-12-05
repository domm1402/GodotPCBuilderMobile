extends Node
class_name RetailerPrices

signal price_found(part_name: String, offer: Dictionary)
signal lookup_finished(part_name: String, message: String)

var http: HTTPRequest
var queue: Array[Dictionary] = []
var active_part_name := ""

func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_on_request_completed)

func fetch_build(build: Dictionary) -> void:
	queue.clear()
	for category in build:
		var item: Dictionary = build[category]
		queue.append({"category": str(category), "name": str(item.get("name", ""))})
	_next_request()

func _next_request() -> void:
	if queue.is_empty():
		active_part_name = ""
		return
	var task: Dictionary = queue.pop_front()
	active_part_name = str(task.name)
	var url := "https://vantaspec.com/api/products/search?q=%s&limit=5&sort=cheapest_in_stock" % active_part_name.uri_encode()
	var error := http.request(url)
	if error != OK:
		lookup_finished.emit(active_part_name, "Price request could not start.")
		call_deferred("_next_request")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var part_name := active_part_name
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		lookup_finished.emit(part_name, "Retailer feed unavailable (%d)." % response_code)
		_next_request()
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("products"):
		lookup_finished.emit(part_name, "Retailer feed returned an unreadable response.")
		_next_request()
		return
	var products_value = parsed.get("products", [])
	if typeof(products_value) != TYPE_ARRAY:
		lookup_finished.emit(part_name, "Retailer feed product list was invalid.")
		_next_request()
		return
	var products: Array = products_value
	var best_product: Dictionary = {}
	for product in products:
		if typeof(product) != TYPE_DICTIONARY:
			continue
		var product_name := str(product.get("name", "")).to_lower()
		if product_name == part_name.to_lower():
			best_product = product
			break
		if best_product.is_empty() and product_name.contains(part_name.to_lower()):
			best_product = product
	if best_product.is_empty():
		lookup_finished.emit(part_name, "No exact retailer match found.")
		_next_request()
		return
	var offer_value = best_product.get("cheapest", best_product.get("lowestPrice", {}))
	var offer: Dictionary = {}
	if typeof(offer_value) == TYPE_DICTIONARY:
		offer = offer_value
	if offer.is_empty():
		var offers_value = best_product.get("offers", [])
		if typeof(offers_value) == TYPE_ARRAY and not offers_value.is_empty() and typeof(offers_value[0]) == TYPE_DICTIONARY:
			offer = offers_value[0]
	if offer.is_empty():
		lookup_finished.emit(part_name, "No in-stock offer currently listed.")
		_next_request()
		return
	if not bool(offer.get("current", false)):
		lookup_finished.emit(part_name, "Only an older price is available; not shown as live.")
		_next_request()
		return
	offer["product_name"] = str(best_product.get("name", part_name))
	offer["product_url"] = str(best_product.get("url", ""))
	price_found.emit(part_name, offer)
	lookup_finished.emit(part_name, "Live offer found.")
	_next_request()
