## Everything the game says to a first-time player: a few short pages, and a tip
## the first time at each place. Keep every line short.
extends RefCounted

const PAGES := [
	{"title": "The goal", "lines": [
		"Win five games of darts in a row.",
		"Each game: bring your score down to exactly 0",
		"before you run out of darts."]},
	{"title": "Between games", "lines": [
		"Hits earn gold. Spend it in the pub:",
		"Prize board (right): win bonuses with three darts.",
		"Dart wall (far right): buy a better tip, barrel or flight.",
		"Bar (left): one drink for the next game."]},
	{"title": "Bonuses", "lines": [
		"A bonus is a prize that helps you all run long.",
		"Each kind has its own slot:"], "slots": true},
	{"title": "Why you replace one", "lines": [
		"A slot only holds so many. That is the choice you make:",
		"which bonuses work best together.",
		"Win one for a full slot and you pick which to keep.",
		"The one you give up is gone. The same one again levels it up."]},
]

## What each kind of bonus changes, and how many you can carry.
const SLOTS := [
	["tip", "1", "changes the dartboard"],
	["barrel", "1", "steadies your hand"],
	["shaft", "1", "adds points"],
	["flight", "1", "rewards clever throws"],
	["charm", "3", "extra darts, safety and gold"],
	["rule", "all", "Heat, lucky spot and other extras"],
]

const TIPS := {
	"walk": ["Look around", "Walk with W A S D.\nPress E to use things.\nThe dartboard is straight ahead."],
	"line": ["Your throw", "Point with the mouse.\nHold to steady, let go to throw.\nGet the score to exactly 0."],
	"prizes": ["Prize board", "Point at a prize to read it.\nPay for 3 darts, then hit it\nto win it."],
}
