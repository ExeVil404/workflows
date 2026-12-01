extends Node

# Inventory - Inventario mínimo para la prueba.
# Estructura básica: identificador de objeto, nombre, tipo, cantidad, recolección,
# validación de cantidades. UI mínima para visualizar la recompensa.
# No es un sistema de inventario masivo.

# Señales
signal item_added(id: String, name: String, type: String, quantity: int)
signal item_removed(id: String, quantity: int)
signal inventory_changed()

# --- Estado interno ----------------------------------------------------------
var items: Array[Dictionary] = []
var max_stack_size: int = 99

# --- API pública -------------------------------------------------------------

func add_item(id: String, name: String, type: String, quantity: int) -> bool:
    if quantity <= 0:
        return false
    # Validar cantidad.
    quantity = clamp(quantity, 0, max_stack_size)

    # Buscar objeto existente del mismo id para apilar.
    for item in items:
        if item.id == id:
            var new_quantity = clamp(item.quantity + quantity, 0, max_stack_size)
            item.quantity = new_quantity
            inventory_changed.emit()
            item_added.emit(id, name, type, new_quantity)
            print("Inventory: apilado ", id, " x", new_quantity)
            return true

    # Añadir nuevo objeto.
    var new_item = {
        "id": id,
        "name": name,
        "type": type,
        "quantity": quantity
    }
    items.append(new_item)
    inventory_changed.emit()
    item_added.emit(id, name, type, quantity)
    print("Inventory: añadido ", id, " x", quantity)
    return true

func remove_item(id: String, quantity: int) -> bool:
    if quantity <= 0:
        return false
    for i in range(items.size()):
        if items[i].id == id:
            var actual = clamp(quantity, 0, items[i].quantity)
            items[i].quantity -= actual
            if items[i].quantity <= 0:
                items.remove_at(i)
            inventory_changed.emit()
            item_removed.emit(id, actual)
            print("Inventory: removido ", id, " x", actual)
            return true
    return false

func get_item(id: String) -> Dictionary:
    for item in items:
        if item.id == id:
            return item
    return {}

func get_quantity(id: String) -> int:
    var item = get_item(id)
    if item:
        return item.quantity
    return 0

func has_item(id: String, quantity: int = 1) -> bool:
    return get_quantity(id) >= quantity

func get_all_items() -> Array[Dictionary]:
    return items.duplicate()

func clear() -> void:
    items.clear()
    inventory_changed.emit()

func get_item_count() -> int:
    return items.size()
