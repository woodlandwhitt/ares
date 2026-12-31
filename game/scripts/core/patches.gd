class_name Patches
extends RefCounted
## Things worth sewing on. Every one's given by Ares, mostly for something that went wrong. [name, what for, color, is it a secret]
const ALL := {
	"blackboxes": ["Somebody Say It Back", "Find six drifting Providence recorders in Free Flight.", "8ac7ce", true],
	"sender": ["Special Delivery", "Survive the ninth dimension.", "66bdcd", false],
	"spares": ["Finders Keepers", "Recover both Providence logs at the crash site.", "c59254", true],
	"coast": ["Night Watch", "Read the lights on the ocean world.", "477db4", false],
	"double": ["Table for Eight", "Carry the other ship’s recorder home.", "9469ab", false],
	"homeward": ["Seven Breathing", "Bring the crew back to the Meridian.", "d87849", false],
	"checkout": ["Express Checkout", "Lose the other ship without a scratch.", "a5522f", true],
	"rollcall": ["All Present", "Fly straight through all seven hoops.", "4f9d8f", true],
	"testpilot": ["By Hand", "Land on Mars without a rescue or a hull strike.", "54c598", true],
	"wake": ["Room for Two", "Get Nibs out of the exchange.", "347b76", false],
	"collect": ["Collect Call", "Send both unedited recordings.", "b76d43", true],
	"softly": ["Light on Your Feet", "Miss every sweep and live wire. No wrong taps or rescues.", "694780", true],
	"operator": ["Switchboard Operator", "Make all three delivery decisions.", "39668b", true],
	"originals": ["Chain of Custody", "Keep all four original recordings at Mission Control.", "715d94", true],
	"lodger": ["The Lodger", "Bring Gary to the desk.", "cb824b", false],
	"bellhop": ["Room Service", "Find Gary on your first try and return without a rescue.", "508d98", true],
	"vacancy": ["No Vacancy", "Settle the bill three ways.", "854753", true],
	"road_call": ["Still Here", "Answer the knocks on all three drives.", "c6a55a", true],
	"far_side": ["It's Only Us", "Bring the signal back to Nibs.", "5ca79e", false],
	"home_line": ["Party Line", "Splice the two private patches before replying.", "c99a61", true],
	"clearance": ["Headroom", "Cross both ways without a rescue.", "ba6663", false],
	"switchboard": ["All Circuits Busy", "Try all three answers at the dish.", "6488bb", true],
	"alarm": ["Good Listener", "Wake Buttons after the press conference.", "518477", false],
	"off_air": ["Off the Record", "Find all three private questions in one dream.", "e0c072", true],
	"forty_winks": ["Light Sleeper", "Get home without a rescue or choosing the copy.", "bd767f", false],
	"sleep_talk": ["Both Sides", "Hear every answer at the last microphone.", "728ccc", true],
	"night_desk": ["The Good Spoon", "Read the night log in the quarantine ward.", "dba449", true],
	"pretty": ["Case Closed", "Follow the bird back to the diner.", "d58a36", false],
	"witness": ["Solid Evidence", "Interview all four rocks on one trip.", "549492", false],
	"by_ear": ["Perfect Pitch", "Choose the right duct first and get out without a rescue.", "77a6c4", false],
	"flock": ["Three Little Birds", "Find all three ways to answer the bird.", "d3a256", true],
	"street": ["Open All Night", "Restore power to Main Street.", "b74e38", false],
	"fuse": ["Right First Time", "Light all three streets without a fault or rescue.", "338880", false],
	"counter": ["Lost Property", "Exchange all three claim checks.", "8a593c", true],
	"regular": ["The Usual", "Try all three replies at the counter.", "a27a42", true],
	"road": ["Are We There Yet", "Four miles an hour. A thousand miles.", "ae492c", false],
	"airborne": ["Four Miles an Hour", "Get all six wheels off the ground.", "c9772f", false],
	"passenger_off": ["Not in Service", "Shake something off the front of the truck.", "7d4a86", true],
	"window_shop": ["Just Looking", "Catch a shop dummy out of its window.", "b0a184", true],
	"posts": ["Green Lights", "Thread twelve gates on one trip.", "218975", false],
	"bodywork": ["Factory Finish", "Finish without a collision or rescue.", "44749d", true],
	"hitch": ["Room for One More", "Answer the hitchhiker both ways.", "9c8368", true],
	# the story
	"late": ["Past Your Bedtime", "Stayed up to see it go.", "3f6f9a", false],
	"awake": ["Next Question", "Stayed awake through a press conference. Most of it.", "2f7f7a", false],
	"seven": ["Hour Seven", "Launched. Was told nothing.", "dc5f22", false],
	"landing": ["Any Landing", "Got down. Fast.", "b5301f", false],
	"smallest": ["Smallest First", "Went into somebody else's ship.", "c08a2c", false],
	"letter": ["Open on Arrival", "Read the letter.", "6a7048", false],
	"left": ["Looked Left", "Saw it. It was lovely.", "d98a4a", false],
	"quiet": ["The Good Kind of Quiet", "Said nothing for longer than ever before.", "22304a", false],
	"bones": ["Mostly Rocks", "Flew, and then walked, and then waited.", "9a968c", false],
	"end_launch": ["Go for Launch", "Left without a word.", "dc5f22", true],
	"end_goodwill": ["Goodwill Ambassador", "Left the line open.", "2f7f7a", true],
	"end_dead": ["Dead Air", "Stayed. Planted something.", "6d8a4e", true],
	"end_neighbors": ["Good Neighbors", "Taught it to ask.", "8fd0c4", true],
	"four": ["All Four", "Chose everything, one at a time.", "f1ece0", true],
	"tapes": ["Twenty Voices", "Stopped for every one of them.", "8c6a4a", false],
	# inside the chapters
	"album": ["Photographs of Nobody", "Six lovely things, and somebody in the back of three of them.", "d9a22a", true],
	"kettle": ["Shh, Kettle", "Stopped every single thing in the cabin that makes a noise.", "6c6a66", true],
	"roof": ["You'd Have to Fly", "Read what's written in the roof.", "8c4038", true],
	"rides": ["Public Transport", "Rode all six of them.", "b7c98f", true],
	"points": ["Wrong Horn", "Changed the points without anybody noticing.", "b88a3e", true],
	"passenger": ["Passenger Eight", "Tuned in to all five stray signals.", "796b99", true],
	"morning": ["Good Morning, Probably", "Counted the crew. Counted again.", "dc7936", false],
	"untouched": ["Light Sleeper", "Got home without a bad reply or a rescue.", "356c77", false],
	"answers": ["Return to Sender", "Gave the eighth caller three different answers.", "73433e", true],
	# Off the Dial, the crossover
	"dial": ["Off the Dial", "Caught the Harbor Line home from Meridian, 1923.", "c47a3a", false],
	"number_please": ["Number, Please", "Put Kepler's call through without a wrong jack.", "8a6d4a", true],
	"request_line": ["Request Line", "Found all three request cards.", "b8913f", true],
	"midnight": ["Past Midnight", "Heard WMRD sign off all three ways.", "3f5f8f", true],
	# out in the Basin
	"flies": ["It Flies", "Went up.", "b5301f", false],
	"falls": ["It Falls", "Ran out of push a long way up.", "2a2622", true],
	"flags": ["Six Flags", "It's a country now.", "dc5f22", false],
	"nice": ["Five Nice Things", "Somebody finally looked at them.", "ffd98a", false],
	"hide": ["Three Places to Hide", "Four would've been showing off.", "e8c990", false],
	"rock": ["A Rock's Confidence", "Found the right one.", "a87858", false],
	"signs": ["Read the Sign", "All six. You're the only one.", "f2efe6", false],
	"leaves": ["They Know Who They Are", "Twenty leaves, home safe.", "7f9a63", false],
	"lunch": ["Meals on Heels", "Found Gary. Gave him beans.", "b7c98f", false],
	"seven_hats": ["Seven Hats", "Went out as every one of them.", "4fb3a5", false],
	"night": ["Radio On", "Stood out there in the dark, chatting.", "14100e", false],
	"rat": ["Bring Back Something Shiny", "Thirty things that weren't nailed down.", "c08a2c", false],
	"tank": ["Read the Label", "Made it do more than it says on the label.", "b5301f", false],
	"door": ["Knock Knock", "Opened a door to nowhere.", "276a66", true],
	"gnome": ["I Know That Gnome", "He got here before you did.", "b5402a", true],
	"gnomes": ["He's Been Here the Whole Time", "Found him in every single place he couldn't have been.", "3f6f9a", true],
	"homer": ["Home Run", "Touched them all, in order, in a space suit.", "f1ece0", true],
	"paddle": ["No Lifeguard on Duty", "Had a sit in the pool.", "3f6f9a", true],
	"leaf": ["It's Growing", "Didn't step on it.", "6d8a4e", true],
	"fall": ["Down's Easier", "Fell a very long way and walked off.", "9a968c", true],
	"pit": ["Hello Back", "Shouted down a hole. Got an answer.", "22304a", true]}

static func have(id: String) -> bool:
	return id in (Game.progress.get_or_add("patches", []) as Array)

static func count() -> int:
	return (Game.progress.get_or_add("patches", []) as Array).size()

static func give(id: String) -> void:
	if not ALL.has(id) or have(id):
		return
	(Game.progress.patches as Array).append(id)
	Game.save()
	Game.patched(id)
