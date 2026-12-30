"""What people wear over what. A layer hides the parts of lower layers that it covers."""
LAYERS = [["undershirt", "sweater", "linen_shirt"], ["wool_trousers", "loose_trousers", "leather_trousers"],
    ["ankle_boots", "traveller_boots", "cuffed_boots", "gloves", "gauntlets", "bracers"],
    ["tunic", "jerkin", "long_coat"], ["cloak", "hood"]]
# The game keeps what is worn as bits, in this order. Add new garments at the end of LAYERS'
# lists only together with rebuilt models.
BITS = [name for layer in LAYERS for name in layer]
