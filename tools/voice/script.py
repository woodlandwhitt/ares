#!/usr/bin/env python3
"""The spoken script. Run it to write game/data/lines.json. One line per row: id | who | channel | mood | text.
channel: suit (inside the helmet, nobody else hears it), crew (the crew's radio), open (the open channel), pa (a ship speaker), tape."""
import json, os
S = """
# --- Chapter 2: That's a Win -----------------------------------------------------------------
m01|ares|suit|dazed|Okay. Okay. Eyes open. That's step one. Nailed it.
m02|ares|crew|bright|Everybody who's alive, say something reassuring.
m03|zebra|crew|flat|We crashed.
m04|ares|crew|patient|Something reassuring, Zebra.
m05|zebra|crew|flat|We have stopped crashing.
m06|nibs|crew|panic|I can feel my legs! Are you supposed to feel this many?
m07|kepler|crew|dreamy|There's a crack in the window. It looks like a little river.
m08|reg|crew|calm|Nobody is dead. I checked twice. I was surprised the second time, too.
m09|buttons|crew|sleepy|Mm. Are we there?
m10|gary|crew|slow|Yep.
m11|ares|crew|bright|My display says nominal. Everything's nominal, everybody.
m12|zebra|crew|flat|Commander, your seat is on fire.
m13|ares|crew|bright|Nominally.
m14|zebra|crew|flat|The hatch handle is in front of you. Page sixty-one says pull. Page sixty-two apologizes for page sixty-one.
m15|kepler|crew|awe|Oh. Oh, look at it.
m16|ares|crew|bright|Okay! We're alive. That's a win. That's a win, everybody.
m17|nibs|crew|panic|I kissed the ground. I'm going to be honest, there were no upsides.
m18|zebra|crew|flat|Before dark we need three things. Oxygen, oxygen, and oxygen. Three cylinders came loose in the crash.
m19|ares|crew|bright|My display says we have plenty.
m20|zebra|crew|flat|Look at the gauge on your wrist, Commander. The one with the needle. The needle doesn't care about your feelings.
m21|ares|crew|bright|One! Easy. I was born for this.
m22|zebra|crew|flat|You were hired from a baseball stadium.
m23|kepler|crew|dreamy|There's one up on the rocks. It's catching the light. It's the nicest one.
m24|reg|crew|calm|Jump. You weigh about a third of what you're used to. Landing is still landing.
m25|nibs|crew|panic|Two! Two is almost three! Three is almost four! Why am I still scared?
m26|gary|crew|slow|There's a gap.
m27|ares|crew|patient|How big a gap, Gary?
m28|gary|crew|slow|Yep.
m29|buttons|crew|sleepy|That's three. Good. I'd started picking who to share with.
m30|reg|crew|calm|He's moving. Some of that is bouncing.
m31|zebra|crew|flat|Bring them to the mast, then raise Mission Control. Somebody should tell them we're here.
m32|buttons|crew|sleepy|Somebody should ask them why they're not.
m33|ares|open|brave|Mission Control, this is Ares Actual. We are down. We are alive. We are not afraid.
m34|buttons|crew|awake|Did you hear that?
m35|zebra|crew|flat|Hear what?
m36|buttons|crew|awake|Nothing. It sounded like somebody listening.
m37|zebra|crew|flat|Commander. Who went for a walk?
m38|ares|crew|patient|Nobody. We've all been right here.
m39|zebra|crew|flat|Then whose boots are those?
m40|nibs|crew|afraid|Those are not our boots. Those are people boots.
m41|reg|crew|calm|The edges are soft. The dust has been at them. They're old.
m42|ares|crew|patient|How old?
m43|reg|crew|calm|Old enough that he isn't in a hurry.
m44|kepler|crew|awe|They go up the ridge. The sun's going blue. I didn't know it did that.
m45|nibs|crew|afraid|Why do they only go one way? Why are there no coming back ones?
m46|ares|crew|afraid|That's... that's not ours.
m47|zebra|crew|hushed|No. It's bigger. It's older.
m48|buttons|crew|awake|We're not the first ones here.
m49|nibs|crew|afraid|Then where'd the first ones go.
# hints and small talk
h1|zebra|crew|flat|The first cylinder is lying by the trench we made. You can't miss it. We didn't.
h2|zebra|crew|flat|The second is on top of the boulders. Climb the low ones first. That's not in the manual, it's just obvious.
h3|zebra|crew|flat|The third is across the crack. Run, then jump. In that order.
h4|zebra|crew|flat|The mast is beside the ship. It's the tall thing that isn't Kepler.
h5|zebra|crew|flat|Follow the boot prints, Commander. All of them go the same way.
t1|reg|crew|calm|I found an interesting bone. It was a rock. I'm keeping it.
t2|nibs|crew|panic|I'm not panicking! This is my regular voice now!
t3|kepler|crew|dreamy|There are two moons. One of them is in a hurry.
t4|buttons|crew|sleepy|Wake me if we get rescued. Or if we don't. Actually, just don't.
t5|gary|crew|slow|Nice out.
t6|zebra|crew|flat|There's no section on this. There's a section on parking.
b1|ares|crew|shout|Listen up, team! We are doing great!
b2|ares|crew|shout|Everybody! Thumbs up if you're breathing!
b3|ares|crew|shout|Rally! Rally! That's a baseball thing!
r1|nibs|crew|panic|I am rallied. I'm so rallied I might be sick.
r2|reg|crew|calm|I'd give us a B minus.
r3|kepler|crew|dreamy|You have a lovely big voice, Ares.
r4|buttons|crew|sleepy|Please don't do that while I'm asleep.
r5|gary|crew|slow|Yep.
q1|ares|crew|bright|What's next, Zebra?
q2|ares|crew|bright|How's everybody holding up?
q3|ares|crew|bright|Everything is under control.
w1|zebra|crew|sharp|Commander, your needle is in the red. Get to the ship.
w2|ares|crew|bright|My display says nominal.
# --- Deck C: the proof of the rule --------------------------------------------------------------
d01|nibs|crew|panic|Commander? I'm in the control booth. I came in through a duct. The duct was very clear that it was one way.
d02|ares|crew|bright|Hang tight, Nibs. I'm coming to get you.
d03|zebra|crew|flat|I'm at the outer hatch with the binder. One hundred and eighty-eight pages. I counted twice. Remember that number, Commander. It's the only thing on this ship I trust.
p01|human|pa|plea|Is anyone there? Please.
p02|human|pa|plea|Please. We can hear you.
p03|human|pa|plea|Don't go.
d04|ares|suit|afraid|That's a suit. That's just an empty suit.
d05|ares|suit|afraid|It stopped. It stopped when the voice stopped.
s01|ship|pa|chime|Medical bay. Please form an orderly line. Your health is important to someone.
s02|ship|pa|chime|Medical bay. The doctor will see you shortly. The doctor sees everyone eventually.
d07|ares|suit|afraid|Nominal. Nominal. Nominal.
d08|nibs|crew|panic|There's a tape player in the stores! I can see it on the camera! It records! I love it! I'd die for it! Not literally!
s03|ship|pa|chime|Fuse removed. Fuse removed. Please put it back.
d09|nibs|crew|panic|Commander? You've gone quiet. I don't like it when it's quiet. My mother used to say quiet is just loud that hasn't happened yet, and then she'd check the windows, and then we'd all check the windows.
d10|ares|crew|hushed|Nibs. Keep talking.
d11|nibs|crew|glad|Really? Nobody's ever said that to me.
d12|nibs|crew|panic|I can see you! I'm waving! There are three of them. They're not waving.
s04|ship|pa|chime|Cargo power, one of two. Thank you for your patience.
s05|ship|pa|chime|Cargo power restored. Have a productive day.
n1|nibs|crew|afraid|It's looking at me. It doesn't have a face, and it's looking at me.
n2|nibs|crew|panic|I'm fine! I'm fine, I'm just narrating!
n3|nibs|crew|afraid|There's one right under the window. Hello. Please don't.
n4|nibs|crew|panic|I'm counting them so I feel involved. Three. Three. Still three.
n5|nibs|crew|afraid|If I stop talking, I'll start thinking.
k1|nibs|crew|glad|So I packed three parachutes, and two of them are for the other parachute, because what if it gets scared, and then I packed a small one for me to hold.
k2|nibs|crew|glad|I made a list of everything that could go wrong, and then I made a list of everything that could go wrong with the list, and that one was longer.
k3|nibs|crew|glad|Did you know meerkats take turns on watch? I've been on watch since March. Nobody's relieved me. I don't think there's a schedule. I think it's just me.
a1|ares|crew|hushed|Nibs, keep talking.
a2|ares|crew|hushed|Tell me about the parachutes.
a3|ares|crew|hushed|Nibs. Hush.
a4|ares|crew|hushed|Quiet, buddy. Quiet.
a5|ares|crew|hushed|Open the shutter, Nibs.
v1|ares|open|shout|Hey! Over here! Big fella!
v2|ares|open|shout|Ladies and gentlemen, your attention, please!
d13|nibs|crew|panic|Opening! It's opening! It's very loud! I'm sorry!
s06|ship|pa|chime|Shutter opening. Please stand clear. Shutter opening. Please stand clear.
d14|nibs|crew|glad|I'm taking a duct out! It's a different duct! I have a good feeling about this one!
d15|nibs|crew|panic|There's no power! There are two breakers! One's on the east wall, and one's in the far corner, where I wouldn't go!
d16|ares|suit|afraid|Two hatches. Two Zebras. Okay. One of you counted the pages.
zf1|zebra_copy|pa|flat|Commander, it's Zebra. Page two hundred and twelve. Open the hatch.
zf2|zebra_copy|pa|flat|It's safe. Page two hundred and twelve. Open the hatch.
zr1|zebra|pa|flat|Commander, it's Zebra. I've been out here for nine minutes. Page sixty-one says pull, so pull.
zr2|zebra|pa|flat|If this is not Commander Ares, please disregard this message. If it is, pull.
d17|zebra|crew|flat|You're late. I wrote it down.
d18|ares|crew|afraid|Which one of you... never mind.
d19|zebra|crew|hushed|What do you mean, which one?
L1|crewman|tape|tired|Day forty. Somebody keeps leaving the channel open. Everyone says it isn't them. It's a small ship. It's one of us.
L2|crewman|tape|tired|Day forty-four. Pruitt called me from the hold and asked me to come down. Pruitt was standing next to me.
L3|crewman|tape|hushed|Day forty-six. We've stopped using the radio. We've stopped saying names. If you find this, don't play it out loud.
"""
NAMES = {"ares": "ARES", "zebra": "ZEBRA", "nibs": "NIBS", "kepler": "KEPLER", "reg": "REG", "buttons": "BUTTONS", "gary": "GARY",
	"human": "VOICE", "ship": "SHIP", "zebra_copy": "ZEBRA", "crewman": "RECORDING"}
out = {}
for l in S.strip().splitlines():
	if not l.strip() or l.startswith("#"): continue
	i, who, ch, mood, text = l.split("|", 4)
	assert i not in out, i
	out[i] = {"who": who, "name": NAMES[who], "ch": ch, "mood": mood, "text": text, "click": who not in ("human", "zebra_copy") and ch in ("crew", "open", "pa") and who != "ship"}
out["x1"] = {"who": "ares_copy", "name": "ARES", "ch": "pa", "mood": "cut", "text": "We are... afraid.", "click": False, "cut_from": "m33"}
p = os.path.join(os.path.dirname(__file__), "../../game/data/lines.json")
json.dump(out, open(p, "w"), indent=1, ensure_ascii=False)
print(len(out), "lines")
