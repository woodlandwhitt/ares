#!/usr/bin/env python3
"""Auditions. Every voice in ARES is invented from a written description; no real person's voice is copied. python cast.py MODEL_DIR OUT_DIR [who,who]
Writes OUT_DIR/<who>_<n>.pt (notes) for the judge to turn into sound and measure."""
import os, sys, torch
VOICES = {
	"ares": (["Middle-aged man, big booming chest voice, warm baritone, a ballpark mascot turned commander, a showman's grin in the voice, theatrical confidence",
		"Large, hearty, larger-than-life man, deep resonant voice, sports announcer energy, warm, proud, a little too confident"],
		"Okay! Everybody listen up, this is your commander speaking. We are doing great. I have a plan, it's a very good plan, and I'll tell you what it is as soon as I know."),
	"zebra": (["Dry, precise, deadpan voice, medium-low pitch, crisp consonants, clipped and unimpressed, like a safety inspector reading out a checklist, androgynous",
		"Deadpan woman with a low, level, matter-of-fact voice, dry wit, exact and slightly tired of everybody"],
		"I want it on the record that I read the manual. Twice. Page nine says do not press that button, and page ten is a list of the people who pressed it."),
	"kepler": (["Soft, airy, dreamy young adult voice, slow and wondering, gentle and breathy, full of quiet amazement, androgynous",
		"Gentle, faraway, daydreaming voice, tender and light, speaking slowly as if looking at the stars, a smile in it"],
		"Oh, look at that. The dust goes gold when the light comes through it. I know we're supposed to be running, but has anyone looked left?"),
	"buttons": (["Very sleepy middle-aged man, low gravelly mumble, half asleep, just been woken up, slow and slurred, gentle",
		"Drowsy, husky, raspy low voice, barely awake, mumbling, deadpan, lazy and warm"],
		"Mm. I wasn't asleep. I was resting my face. Somebody's calling us, and they sound a lot like us. I'm going back to bed."),
	"reg": (["Elderly gentleman, calm, dry, low velvety voice, like a kindly undertaker, unhurried, quietly amused, immaculate diction",
		"Old man with a deep, soft, slightly rasping voice, serene and macabre, a storyteller by a fire, very composed"],
		"Good news. He didn't suffer. The bad news is that he was already very busy at the time. Do sit down. You'll find the floor is extremely comfortable."),
	"nibs": (["Tiny, high-pitched, squeaky, frantic cartoon character, talking very fast, anxious, breathless, adorable",
		"Small, high, jittery young voice, speaking extremely quickly, nervous wreck, words tumbling out, wide-eyed"],
		"I packed for this! I packed for all of this! I've got three parachutes and a will, it's one will, but we can all sign it, there's room, I left room!"),
	"gary": (["Extremely slow, very deep bass voice, lazy, laid-back man, long drawn-out vowels, relaxed drawl, nothing has ever hurried him",
		"Big, slow, deep, mellow man with a heavy low voice, half a beat behind everyone, completely unbothered"],
		"Yep. I see it. It's a big planet. We'll get there when we get there."),
	# second auditions, for the three who weren't right the first time
	"ares2": (["Very deep, booming bass-baritone man, huge barrel chest, rich warm resonance, jovial ringmaster, speaking slowly and grandly to a crowd",
		"Deep-voiced big man in his fifties, warm and hearty, low pitch, proud and reassuring, like a beloved stadium announcer talking to children"],
		"Okay, everybody, listen up. This is your commander speaking. We are doing great. I have a plan. It's a very good plan."),
	"gary2": (["Very old, very slow man, super deep bass voice, speaking extremely slowly with long pauses between words, utterly relaxed",
		"Extremely low-pitched, slow, sleepy giant, a deep rumbling voice, each word drawn out, calm and gentle"],
		"Yep... I see it... It's a big planet... We'll get there... when we get there."),
	"nibs2": (["Extremely high-pitched tiny squeaky cartoon mouse, panicking, speaking very very fast, breathless, high voice",
		"Little chipmunk-like high voice, hyperactive, terrified, talking as fast as possible, squeaking with nerves"],
		"I packed for this! I packed for all of this! I've got three parachutes and a will, it's one will, but we can all sign it, there's room, I left room!"),
	"spokes": (["Polished, smooth middle-aged man, media-trained press spokesman, insincere warmth, confident broadcast voice",
		"Slick, charming politician's voice, male, rich and reassuring, every word rehearsed"],
		"Good morning, and thank you all for coming. I want to be very clear, there is absolutely nothing to worry about, and we will not be taking questions about it."),
	"reporter": (["Sharp, determined woman in her thirties, a journalist calling out a question across a press room, urgent and clear"],
		"Sir! Over here! Is it true that nobody on this crew was told where they were going, or why the last mission was never mentioned?"),
	"control": (["Mission control flight director, man in his forties, level, clipped, professional radio voice, calm under pressure"],
		"Copy that, all stations are go. Guidance is go. Retro is go. We are holding at T minus sixty and standing by for your mark."),
	"ship": (["Pleasant, perky, artificial female announcement voice, airline cabin recording, perfectly even, relentlessly cheerful"],
		"Welcome aboard. For your safety, please remain calm. If you are unable to remain calm, a member of staff will be calm on your behalf. Thank you."),
	"okafor": (["Exhausted woman in her forties, low, steady, quiet voice, speaking close to a recorder late at night, holding herself together"],
		"Day nineteen. The heater's holding. We drew lots for who sleeps by the door. I don't think any of us are really sleeping."),
	"crewman": (["Tired man in his thirties, hushed and shaken, recording a private log alone in the dark, close to the microphone"],
		"Day thirty-eight. I heard my own name on the channel this morning. I was the only one awake. I haven't told the others yet."),
	"marsh": (["Warm, brisk, good-humoured woman in her fifties, a ship's engineer, low alto voice, practical and motherly, a smile in it",
		"Hearty middle-aged woman, husky and kind, teasing, speaking close to a small tape recorder"],
		"Right, who's left the lid off the coffee? It's not a mystery, there are only six of us. I'll find out, and I'll be very disappointed. Dinner's nearly ready."),
	"pruitt": (["Calm ship's captain in his sixties, deep, even, gentle voice, patient, dry humour, old-fashioned radio manner",
		"Older man with a low, steady, fatherly voice, unhurried, precise, a little formal"],
		"This is Pruitt. Everything's running well, and everybody's in good spirits. I've been winning at chess, though I suspect they're letting me."),
	"delacroix": (["Cheeky young man in his twenties, light tenor voice, playful, grinning, quick, likeable",
		"Bright young man, friendly and mischievous, whispering a joke to a recorder, easy laugh in the voice"],
		"Okay, don't tell anybody, but I moved the clock forward ten minutes. Everybody's going to be so confused. I'm down in the hold if they ask."),
	"human": (["Frightened young woman, trembling, weak pleading voice, on the edge of tears, whispering for help"],
		"Hello? Is somebody there? Please, we've been waiting such a long time. It's so cold. Please don't leave us here."),
	# the backyard. These two are invented like all the rest
	"ian": (["Warm, easygoing American husband in his early thirties, friendly mid-range voice, gentle humour, a smile in it, relaxed on a summer evening in his own backyard",
		"Good-natured young father, soft American accent, mellow baritone, amused and kind, talking quietly to his wife"],
		"Well, that's another one gone. You know what? I had a good time anyway. Come and sit down, honey, the chair's still warm, and there's nobody else out here but us."),
	"shelby": (["Warm, quick-witted American wife around thirty, clear medium-low voice, gentle teasing humour, affectionate, relaxed on a summer evening",
		"Kind young American woman with a soft, smooth, slightly husky voice, dry wit, tender, talking quietly on the back porch"],
		"You two are as bad as each other, do you know that? It's a beautiful night. I'm not complaining. I'm only saying that one of us has to be up in the morning."),
	"ballgame": (["Old-time American baseball radio announcer, fast folksy patter, slightly nasal, tired but cheerful, end of a long game",
		"Folksy middle-aged radio sportscaster, quick rhythm, bright nasal tenor, a grin through bad news"],
		"High fly ball, way back, way back, and it's caught. Folks, I have been calling these games for nineteen years, and I have never seen anything quite like this. Stay tuned for the weather."),
	# the islands
	"mica": (["Quick, bright, earthy young woman, a gardener out of breath from paddling, warm giggle in the voice, chatty and practical",
		"Lively young countrywoman, husky and cheerful, talking over running water, friendly, a bit scatterbrained"],
		"Mind your boots, that's tomorrow's air you're standing on. The reeds like you. They don't lean over like that for just anybody, they never once did it for the postmaster."),
	"sedge": (["Very old woman, soft breathy hooting voice, dignified, long vowels, a grandmother on a cold morning, tender and stubborn",
		"Ancient, gentle old lady with a hollow, wavering, musical voice, slow and formal, listening for something far off"],
		"Who's there? Come into the light, dear, my eyes are only good for mice. I've rung these bells for sixty winters, and I have never once been answered by the right person."),
	"brass": (["Gruff, fussy little old man, nasal, clipped, clicking consonants, a harbour postmaster who disapproves of everybody",
		"Crabby, pinched, brisk elderly clerk's voice, sour and precise, secretly fond of his customers"],
		"Next! No, not you. You haven't got a ticket. Well, there's nobody else in the queue, so I suppose it is you. Parcels on the left, complaints in the sea."),
	"pip": (["Twitchy, paranoid young man, high raspy whisper, talking far too fast, conspiratorial, glancing over his shoulder",
		"Nervous, scratchy, quick-talking young man, half whispering gossip, jumpy, delighted by his own bad news"],
		"Did you hear that? No? Good, because I did it. Mostly. Listen, listen, don't say your name up here, it likes names. It's got four of mine already and I only ever had the one."),
}
if __name__ == "__main__":
	import engine as E
	path, out = sys.argv[1:3]; only = sys.argv[3].split(",") if len(sys.argv) > 3 else list(VOICES); N = 8
	os.makedirs(out, exist_ok=True); s = E.Speaker(path); rows = []
	for w in only:
		d, t = VOICES[w]
		for i in range(N):
			if not os.path.exists("%s/%s_%d.pt" % (out, w, i)): rows.append((w, i, {"text": "(%s)%s" % (d[i * len(d) // N], t), "most": 130}))
	rows.sort(key=lambda r: len(VOICES[r[0]][1]))
	for b in range(0, len(rows), 20):
		for (w, i, _), z in zip(rows[b:b + 20], s.say([r[2] for r in rows[b:b + 20]], cfg=2.2, seed=100 + b)): torch.save(z, "%s/%s_%d.pt" % (out, w, i))
		print(b, len(rows), flush=True)
	print("CASTDONE")
