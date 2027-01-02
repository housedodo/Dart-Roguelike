## The colour each part shows on the dart, in the tin and on the shelf.
extends RefCounted

const COLOURS := {
	# Rules
	"heat": "ff5030", "streaks": "f29a30", "spot": "3fd8ff", "chalk": "e8e8e0",
	# Tips
	"bigBoard": "d9d6cc", "wideTreble": "e0503a", "wideDouble": "3fae62", "fatBull": "d0303a", "magnet": "4a78d0",
	# Barrels
	"steady": "5a8ad0", "heavyBarrel": "6a6e76", "ironElbow": "a05a34",
	# Shafts
	"brassTreble": "e0b040", "lastOrders": "8a3f86", "onARoll": "2f9c8c", "hotHand": "ff6a28", "neighbourly": "5a9a3c",
	# Flights
	"hatTrick": "2b2b30", "shortcut": "f2efe2", "silk": "d8508a", "bounty": "f2c14e", "wideNet": "2f6fa8",
	"trophy": "c0c8d0", "liveBait": "7fd040", "scenic": "40c0e0", "cellar": "7a5030", "underdog": "9060d0",
	# Charms
	"spareDarts": "c93a2c", "softLanding": "e8d6ab", "masterKey": "f2c14e", "coinPurse": "8a5a2c",
	"heavyPurse": "3a4a6a", "headStart": "f5f0e0",
}


static func colour(id: String) -> Color:
	return Color(COLOURS[id])
