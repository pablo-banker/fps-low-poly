class_name MarketCatalog
extends Resource

@export var products: Array[MarketProduct] = []


func find_product(product_id: StringName) -> MarketProduct:
	if product_id == &"":
		return null

	var found: MarketProduct
	for product in products:
		if product == null or product.product_id != product_id:
			continue
		# An ambiguous ID must never be purchasable.
		if found != null:
			return null
		found = product

	return found
