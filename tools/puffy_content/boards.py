"""Sheet order is persistent. First eight indices on princess, forest and salon mirror v1.
Tuple columns are artwork key, accessible label, suggested x/y and square side in percent.
"""
BOARDS = {
    "princess": ("Princess Castle", "F9DFDC", [
        ("crown", "Heart crown", 22, 17, 17),
        ("slipper", "Blue slipper", 90, 68, 16),
        ("carriage", "Pumpkin carriage", 17, 63, 25),
        ("potionlab:ingredients/fairyRose", "Fairy rose", 11, 86, 16),
        ("castle", "Little castle", 82, 43, 20),
        ("wand", "Star wand", 36, 35, 17),
        ("fairies:emblem-heart", "Royal heart", 69, 19, 16),
        ("princess", "Princess Rosie", 45, 72, 30),
        ("princess-luna", "Princess Luna", 71, 71, 28),
        ("pegasus", "Flying unicorn", 11, 38, 21),
        ("petvet:patient:kitty", "Palace kitten", 27, 88, 17),
        ("garden:visitor_bluebird", "Bluebird", 88, 17, 17),
    ]),
    "unicorn": ("Unicorn Meadow", "E3E8F8", [
        ("pony", "Honey the unicorn", 26, 60, 30),
        ("pegasus", "Sky the flying unicorn", 63, 34, 28),
        ("petvet:patient:unicorn", "Baby unicorn", 76, 65, 27),
        ("rainbow", "Little rainbow", 48, 15, 21),
        ("cloud", "Happy cloud", 17, 18, 21),
        ("sun", "Smiling sun", 83, 15, 18),
        ("garden:critter_butterfly", "Meadow butterfly", 40, 36, 18),
        ("garden:hybrid_moonberryTulip", "Moonberry tulips", 11, 79, 22),
        ("garden:decor_lotus", "Water lily", 48, 83, 17),
        ("fairies:emblem-star", "Wishing star", 89, 40, 17),
        ("garden:visitor_bunny", "Meadow bunny", 28, 88, 17),
        ("garden:decor_pinwheel", "Pinwheel", 90, 85, 18),
    ]),
}
