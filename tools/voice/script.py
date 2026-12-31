#!/usr/bin/env python3
"""The spoken script. Run it to write game/data/lines.json. One line per row: id | who | channel | mood | text.
channel: suit (inside the helmet, nobody else hears it), room (out loud, helmets off), tv (on the broadcast), crew (the crew's radio), open (the open channel), pa (a ship speaker), tape."""
import json, os
S = """
# --- Before all of it: Past Your Bedtime. A backyard, nineteen fifty-something ---------------------
kid01|ballgame|tv|bright|And that's the ball game, folks. The home team loses again. That's eleven in a row. Drive home safe, everybody.
kid02|ian|room|calm|Well. Nobody got hurt. That's a win.
kid03|shelby|room|patient|Ian, honey. It's half past nine. He ought to be in bed.
kid04|ian|room|calm|He wants to see it go up.
kid05|shelby|room|flat|See what go up? There's nothing in the paper.
kid06|ian|room|calm|That's how you know it's a good one.
kid07|shelby|room|awe|Oh. Oh, Ian. Look at that.
kid08|ian|room|awe|There she goes. You see the light first. The noise has to walk.
kid09|shelby|room|hushed|Is there somebody in it?
kid10|ian|room|calm|Radio says there's no rocket.
kid11|shelby|room|flat|Well, somebody ought to tell the rocket.
kid12|ian|room|glad|My wife, ladies and gentlemen!
kid13|shelby|room|sharp|Ian, he's shaking.
kid14|ian|room|patient|He's not scared. He's excited! Aren't you, buddy?
kid15|shelby|room|quiet|You're allowed to be scared, Ares. It's very loud.
kid16|ian|room|patient|Hey. Look here. Thumbs up. That's how we'll know you're all right.
kid17|shelby|room|patient|Give him a minute.
kid18|ian|room|glad|There he is! Thumbs up!
kid19|shelby|room|quiet|Look at him. He'd go tomorrow, if somebody asked him.
kid20|ian|room|calm|Who's going to ask a lion?
kid21|shelby|room|patient|Come on in, both of you. It's only a star now. Bedtime, Commander.
kid22|ian|room|glad|Big voice, buddy! Big voice!
kid23|shelby|room|flat|The whole street heard that one.
kid24|ian|room|bright|Ha! They could use you down at the ballpark.
# --- Cold open: Next Question ---------------------------------------------------------------------
# Next Question. Cameras are rolling before the briefing begins.
hot01|spokes|room|control|Once that light goes red, nobody use the word expendable.
hot02|reporter|room|flat|It's been red for a minute.
hot03|gary|room|quiet|I landed her twice in training.
hot04|buttons|room|sleepy|Out of how many?
hot05|gary|room|calm|They were very specific. I'm to say twice.
hot06|spokes|room|smooth|He's just resting his eyes. He hears every word.
hot07|buttons|room|sleepy|Don't sell the good kidney, Reg.
hot08|reg|room|quiet|I said I'd ask first.
hot09|buttons|room|sleepy|Mum, you've got to move the car.
hot10|spokes|room|smooth|A lovely tribute to his mother.
hot11|buttons|room|awake|They're towing it, Mum. I can see them.
hot12|spokes|room|control|Thirty million people are watching you.
hot13|buttons|room|patient|Well, could you ask them to turn around?
hot14|gary|room|slow|I already did.
hot15|spokes|room|smooth|We're live in every time zone.
hot16|buttons|room|tired|Lovely. Find one where I'm awake.
hot17|nibs|room|quiet|Do we get to ask one?
hot18|spokes|room|smooth|Of course you do.
hot19|nibs|room|quiet|When do we get to come home?
hot20|zebra|room|whisper|Buttons. How long have we been live?
hot21|buttons|room|sleepy|Since he said expendable.
hot22|zebra|room|quiet|Good. Leave it on.
hot23|nibs|room|whisper|When did we volunteer?
hot24|kepler|room|quiet|He asked who wanted a window seat.
hot25|nibs|room|panic|I put both hands up. Am I going twice?
o01|spokes|tv|smooth|Good morning. In a time of division, this great nation needed a symbol of unity.
o02|spokes|room|smooth|So we asked ourselves, what says hope more than seven remarkable animals, volunteering to represent Earth, in space?
o03|spokes|room|smooth|The First Frontier Initiative is a goodwill mission for all mankind. And animalkind. Our lawyers asked me to say animalkind.
o04|spokes|room|smooth|They have trained for this their entire lives. In one case, for almost a week.
o05|spokes|room|smooth|The ship is the fastest ever built. It has been thoroughly tested, by which I mean, it exists.
o06|spokes|room|smooth|There is no risk. There is a form, and the form says there is no risk.
o07|spokes|room|smooth|And here is our communications officer. Buttons, is there anything you'd like to say to the people of Earth?
o08|buttons|room|sleepy|Mm. Hello, Earth.
o09|buttons|room|sleepy|Is this the bathroom?
o10|buttons|room|sleepy|Five more minutes.
o11|spokes|room|smooth|Wonderful. Wonderful. We have time for one question.
o12|reporter|room|sharp|Is it true the crew wasn't given full mission details before signing on?
o13|spokes|room|smooth|Next question.
o15|nibs|room|whisper|Buttons. Buttons. You're asleep. You're doing it standing up. How are you doing that?
o16|ares|room|whisper|Thumbs up, everybody. We practiced this.
o17|kepler|room|whisper|That light is so pretty. I've been looking right at it.
o18|reg|room|whisper|He has a good skeleton, that man. You can tell by the hands.
o19|zebra|room|whisper|Did anybody else read page forty?
o20|gary|room|slow|Is it lunch?
# --- Chapter 1: Go for What Now ---------------------------------------------------------------------
rig01|nibs|room|panic|Reg, if I press the red button, does the seat come out?
rig02|reg|room|calm|No. You do.
rig03|ares|room|patient|Who put you in charge of the safety demonstration?
rig04|reg|room|calm|Last fellow pushed the button.
rig05|buttons|room|sleepy|Gary, could you pull over?
rig06|ares|room|shout|We're doing eight thousand miles an hour!
rig07|buttons|room|sleepy|I didn't mean right this second.
rig08|ares|room|shout|I told you to go at the press conference!
rig09|buttons|room|awake|There were thirty million people watching, mate!
rig10|ares|room|shout|You just had a nap!
rig11|buttons|room|sleepy|And now I'm up. That's how naps work.
rig12|zebra|room|flat|And what's keeping you in the ship?
rig13|gary|room|slow|I'll hold on.
rig14|kepler|room|quiet|What if you let go?
rig15|buttons|room|awake|He's a sloth. They had to send his branch to flight school.
rig16|gary|room|slow|Passed before I did.
e01|kepler|room|dreamy|I want it on the record that I was told this capsule would be spacious.
e02|zebra|room|flat|I want it on the record that page forty of our contract says, in the event of mission failure, all personnel are considered...
e03|ares|room|patient|Zebra. Buddy. Nobody's reading page forty right now.
e04|nibs|room|panic|I read page forty. I read all the pages. I read the pages that weren't in the binder, which is a smaller number of pages than I expected there to be.
e05|gary|room|slow|We flying, or what?
e06|reg|room|calm|I brought sedatives for turbulence. Also for whoever asks too many questions.
e07|control|crew|control|Ares Actual, you are go for launch in T minus ten.
e08|buttons|room|sleepy|Go for what now?
e09|ares|room|bright|This is Ares Actual. The crew is ready to make history.
e10|buttons|room|sleepy|Mm. History.
e11|control|crew|control|Ten. Nine. Eight. Seven. Six. Five. Four. Three. Two. One.
e12|nibs|room|scream|Helmet! Gloves! Boots! Other boots! Parachute! Will! Snacks! Second will!
e13|ares|room|shout|This is fine! This is exactly how it felt in the simulator!
e14|zebra|room|shout|We didn't have a simulator!
e15|gary|room|slow|Yep.
e16|kepler|room|awe|Look at that. We're really doing it.
e17|zebra|room|hushed|Yeah. We are.
e18|ares|room|bright|Look at us. Seven professionals.
e19|reg|room|calm|Six. One of us fainted. I won't say who.
e20|nibs|room|panic|It was me! I'm back!
e21|nibs|room|afraid|Does anybody else hear the closet breathing?
e22|buttons|room|sleepy|That's my stuff.
e23|zebra|room|flat|How much stuff?
e24|buttons|room|sleepy|I need it for work.
e25|ares|room|bright|Why is it raining salad?
e26|buttons|room|awake|It's eucalyptus. It's medicinal. Don't waste it.
e27|zebra|room|sharp|It's in the vent. That's page twenty-two. It's in the vent!
e28|ship|room|chime|Air circulation has stopped. Please breathe less.
e29|gary|room|slow|Smells nice.
e30|reg|room|calm|We have about four minutes of good air. The bad air is also fine, briefly.
e31|nibs|room|panic|Which breaker? There are six breakers! I counted seven!
e32|ship|room|chime|That was the coffee maker.
e33|ship|room|chime|That was the other coffee maker.
e34|ship|room|chime|Horn.
e35|ship|room|chime|Air circulation restored. You may resume.
e36|ares|room|bright|Nice work, Zebra. I loosened it for you.
e37|zebra|room|flat|We smell like a cough drop.
e38|reg|room|calm|It's in the suits now. We'll smell like this for the rest of our lives.
e39|ares|room|bright|That's a long time!
e40|reg|room|calm|Is it?
e41|ares|room|brave|Mission Control, Ares Actual. Just wanted to say, thank you for this opportunity. We won't let you down.
e42|ares|room|patient|Mission Control?
e43|nibs|room|afraid|That's not the good kind of quiet. I know the good kind of quiet. This isn't it.
e44|reg|room|calm|Could be a routine blackout.
e45|zebra|room|sharp|There's no routine blackout in the flight plan. There's no anything in the flight plan past hour six.
e46|gary|room|slow|Hey, uh. We got a problem.
e47|ares|room|patient|Gary, we don't have time for...
e48|gary|room|slow|No, I mean, actual problem. Look.
e49|buttons|room|awake|Is that...
e50|ares|room|shout|Brace!
e51|nibs|room|scream|Brace!
e54|ares|room|shout|Gary! The big lever! The red one!
e55|gary|room|slow|I see it.
e56|nibs|room|scream|Could you see it faster?
e57|gary|room|slow|Nope.
e53|gary|room|slow|Got it.
e58|zebra|room|flat|Page twenty-two. Vent fault. Read it, do it, in that order.
e59|zebra|room|flat|That's a breaker. Not the breaker. A breaker.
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
s03|ship|pa|chime|Fuse removed.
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
a3|ares|crew|hushed|Hush now, Nibs.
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
# --- Chapter 3: Somebody Else's Ship ---------------------------------------------------------------
u01|ares|crew|bright|Okay! Who's small, brave, and already packed?
u02|nibs|crew|afraid|That's three different people.
u03|zebra|crew|flat|The gap is forty-one centimeters. That's one and a half Nibses.
u04|nibs|crew|panic|What's the half for?
u05|reg|crew|calm|Swelling.
u06|ares|crew|bright|In, find parts, out. It's a hardware store. It just happens to have crashed.
u07|zebra|crew|flat|There's one outer door. It has three latches, in three rooms. Somebody wanted all three to agree.
u08|kepler|crew|dreamy|The stars are very low tonight. It's like they're leaning in to listen.
u09|nibs|crew|panic|Why would you say that? Why would you say that right before?
u10|gary|crew|slow|I was gonna volunteer.
u11|buttons|crew|sleepy|If you find a bed, it's mine.
u12|ares|crew|patient|Nibs. You've got this. Thumbs up.
u13|nibs|crew|afraid|I'm in. It's dark. It's a duct. I have fourteen warnings, and they're all about the duct.
u14|zebra|crew|flat|Thirteen of those are you. Which one isn't blinking?
u15|nibs|crew|panic|None of them! One of them! One of them isn't blinking!
u16|zebra|crew|flat|Then that's the real one. Read it.
u17|nibs|crew|glad|I talk when I'm nervous. I also talk when I'm not, but nobody's ever been around for that.
u18|ares|crew|bright|How's it look in there, Nibs?
u19|nibs|crew|hushed|Like somebody left in the middle of a sentence.
u20|nibs|crew|hushed|There's a suit down there. In the hallway. It's standing up.
u21|ares|crew|bright|Great! Is there anybody in it?
u22|nibs|crew|afraid|It has very good posture.
u23|nibs|crew|afraid|The suit's here now. It was back there, and now it's here. It's looking up.
u24|reg|crew|calm|Perhaps there are two.
u25|nibs|crew|panic|How is that better? In what way is two better?
u26|nibs|crew|scream|That was the floor! That was the real one!
u27|zebra|crew|flat|Read the one that isn't blinking.
u28|nibs|crew|hushed|Six racks. Six hooks. No suits.
u29|reg|crew|calm|Six is a sensible crew. We're seven. We have a spare.
u30|nibs|crew|afraid|I see the latch. It's very high up. Everything's very high up.
u31|nibs|crew|glad|One! That's one latch!
u32|nibs|crew|panic|There's a fan. It's on. Why is it on? Who's it on for?
u33|zebra|crew|flat|Page ninety. The fans stop if something gets stuck in them. It doesn't say what.
u34|nibs|crew|glad|I packed for this. I packed for all of this.
u35|nibs|crew|afraid|That was my umbrella. It's a lot of umbrellas now.
u36|nibs|crew|glad|The will! It held! It's very thick! It's mostly about snacks!
u37|nibs|crew|panic|It's eating the parachute! It ate the parachute! It's full!
u38|nibs|crew|hushed|It's a kitchen. The table's set. Nobody ate.
u39|nibs|crew|afraid|There's notes everywhere. They were all in the same room, and they wrote it down.
u40|buttons|crew|sleepy|Sounds peaceful.
u41|nibs|crew|glad|Two! That's two latches!
u42|nibs|crew|hushed|I'm over the bunks. It's a three meter drop. I have a parachute.
u43|zebra|crew|flat|Nibs. It's three meters.
u44|nibs|crew|scream|Deploying!
u45|nibs|crew|afraid|It got me. The parachute got me.
u46|nibs|crew|panic|I still have the parachute's parachute! Deploying the parachute's parachute!
u47|nibs|crew|hushed|Somebody pushed all the beds against the door.
u48|nibs|crew|afraid|It's welded. From in here. They welded themselves in.
u49|nibs|crew|glad|Three! It's open! Can I come out now?
u50|ares|crew|bright|Even better. We're coming in!
u51|nibs|crew|afraid|That's not better.
u52|zebra|crew|flat|I've cut the doors. Page one hundred and four. I've waited my whole life for page one hundred and four.
u53|ares|crew|bright|Reg, have a look around. Tell us something nice.
u54|reg|crew|calm|I'll tell you something true.
u55|reg|crew|calm|Six hooks. Six names. Everything put back where it goes. Tidy people.
u56|reg|crew|calm|The lockers are broken. Broken outward.
u57|reg|crew|calm|Dust, in a line, to the door. Something was dragged. Or something was learning to walk.
u58|zebra|crew|flat|All six names are still signed in. Nobody went out.
u59|reg|crew|calm|All six suits were hung up and locked in. The locks were broken from the inside.
u60|ares|crew|bright|So, excellent suits.
u61|reg|crew|calm|Motivated suits.
u62|reg|crew|calm|Tape over the speaker. Tape over the microphone. Tape over the kettle, which is thorough.
u63|reg|crew|calm|The game stopped on white's move. White was winning. Nobody walks away from winning.
u64|reg|crew|calm|This is their page forty. Theirs has one more word than ours.
u65|zebra|crew|sharp|What's the word?
u66|reg|crew|calm|To.
u67|zebra|crew|hushed|To what?
u68|reg|crew|calm|That's where it's torn.
u69|buttons|crew|sleepy|I've had arguments. Nobody tapes the kettle.
u70|reg|crew|calm|They weren't angry. They're holding hands. They stopped talking because something kept answering.
u71|kepler|crew|dreamy|Maybe it was lonely.
u72|reg|crew|calm|The weld's on this side. It's good work. Whoever did it wasn't shaking.
u73|reg|crew|calm|Scratches in the floor. Six beds, moved in a hurry.
u74|reg|crew|calm|Don't answer it. That's what it says. The handwriting's very steady. That's the worst kind.
u75|reg|crew|calm|Count them again. I did.
u76|reg|crew|calm|Six people, holding one door shut. All six of them are in here.
u77|nibs|crew|afraid|Then who were they keeping out?
u78|reg|crew|hushed|Each other.
u79|zebra|crew|flat|There's one more door. End of the hall. This one's welded too.
u80|reg|crew|calm|It's welded from this side.
u81|ares|crew|bright|So they locked themselves out! Classic mistake. Open it up!
u82|nibs|crew|hushed|The light's on. Why's the light on?
u83|ares|crew|shout|Survivors! There are survivors!
u84|nibs|crew|glad|There's people! There's people! I brought enough snacks!
u85|kepler|crew|awe|They sound so close.
u86|gary|crew|slow|Huh.
u87|buttons|crew|awake|Somebody's calling us.
u88|reg|crew|calm|That door was welded to keep something in. And I looked for a heartbeat.
u89|ares|crew|patient|Reg. Buddy. It said please.
u90|reg|crew|calm|Yes. How nice.
u91|nibs|crew|afraid|Reg never says nice.
# --- Chapter 4: Open on Arrival ---------------------------------------------------------------------
g01|zebra|crew|flat|Day two. We're alive. I've written that down.
g03|zebra|suit|flat|It's been asking all night. Every nineteen minutes. I timed it.
g04|ares|crew|bright|Morning, everybody! Who slept?
g05|buttons|crew|sleepy|Mm. Me.
g06|nibs|crew|panic|I took the first watch! And the second watch! I took all the watches!
g07|ares|crew|bright|One out of seven! That's a start.
g08|zebra|crew|flat|Page thirty. When in doubt, count what you have. I'm in doubt.
g09|kepler|crew|dreamy|The sky's a different pink today. I don't think anyone else has ever seen this one.
g10|zebra|suit|flat|Air recycler. Page twenty-six. Three valves, three numbers.
g11|zebra|suit|flat|Exact. I like exact.
g12|zebra|suit|flat|That's over. Over isn't close. Start that one again.
g13|ares|crew|bright|Hey, it's humming! Did I fix it?
g14|zebra|crew|flat|No.
g15|zebra|crew|flat|The cargo list says six crates. I count five.
g16|buttons|crew|sleepy|There might be one under my stuff.
g17|zebra|crew|flat|How long has it been under your stuff?
g18|buttons|crew|sleepy|Since Earth. It was in the way.
g19|zebra|suit|flat|Thirty-eight calls since sunset. It says please. It never says a name.
g20|zebra|crew|flat|Open on arrival.
g21|ares|crew|bright|Arrival! That's us! We did that!
g22|nibs|crew|glad|Is it snacks? It might be snacks.
g23|gary|crew|slow|Could be lunch.
g24|zebra|crew|flat|It's got the Initiative's seal on it. We were supposed to read this yesterday.
g30|zebra|crew|hushed|To the crew. If you are reading this, you have landed safely.
g31|zebra|crew|hushed|This is not a goodwill mission. We are sorry we could not tell you.
g32|zebra|crew|hushed|A ship called Providence came here before you. There were six people on it.
g33|zebra|crew|hushed|They died violently. We don't know how. We don't know why.
g34|zebra|crew|hushed|Then we received a distress call. Somebody is still alive. You are the rescue.
g35|zebra|crew|hushed|We put your chance of success at under one percent.
g36|zebra|crew|hushed|Our page forty is in here. The signed one. It says, considered to have. Then there's a stamp.
g37|nibs|crew|hushed|We didn't volunteer.
g38|kepler|crew|hushed|Everybody was clapping.
g39|gary|crew|slow|They knew.
g40|zebra|crew|hushed|They knew before we sat down.
g41|buttons|crew|awake|It said open on arrival. I moved it.
g42|zebra|crew|hushed|It wouldn't have changed anything, Buttons.
g43|buttons|crew|awake|We'd have had a day.
g44|ares|crew|quiet|Okay. I'm going to go check on... I'm just going to go check.
g50|nibs|crew|hushed|I packed for everything that could go wrong. It already had.
g51|nibs|crew|hushed|You take the tape. I don't want to be the one who has it.
g52|kepler|crew|hushed|There's a photograph. Six people, smiling. Somebody told them the same thing.
g53|kepler|crew|hushed|The one on the end is looking at the sky. I'd have done that.
g54|reg|crew|calm|You'll want this for your binder. The last door was welded from our side. I did say so.
g55|reg|crew|calm|I left something out last night. The last door was welded from our side. To keep something in.
g56|zebra|crew|hushed|Thank you for telling me.
g57|gary|crew|slow|You can sit.
g58|gary|crew|slow|We're still here, though.
g59|ares|crew|quiet|Under one percent. How far under?
g60|zebra|crew|hushed|Point eight.
g61|ares|crew|quiet|Point eight. Okay. Thanks for not rounding it.
g62|zebra|crew|hushed|It doesn't say.
g63|ares|crew|quiet|You always know the number, Zebra. It's okay.
g64|ares|crew|quiet|I told everybody it was a win.
g65|buttons|crew|awake|I wrote down everything it said last night. It never asked who we are.
g70|zebra|suit|hushed|There isn't a page for this. So I'll write one.
g71|zebra|suit|hushed|They told us we were first. There were six people before us.
g72|zebra|suit|hushed|The call came from the radio room. The radio room was welded shut, with nobody in it.
g73|zebra|crew|hushed|The last heartbeat was on day fifty-two.
g74|zebra|crew|hushed|The distress call was sent on day sixty-three.
g75|kepler|crew|hushed|That's eleven days.
g76|reg|crew|calm|Nobody was alive to send it.
g77|zebra|suit|hushed|Those can both be true.
g78|zebra|suit|hushed|No. Two of these can't both be true. Look again.
g79|zebra|crew|hushed|Then who's been talking to us all night?
g80|ares|crew|quiet|Ask it something.
g81|nibs|crew|afraid|Please don't ask it something.
g82|zebra|open|flat|This is Zebra. Who am I speaking to?
g83|ares|crew|afraid|I didn't say that.
g84|zebra|crew|hushed|You did. Yesterday. When you called Mission Control.
g85|zebra|open|flat|How many of you are there?
g86|reg|crew|hushed|That's the tape. That's the woman on the tape.
g87|zebra|open|flat|What do you want?
g88|zebra|crew|hushed|That was me. That was just now.
g89|buttons|crew|awake|It's practicing.
g90|gary|crew|slow|It's off.
g92|zebra|suit|hushed|No. Listen to the voice, not the words.
# --- Chapter 5: Has Anyone Looked Left -----------------------------------------------------------------
j01|ares|crew|bright|Okay, Kepler! Big job! Up the ridge, find their antenna, point it at Earth, and call home!
j02|kepler|crew|dreamy|Which one's Earth?
j03|zebra|crew|flat|That's why we're sending the navigator.
j04|kepler|crew|dreamy|Oh. Right. That's me.
j05|nibs|crew|panic|Stay on the radio! The whole time! I want to hear you the whole time!
j06|kepler|crew|dreamy|Okay. I'll tell you everything I see.
j07|kepler|crew|dreamy|The parachute's all lit up from inside. You look like a lantern.
j08|buttons|crew|sleepy|Mm. It's warm in the lantern.
j09|reg|crew|calm|Kepler, if you pass any interesting bones, do pick them up.
j10|kepler|crew|dreamy|How will I know if they're interesting?
j11|reg|crew|calm|You'll want to keep them.
j12|kepler|suit|dreamy|Everyone keeps looking at the ground. The good part's up here.
j13|kepler|crew|dreamy|There's somebody standing over there. On the rise.
j14|ares|crew|bright|Is it one of us?
j15|zebra|crew|flat|Everyone's here. I just counted.
j16|kepler|crew|dreamy|They're very still. Maybe they're looking at the sunset.
j17|nibs|crew|afraid|Is it waving? Please say it's waving.
j18|kepler|crew|dreamy|No. Just standing.
j19|gary|crew|slow|I like sunsets.
j20|ares|crew|bright|Since when?
j21|gary|crew|slow|They take their time.
j22|kepler|crew|dreamy|This one's blue, Gary. The whole middle of it's blue.
j23|kepler|crew|dreamy|There's frost in the shadows. It only comes out when nobody's standing on it.
j24|kepler|crew|dreamy|There are two of them now.
j25|zebra|crew|sharp|Two what?
j26|kepler|crew|dreamy|Two people standing. The first one's closer. I didn't see it walk.
j27|zebra|crew|hushed|Kepler. Were you looking at it the whole time?
j28|kepler|crew|dreamy|No. I was telling you about the frost.
j29|kepler|suit|dreamy|Everything on this planet was built by somebody short.
j30|crewman|tape|bright|Marker one. If you can hear this, you're not lost.
j31|crewman|tape|bright|Marker two. Okafor hung the spoons. Don't take the spoons.
j32|crewman|tape|bright|Marker three. Watch the edge. Lovely view, though.
j33|crewman|tape|hushed|Marker four. I changed this one. Don't talk up here. Just don't talk.
j34|kepler|crew|dreamy|Somebody hung spoons on the marker. So it wouldn't be lonely.
j35|kepler|crew|dreamy|There's a dust devil down on the flat. It's dancing. It doesn't know anyone's looking.
j36|kepler|crew|dreamy|First star. It's blue. It's right over camp.
j37|kepler|crew|dreamy|There goes the little moon. It's always in such a hurry.
j38|ares|crew|bright|Kepler! Check in! How are we doing up there?
j39|ares|crew|bright|Kepler? You're doing great! Say something so I know you're doing great!
j40|nibs|crew|panic|Why isn't Kepler talking? Kepler always talks! Kepler talks in the airlock!
j41|kepler|crew|hushed|I'm okay.
j42|kepler|crew|dreamy|It's so pretty up here. You should see the edges of things.
j43|ares|crew|bright|There we go! Keep going! Keep left, or keep right, or whatever it is!
j44|kepler|crew|awe|Has anyone looked left?
j45|ares|crew|bright|There's a rock on our left. What have you got?
j46|kepler|crew|awe|The sun's going down, and it's blue. All the way round it. Like somebody left a window open.
j47|kepler|crew|awe|I can see camp. You're one little orange light. You look like the only thing that's home.
j48|kepler|crew|awe|I can see the big ship. It's so dark. It's like a hole somebody cut in the picture.
j49|buttons|crew|sleepy|Mm. Keep going. I've got my eyes closed.
j50|gary|crew|slow|Tell it slower.
j51|nibs|crew|hushed|I'd like to see it. I'd like to see it if somebody held on to me.
j52|kepler|crew|dreamy|I'll hold on to you, Nibs. Next time.
j53|zebra|crew|flat|There'll be a star chart on the antenna. Earth won't be on it.
j54|kepler|crew|dreamy|Why not?
j55|zebra|crew|flat|Earth moves. Stars don't. Find the one that isn't on the chart.
j56|kepler|suit|dreamy|No. That one's on the chart. It's always been there.
j57|kepler|crew|awe|There. That's everybody. That's everybody there ever was.
j58|ares|crew|bright|Mission Control! This is Ares Actual! We are doing great! Please come and get us!
j60|spokes|open|smooth|Thank you for calling the First Frontier Initiative. Our records show no crew at this location.
j61|spokes|open|smooth|If you believe you are a crew, please hang up, and try again from Earth.
j62|nibs|crew|hushed|Did it say there's no crew?
j63|kepler|crew|hushed|It's printing something. Vehicle, Ares Actual. Status, never. Then it runs out of paper.
j64|zebra|crew|hushed|Never what?
j65|kepler|crew|hushed|Zebra? There are four of them down there. They stopped when I stopped.
j66|zebra|crew|hushed|Stopped what?
j67|kepler|crew|hushed|Walking.
j68|zebra|crew|hushed|Kepler. Don't say anything else.
j69|kepler|crew|hushed|Okay.
j70|zebra|crew|sharp|There's a storm coming in. Get down from there. Don't answer me.
j71|ares|crew|bright|Is there a way down? Is it a slide? Tell me it's not a slide!
j72|kepler|suit|awe|It's a slide.
j73|ares|crew|bright|Kepler! It's Ares! We've got every light we own turned on! Walk at us!
j74|kepler|suit|awe|It's quiet up here. There's Earth. It's still right over camp.
j75|ares|crew|bright|Is there a big rock in front of you? Go right! Right at the big rock! You can't miss it!
j76|ares|crew|bright|Now left! Zebra says left! I also said left!
j77|ares|crew|bright|I can't see you! Come to the loud one! That's me! I'm not worried! I'm not worried at all!
j78|kepler|crew|hushed|Has anyone looked left?
j79|ares|crew|bright|Left? There's nothing on the left! It's dust! It's very nice dust!
j80|kepler|suit|hushed|That's not Ares.
j81|ares|crew|bright|There you are! I knew it! I wasn't worried! Was I worried?
j82|zebra|crew|flat|He hasn't put that lamp down once.
j83|nibs|crew|glad|You're back! You're so tall! I forgot how tall you were!
j84|kepler|crew|hushed|They move when we talk.
j85|ares|crew|hushed|When who talks?
j86|zebra|crew|hushed|Any of us.
j87|ares|crew|bright|Kepler? We've got the lights on! You can't miss it!
j88|nibs|crew|glad|Kepler! You're okay!
j89|zebra|crew|hushed|There wasn't a click.
j90|buttons|crew|awake|Kepler didn't say anything about the view.
j91|nibs|crew|panic|Kepler, are you wearing your tether?
j92|kepler|crew|dreamy|What would I tie it to?
j93|nibs|crew|panic|I don't know! Mars!
j94|ares|crew|bright|When we get home, I'm doing the seventh inning stretch for a whole inning.
j95|zebra|crew|flat|That's not how it works.
j96|ares|crew|bright|It's my stretch, Zebra.
j97|buttons|crew|sleepy|Does anyone else's helmet smell like lunch?
j98|reg|crew|calm|Mine smells of you, Buttons. We all do now.
# --- Chapter 6: The Good Kind of Quiet ---------------------------------------------------------------
n01|ares|room|bright|Helmets off! Smell that, everybody! That's indoors!
n02|zebra|room|flat|That's eucalyptus.
n03|ares|room|bright|That's indoor eucalyptus!
n04|zebra|room|flat|Tonight is Meal, Celebratory. It's grey.
n05|reg|room|calm|I like it. It tastes like waiting.
n06|nibs|room|panic|This is nice. Is this nice? What do we do when it's nice? I don't have a list for nice!
n07|gary|room|slow|You're in it.
n08|nibs|room|glad|You brought the hand? You packed the hand?
n09|ares|room|bright|Fourteen seasons I wore this hand! And I never said a word! You don't talk when you're wearing the hand. It frightens the little ones.
n10|zebra|room|flat|I would have paid to see that.
n11|reg|room|calm|Hold still, Commander, I'm counting. Fifty-eight. Fifty-nine. There, I've lost it. Nobody can count and talk. I've asked people to try.
n12|zebra|room|flat|Quiet hours begin at ten. Page ninety-seven. Nobody has ever observed them.
n13|kepler|room|dreamy|The storm's glowing a little. You can't see it with the lamp on.
n14|ares|room|patient|We like the lamp on, buddy.
n15|zebra|room|quiet|I put out seven.
n16|ares|room|quiet|Leave it out.
n17|ares|room|bright|You know what I'm doing when we get home? I'm going to walk up to my house, open the door, and just stand in it.
n18|reg|room|calm|In the doorway?
n19|ares|room|bright|In the doorway! All day long!
n20|buttons|room|sleepy|Mm. I'm having mine asleep.
n21|ares|room|bright|Buttons! You're missing dinner!
n22|buttons|suit|sleepy|Something's walking.
n23|buttons|suit|awake|It stops when they stop.
n24|buttons|suit|awake|That's not the wind.
n25|buttons|room|awake|There's people outside.
n26|ares|room|bright|People? What kind of people?
n27|buttons|room|awake|The empty kind.
n28|nibs|room|panic|How many? How many is it? Don't tell me! How many?
n29|zebra|room|flat|They can't hear us in here. They hear the radio. Nobody's on the radio.
n30|buttons|room|awake|Then what's that light?
n31|zebra|room|hushed|That's the comfort loop. Page one hundred and twelve. It puts the cabin on the air, so that the public can enjoy us.
n32|reg|room|calm|Since when?
n33|zebra|room|hushed|Since the launch pad.
n34|nibs|room|panic|I sing when I'm frightened! I've been singing for two days!
n35|gary|room|slow|It was nice.
n36|buttons|suit|sleepy|No switch. It just says, this is not a fault.
n37|buttons|suit|awake|There's a page folded up behind it, to stop a rattle. It's page forty. It says, been.
n38|zebra|room|flat|You can't turn it off. It's on the same breaker as the air.
n39|buttons|room|awake|Then everybody has to stop talking.
n40|ares|room|shout|Right! You heard Buttons! Quiet, everybody! Gary! Have you got that? Quiet!
n41|zebra|room|flat|You're doing it now.
n42|reg|room|calm|He's doing it louder.
n43|ares|room|bright|I'm being quiet! Is everybody seeing how quiet I'm being?
n44|ares|room|bright|Great quiet, everybody! Really great! Keep it going!
n45|ares|room|bright|Nobody panic! This isn't panic! This is my regular voice!
n46|ares|room|bright|I'll just say one thing about being quiet!
n47|ares|room|bright|Should we sing something? To keep the quiet going?
n48|ares|room|patient|I'd be fine if I had something to do with my hands.
n49|zebra|room|flat|Page sixty. In the event of visitors. Step one, offer them a brochure.
n50|zebra|room|flat|Step two. Do not offer them a second brochure.
n51|zebra|room|flat|There's quarantine. There's quilts. There's nothing under quiet.
n52|zebra|room|flat|The manual says to read it aloud. So I'm reading it aloud.
n53|zebra|room|flat|Quiet hours begin at ten. It isn't ten. I don't make the rules.
n54|zebra|room|flat|Step five. If the visitors are still there, see step two.
n55|reg|room|calm|Everybody's heart is going very fast. It's rather musical.
n56|reg|room|calm|Nibs, you're doing two hundred and ten. I didn't know they went up that high.
n57|reg|room|calm|Commander, you're perspiring. It's quite normal. It's landing on my foot.
n58|reg|room|calm|I'd be quiet if I had somebody to count.
n59|reg|room|calm|I'm only saying what I can hear. And I can hear all of you.
n60|kepler|room|dreamy|It's glowing again. The whole storm. Nobody's looking.
n61|kepler|room|dreamy|If somebody turned the lamp down, you'd all see it.
n62|kepler|room|dreamy|There's one right outside. It's got frost on it. It's pretty, if you only look at the frost.
n63|kepler|room|dreamy|I'd stop, but then who'd tell you?
n64|nibs|room|panic|Okay! I'm quiet! I'm so quiet! Listen to how quiet I am!
n65|nibs|room|panic|What if I sneeze? What if I need to sneeze for the rest of my life?
n66|nibs|room|panic|I've got fourteen warnings, and they all say quiet!
n67|nibs|room|panic|Is it working? Somebody tell me if it's working! Don't tell me!
n68|nibs|room|panic|I'm whispering! This is whispering!
n69|nibs|room|panic|It's not me! It's my mouth! It just goes!
n70|gary|room|slow|Got it.
n71|nibs|room|panic|What if the tape never comes off?
n72|nibs|room|panic|It came off! The tape came off!
n73|nibs|room|glad|It's minty! Is it supposed to be this minty?
n74|nibs|room|quiet|Everybody's looking at me.
n75|nibs|room|quiet|I can't. I'm sorry. I've tried, and it just comes out.
n76|nibs|room|quiet|So I'd better go and talk somewhere else.
n77|nibs|room|quiet|Don't say anything. You can't say anything. That's good. I couldn't do it if you said anything.
n78|nibs|room|quiet|Can I borrow this? I'll bring it back.
n79|nibs|suit|hushed|They're all looking at the door. I'm in the door.
n80|nibs|suit|hushed|Talk, and they come. Stop, and they stop. I can do one of those.
n81|nibs|crew|panic|Hello! Over here! It's me! I'm the loud one!
n82|nibs|crew|panic|I've got a list! It's everything that can go wrong! You'll want to walk while I read it!
n83|nibs|crew|panic|Number one. The door falls off. Number two. Somebody knocks, and we open the door.
n84|nibs|crew|panic|Number five. Gary falls asleep while he's flying. That already happened. It was fine.
n85|nibs|crew|panic|Number nine. We run out of beans. Number ten. We don't run out of beans.
n86|nibs|crew|brave|Number fourteen. Somebody gets lost, and everyone says we'll look in the morning.
n87|nibs|crew|brave|Number twenty. Ares finds out he's frightened. I think he'd be all right. I think he'd be better.
n88|nibs|crew|brave|Number twenty-one. Zebra gets to the last page, and there isn't an answer on it.
n89|nibs|crew|brave|Number twenty-six. Reg says I'm fine, and I can tell from how he says it.
n90|nibs|crew|quiet|Number thirty. Buttons doesn't wake up. Buttons always wakes up. I check. I check every night.
n91|nibs|crew|quiet|Number thirty-three. Kepler wanders off to look at something, and it's worth it.
n92|nibs|crew|quiet|Number thirty-three. I said that one out loud, and then it happened.
n93|nibs|crew|quiet|Number forty. Everyone's asleep, and nobody needs me to be awake. I wouldn't know how to do it.
n94|nibs|crew|quiet|That's the end of the list. I never got to the end before.
n95|nibs|crew|panic|Keep up! That's it! Mind the rocks!
n96|nibs|crew|brave|You're very good listeners. I don't usually get listeners.
n97|nibs|crew|panic|Still there? Of course you're still there! That's the whole trouble!
n98|nibs|suit|hushed|This is far enough. Ten seconds. Say something they'd like.
n99|nibs|tape|quiet|This is Nibs. Everything's fine. I'm talking. I'm still talking. Good night, everybody. Good night.
n100|nibs|suit|hushed|They like it. They really like it.
n101|nibs|suit|hushed|Now home. And don't say anything. Not one thing. Not even sorry.
n102|nibs|crew|panic|What was that?
n103|nibs|crew|panic|Sorry! Sorry!
n104|nibs|crew|panic|Nope! Nope nope nope!
n105|nibs|crew|panic|Is somebody there?
n106|nibs|suit|hushed|That's it. That's the end of the tape.
n107|nibs|suit|hushed|There's one that didn't come. It's got its head against the window. It's listening to them breathe.
n108|buttons|suit|awake|The tape's run out. That was the last of Nibs.
n109|buttons|suit|awake|That's Ares. Ares is right behind me.
n110|buttons|suit|awake|Nothing. It doesn't smell of anything at all.
n111|buttons|suit|awake|Kepler's over by the window. Listening to Kepler.
n112|buttons|suit|awake|That's Kepler. But there's nothing in it about how it looks out there.
n113|buttons|suit|awake|It's Nibs. And Nibs sounds fine.
n114|buttons|suit|awake|Nibs has never sounded fine.
n115|buttons|suit|awake|Nobody said anything that time.
n116|buttons|suit|awake|Eucalyptus. And tape.
n117|buttons|suit|awake|There's nobody in the glass.
n118|buttons|suit|awake|It's gone back out.
n119|buttons|suit|sleepy|I hear better with my eyes shut.
n120|buttons|suit|sleepy|Ares never talks when he's wearing the hand.
n121|buttons|suit|sleepy|Zebra will stop at ten. Not before.
n122|buttons|suit|sleepy|Reg can't count and talk.
n123|buttons|suit|sleepy|Kepler wants the lamp down.
# --- Small moments, and what you did coming back round ---------------------------------------------
v01|ares|crew|bright|I practiced a face for this morning. Is it working?
v02|zebra|crew|flat|It's very large.
v03|zebra|crew|flat|Commander. You're standing on page nine.
v04|ares|crew|bright|Is it a good one?
v05|zebra|crew|flat|It was.
v06|kepler|crew|dreamy|My shadow's gone all the way over to the rocks. It's been further than any of us.
v07|ares|crew|patient|Tell it to be back by dinner, buddy.
v08|nibs|crew|hushed|I checked on everybody last night. You sleep holding the binder. You were holding its hand.
v09|zebra|crew|flat|It doesn't have a hand, Nibs.
v10|buttons|crew|sleepy|I saved you the warm part of the ship, Commander.
v11|ares|crew|patient|That part's on fire, Buttons.
v12|buttons|crew|sleepy|Mm. That's why it's warm.
v13|reg|crew|calm|I can hear your heart from over here, Zebra. It's very tidy. I'd say it's alphabetical.
v14|zebra|crew|flat|Thank you, Reg.
v15|gary|crew|slow|I'm on my way.
v16|ares|crew|bright|On your way where, Gary?
v17|gary|crew|slow|Where's everybody going?
v20|ares|room|bright|Buttons! You were awake for the whole speech! On television!
v21|buttons|room|sleepy|Mm. Don't tell anybody. They'll want it again.
v22|nibs|room|panic|Buttons, you fell asleep on television! The whole planet saw you do it!
v23|buttons|room|sleepy|They looked tired, too.
v24|ares|room|bright|You told me point eight percent, Zebra! So what is it now?
v25|zebra|room|quiet|I'd have to round it up.
v26|ares|room|quiet|Zebra. You can tell me the number now.
v27|zebra|room|quiet|It was point eight.
v28|ares|room|bright|That's higher than I thought!
v29|reg|room|quiet|And a bird. A small one. They'd brought it all this way with them.
v30|kepler|room|quiet|Did it have a name?
v31|reg|room|quiet|I expect so. Somebody always names the bird.
v32|reg|room|calm|And I've a feeling I walked straight past somebody in there.
# --- Chapter 8: Ares Actual ---------------------------------------------------------------------------
a01|gary|room|slow|There's a light on.
a02|ares|room|glad|He says there's a light on! The ship's got a light on!
a03|zebra|room|flat|Page one hundred and eighty-eight. Leaving. It's the last page. It wants power, a crew, and one voice on the radio.
a04|ares|room|bright|Power! Crew! Voice! Those are all things we've got!
a05|reg|room|calm|The power goes to the horns, Commander. All of it. It has for thirty years.
a06|zebra|room|flat|The power goes to the horns. All of it. It has for thirty years.
a07|nibs|room|panic|And the suits are in the tunnel! All of them! And the tunnel comes out right by the ship!
a08|buttons|room|awake|And the suits are in the tunnel. And the tunnel comes out right by the ship.
a09|zebra|room|flat|They walk to whoever's talking. So we go round the outside, and we don't say a word. And somebody stays here, and talks.
a10|buttons|room|awake|That isn't a voice on the radio. That's bait.
a11|ares|room|brave|Well. I've got a big voice.
a12|zebra|room|quiet|You'd have to keep going till we're all aboard. You couldn't stop.
a13|ares|room|bright|Zebra. Buddy. When have I ever stopped?
a14|reg|room|calm|Your heart's going like a train, Commander.
a15|ares|room|bright|It's excited!
a16|nibs|room|quiet|You'll come straight after us. Say you'll come straight after us.
a17|ares|room|patient|Straight after. You won't even have time to miss me.
a18|kepler|room|dreamy|We'll save you the window.
a19|ares|room|brave|Thumbs up, everybody.
a20|ares|suit|quiet|Okay. Big room. Nobody in it.
a21|ares|suit|quiet|Power first. One thing at a time. That's what people say.
a22|gary|room|slow|Needle's on nothing.
a23|gary|room|slow|It's up a bit.
a24|gary|room|slow|Bit more.
a25|gary|room|slow|There it goes. It's humming.
a26|ares|suit|hushed|This one says horns. That's all of them. That's everybody's voices.
a27|gary|room|slow|They've stopped walking. All of them. They're just standing there.
a28|ares|suit|hushed|It's so quiet. I bet it hasn't been this quiet in thirty years.
a29|gary|room|slow|I think it's waiting for somebody to say something.
a30|ares|suit|brave|Okay. That's my cue.
b01|ares|open|shout|Ladies and gentlemen! Boys and girls! Suits of all ages!
b02|ares|open|bright|Welcome to the ballpark! It's a beautiful morning here on Mars!
b03|ares|open|bright|We've got a terrific crowd in today! There are six of you!
b04|ares|open|bright|Come on up! Don't be shy! There's plenty of room up here!
b05|ares|open|bright|There's one! Hello! Great climbing! Look at those hands!
b06|ares|open|bright|Who's come a long way today? Everybody! Everybody's come a long way!
b07|ares|open|bright|This is the part where I dance. I'm not going to dance. You'll have to picture it.
b08|ares|open|bright|I do eleven minutes before the game, and three at the stretch. So that's it. That's the whole act.
b09|ares|open|quiet|Okay. I'm out of material. Don't go anywhere.
b10|ares|open|quiet|I never talked at work. Fourteen seasons. You don't, in the suit. I just waved.
b11|ares|open|quiet|We were terrible. We never won anything. I was the best thing about us, and I was a lion in a lion suit.
b12|ares|open|quiet|There was a kid in section nine who cried every time I came near. He came back every summer. He'd stand a little bit closer.
b13|ares|open|quiet|Last season, he shook my hand. It took him fourteen years. He said, I'm not scared of you any more.
b14|ares|open|quiet|I wanted to say, how did you do that? But you don't talk, in the suit.
b15|ares|open|quiet|Then they asked me if I'd like to go to space. There wasn't a test. There was a photograph.
b16|ares|open|quiet|My crew think I know what I'm doing. I've never said so. I just say everything's great, and I say it loudly.
b17|ares|open|quiet|There's something I ought to tell them. I keep nearly doing it.
b18|ares|open|quiet|Anyway. You've been a terrific crowd.
a31|gary|room|slow|That's Zebra.
a32|gary|room|slow|That's Kepler. Mind the door. That was Kepler.
a33|gary|room|slow|That's Reg. He's brought the rocks.
a34|gary|room|slow|That's Buttons. Somebody's carrying Buttons.
a35|gary|room|slow|That's Nibs. Nibs ran.
a36|gary|room|slow|That's everybody. Except you.
a37|ares|suit|whisper|Excuse me. Sorry. Lovely crowd. Excuse me.
a38|ares|suit|hushed|Down the ladder. Don't say anything. You can do that. You did it for fourteen seasons.
a40|ares|suit|hushed|Follow the wire. Gary walked this. The whole way, with nobody talking.
a42|ares|open|glad|Mission Control? Is that you? This is Ares Actual! We're alive!
a43|ares|open|bright|Can you send somebody? Can you send anybody?
a44|ares|open|quiet|Who am I talking to?
a45|ares|open|quiet|What happened to the first crew?
a46|ares|suit|hushed|It didn't click.
a47|ares|suit|hushed|That's not them. That's just what they sound like.
a50|ares|suit|quiet|There she is. And the light's on.
a51|nibs|room|panic|Don't open it! Don't open it! There's two of him!
a52|buttons|room|awake|Don't open it. There's two of him.
a53|ares|crew|bright|It's me! It's Ares! Open up, everybody!
a54|ares|crew|bright|Everything's fine! It's great out here!
a55|ares|crew|bright|Ask me something! Anything! Ask me something only I'd know!
a56|zebra|room|flat|It's heard everything we ever said. There isn't a question.
a57|buttons|room|awake|One of them's Ares. The other one's just what Ares sounds like.
a58|zebra|room|flat|Ours is never frightened. That's how you tell. If he says he's frightened, it isn't him. I wrote it down.
a59|ares|suit|quiet|Oh, Zebra.
a60|ares|crew|quiet|Okay. Here's something it's never heard.
a61|ares|crew|afraid|I'm afraid. I'm really afraid. I've been afraid since they shut the door on the launch pad.
a62|ares|crew|quiet|I was afraid at the ballpark. That's why I liked the suit. It's already got a smile on it.
a63|ares|crew|quiet|We crashed, and you all looked at me, and I didn't know what to say. So I said it was a win.
a64|ares|crew|afraid|I don't know if this ship works. I don't know what I'm doing. I never have. I'd just like to come in.
a65|zebra|room|quiet|He never says that. That's the one thing he never says.
a66|buttons|room|awake|It clicked.
a67|zebra|room|quiet|What did?
a68|buttons|room|awake|At the end. The other one doesn't click.
a69|nibs|room|hushed|What if it's learned how to click?
a70|zebra|room|quiet|Open the shutter. And nobody say anything.
a71|zebra|room|quiet|Nobody's talking. They can't move when nobody's talking.
a72|gary|room|slow|That's him.
a73|zebra|room|sharp|Open the door. Open the door!
a80|buttons|room|awake|You said you were frightened.
a81|ares|room|quiet|I am.
a82|nibs|room|quiet|Me too. All the time.
a83|kepler|room|dreamy|I'm a bit frightened. It's still very pretty, though.
a84|reg|room|calm|I'm not, as a rule. But I'd like to be included.
a85|gary|room|slow|Same.
a86|zebra|room|quiet|There's nothing in the binder about being frightened. I looked. I thought it was only me.
a87|ares|room|quiet|So that's everybody. Well. That's a win.
a88|nibs|room|hushed|That was number twenty.
a89|ares|room|quiet|What was?
a90|nibs|room|quiet|On my list. Ares finds out he's frightened. I said you'd be better. You're better.
a91|nibs|room|panic|There are six seats! There are six seats, and there's seven of us!
a92|gary|room|slow|I can stand.
a93|zebra|room|flat|Gary. You're the pilot.
a94|gary|room|slow|I'll stand at the front.
a95|zebra|room|quiet|There are six seats. So that's enough. I wish it wasn't.
a96|zebra|room|flat|There's a plate on the wall. It's page forty. The whole thing. Somebody had it engraved.
a97|zebra|room|quiet|In the event of mission failure, all personnel are considered to have never been launched.
a98|gary|room|slow|I remember being launched.
a99|buttons|room|sleepy|I slept through it. But I was there.
a100|ares|room|quiet|Zebra? Did you just tear a page out?
a101|zebra|room|flat|It's a hundred and eighty-seven pages now. It reads better.
f01|spokes|open|smooth|Ares Actual, this is Mission Control. How wonderful to hear your voice.
f02|buttons|room|awake|That clicked. That's really them.
f03|spokes|open|smooth|We've been listening since the launch pad. The public has been so moved.
f04|spokes|open|smooth|We understand that you're coming home. Nobody has before. We've had to make a form.
f05|spokes|open|smooth|There's just one thing. Please leave your line open, the whole way back.
f06|spokes|open|smooth|There is no risk. There is a form, and the form says there is no risk.
f07|spokes|open|smooth|Next question.
f08|spokes|open|smooth|Wonderful. Wonderful.
f09|spokes|open|smooth|Is there anything you'd like to say to the people of Earth?
f10|ares|room|hushed|That's what the other one said. That's word for word what the other one said.
f11|reg|room|calm|I'd rather hoped it was the other one.
f12|gary|room|slow|I liked the other one better.
f13|ares|open|quiet|What happened to the first crew?
f14|ares|open|quiet|Did you know? When you shut the door, did you know?
f15|ares|open|quiet|There's something here, and it listens. What if it follows us home?
f16|spokes|open|smooth|We felt you'd want to find that out together.
f20|zebra|room|flat|There's a switch for the line. Open, or shut. If it's open, that thing hears us go. And it hears where.
f22|kepler|room|dreamy|We could stay. There's air in the big hall. You could grow things.
f23|buttons|room|sleepy|Or we could stay. There's air in the big hall. I've got leaves.
f24|nibs|room|hushed|Or we could go, and shut it, and not say a word the whole way. I could do that. I did it for two minutes once.
f25|zebra|room|quiet|Or we could go, and shut it. Not a word, the whole way. And nobody would know we were coming.
f26|gary|room|slow|It only wanted somebody to talk to.
f27|ares|room|quiet|It's my call, isn't it?
f28|zebra|room|quiet|You're Ares Actual.
f29|ares|room|brave|Okay. Okay. I'm Ares Actual.
f30|nibs|room|panic|Where's Gary? He was standing at the front! He was right there!
f31|reg|room|calm|He went back down. He said it was rude to leave without saying goodnight.
f40|spokes|open|smooth|Ares Actual, if you close that line, we won't be able to hear you come home.
f41|ares|room|quiet|Nobody goes. And nobody calls. We turn it all off.
f43|spokes|room|smooth|They never left us. That's the official position.
f44|nibs|room|quiet|This is the good kind of quiet.
f45|buttons|room|sleepy|This is the good kind of quiet.
f46|ares|room|quiet|So what do we do now?
f47|gary|room|slow|You're doing it.
f50|ares|open|brave|Mission Control, this is Ares Actual. We are go for launch.
f51|nibs|room|glad|We're doing it! We're going home! We're really going home!
f52|buttons|room|sleepy|Mm. We're going home.
f53|ares|room|quiet|I didn't say that.
f54|spokes|room|smooth|So we asked ourselves, what says hope more than seven more remarkable animals?
f55|reporter|room|sharp|Is it true that the last crew only ever says things they've said before?
f60|gary|crew|slow|Evening.
f61|gary|crew|slow|Yep.
f62|gary|crew|slow|Don't mind if I do.
f63|gary|crew|slow|This one?
f64|gary|crew|slow|Nope. You've got to ask.
f65|gary|crew|slow|No. You say, may I.
f66|gary|crew|slow|There you go. May you what?
f67|gary|crew|slow|Sure.
f68|gary|crew|slow|That's all it is.
f69|ares|crew|hushed|Gary? Are you okay?
f70|gary|crew|slow|We're just talking.
f71|zebra|crew|quiet|It asked. It's never asked.
f72|nibs|crew|hushed|There isn't a page for this.
f73|zebra|crew|quiet|So I'll write one.
f74|gary|crew|slow|We've got to go now. Goodnight.
f75|buttons|crew|awake|It clicked.
tp1|delacroix|tape|bright|Delacroix, in the hold. The bird's learned my name. It says it all night long. Marsh says the bird's been asleep since Tuesday.
tp2|pruitt|tape|calm|This is Pruitt. I've put the horns on a lever of their own. They're for music, Friday nights. I'd like it written down that they were for music.
tp3|marsh|tape|bright|Marsh here. Somebody asked me for the soup recipe last night, over the radio. I said, who's this? And it said, who's this?
tp4|okafor|tape|tired|We could go. There are six seats, and it's ready. But it would hear us leave. And then it would know where we live.
tp5|crewman|tape|tired|This is Hale. If you're real, take the ship. It's a good ship. Somebody ought to go home in it.
# --- Chapter 7: Interesting Bones -----------------------------------------------------------------------
q01|ares|room|hushed|Okay. Helmets together, everybody. If they're touching, we can talk, and none of it goes on the air.
q02|zebra|room|flat|Page sixty-one. It's filed under dancing.
q03|ares|room|hushed|Reg. There's a door. I need somebody who isn't bothered by what's behind doors.
q04|reg|room|calm|I'm very rarely bothered.
q05|nibs|room|whisper|If you see something, don't tell me. Tell Zebra. Zebra can write it down where I can't see it.
q06|kepler|room|dreamy|If you see something nice, tell me.
q07|buttons|room|sleepy|Mm. Whose head is this?
q08|gary|room|slow|Take your time.
q09|zebra|room|flat|There's another ship on the drawings. A small one, for leaving in. It's on the far side of this one.
q10|reg|suit|calm|The needle's gone up. That can't be right.
q11|reg|suit|hushed|There's air in here.
q12|reg|suit|calm|Thirty years old, and nobody's used it.
q13|reg|suit|hushed|I haven't had the room since Earth.
q14|reg|suit|glad|Oh.
q15|reg|suit|glad|Oh, there you are.
q16|reg|suit|calm|People ask what vultures are for. It's this.
q17|reg|suit|glad|Ha!
q18|reg|suit|calm|An interesting bone. It's a rock.
q19|reg|suit|calm|A rock. A good one.
q20|reg|suit|calm|Also a rock.
q21|reg|suit|calm|I have high hopes for this one. No. Rock.
q22|reg|suit|calm|Eleven rocks. I'm keeping all of them.
q23|reg|suit|hushed|This one isn't a rock. It's a bird. They'd brought a bird with them.
q24|reg|suit|hushed|Hello, small one. You'd have liked it in here.
q25|reg|suit|calm|There's a ship on the other side, standing up. That's the one for leaving in.
q26|reg|suit|hushed|There's somebody talking. Under the floor.
q27|reg|suit|calm|No air down there. That's a pity. I was only just getting started.
q28|reg|suit|hushed|So this is where they walk to.
q29|reg|suit|hushed|Six helmets. All facing one another.
q30|reg|suit|calm|They're not all talking at once. They're taking turns.
q31|reg|suit|hushed|Every question's got an answer. It's gone through everything they ever said, and found them all answers.
q32|reg|suit|hushed|All but the last one.
q33|reg|suit|hushed|That's the call. That's where it got the words. She was talking to her children.
q34|reg|suit|hushed|Six people stopped talking, all at once. So it came to find out why.
q35|reg|suit|hushed|It opened them up. Very carefully. It was looking for where the voices were kept.
q36|reg|suit|hushed|And it couldn't find them. So it kept the ones it had.
q37|reg|suit|calm|It isn't cruel. It just can't bear it when nobody answers.
q38|reg|suit|hushed|It's laid more places. Three. Four. Six more.
q39|reg|suit|hushed|One of them's very tall. One of them's on a box.
q40|reg|suit|calm|Six more. But there are seven of us.
q41|ares|crew|hushed|Reg. It's been nine minutes. Say something.
q42|reg|suit|hushed|They've stopped. They're all facing the ladder. That's where he's standing.
q43|reg|crew|calm|I'm here, Commander. I've found out where they go.
q44|reg|crew|calm|There's a sort of a tunnel. It plays them old voices, so they never stop walking. It put their helmets in a ring, so they could talk to one another.
q45|reg|crew|calm|It opened up the first crew to find out where the voices went. It has laid six more places. They're for us.
q46|ares|crew|afraid|Reg, get out of there. That's an order. That's a real one.
q47|reg|crew|calm|One more thing. It isn't angry. I'd like somebody to know that. It's the loneliest thing I ever saw, and it's only ever been talked at.
q48|reg|crew|calm|Rocks, Commander. Very interesting ones. Do stop calling.
q49|reg|crew|calm|I'm coming up.
q50|reg|suit|hushed|It's quite all right. They only want to hear it.
q51|reg|suit|calm|Three knocks. That's yes.
q52|zebra|room|flat|That's a tunnel two hundred and forty feet long, and all of them are in it. And the other ship's at the far end.
q53|zebra|room|flat|It can't hear a wire. If somebody takes one across, we can talk all we like, and none of it's on the air.
q54|ares|room|brave|I'll go. I'm the commander.
q55|reg|room|calm|It's laid a place for you, Commander.
q56|zebra|room|flat|Reg said there were six places. One of them's yours.
q57|gary|room|slow|Not for me, though.
q58|ares|room|quiet|What?
q59|gary|room|slow|Six places. It doesn't know I'm here. By the time I've said anything, everybody's stopped listening.
q60|ares|room|quiet|Then nobody talks. Not one word, not from any of us, till Gary's all the way across.
q61|kepler|room|dreamy|Not even good luck?
q62|buttons|room|awake|Not even good luck?
q63|ares|room|quiet|Not even good luck.
q64|gary|suit|slow|Okay.
q65|gary|suit|slow|Night.
q66|gary|suit|slow|Excuse me.
q67|gary|suit|slow|Nobody's sitting there.
q68|ares|room|quiet|Gary? It's Ares. This is the wire. Are you there?
q69|gary|room|slow|Yep.
q70|ares|room|glad|He's there! He's across! Gary's across!
q71|kepler|room|awe|Oh. It's standing up. It's just been standing there, all this time.
q72|zebra|room|flat|Page forty's in the door. There's another word on it.
q73|reg|room|calm|That's the nicest thing I've ever heard anybody say to a dead man.
q74|gary|room|slow|He asked.
q75|reg|suit|hushed|They're coming this way. All of them.
q76|reg|suit|hushed|Quiet now. They don't know I'm here until I say so.
q77|buttons|room|awake|What did you find?
q78|reg|room|calm|Rocks. And I lied to the Commander about the rocks.
six1|crewman|tape|tired|Lights out. Goodnight, Marsh. Goodnight, Pruitt. Goodnight, everybody. Somebody say it back.
six2|marsh|tape|bright|Is this on? Dinner's at seven. Who's got the good spoon? I know one of you's got it. Goodnight, then.
six3|pruitt|tape|calm|This is Pruitt. All's well. It's your move, Delacroix. It's been your move since Tuesday.
six4|delacroix|tape|bright|I've got it. I've got the good spoon. Don't tell Marsh. I'm in the hold, if anybody wants me.
six5|okafor|tape|quiet|We're all in here. Come and sit down. I saved you a chair.
six6|human|tape|glad|Hello? Is anyone there? It's me! Please put your brother on. We can hear you. We can hear you both, singing. No, don't go. I've got two more minutes.
y1|okafor|tape|tired|Day thirty-one. Marsh rigged the outer door so it takes three of us to open it. So that none of us can be talked into it.
y2|okafor|tape|hushed|Day fifty-two. We're all in here. All six. So please, whatever it says, whoever it sounds like. We're in here.
L1|crewman|tape|tired|Day forty. Somebody keeps leaving the channel open. Everyone says it isn't them. It's a small ship. It's one of us.
L2|crewman|tape|tired|Day forty-four. Pruitt called me from the hold and asked me to come down. Pruitt was standing next to me.
L3|crewman|tape|hushed|Day forty-six. We've stopped using the radio. We've stopped saying names. If you find this, don't play it out loud.

# --- The Basin: a day nobody wrote down ------------------------------------------------------------
ba01|ares|crew|bright|Ladies and gentlemen. It flies.
ba02|zebra|crew|flat|It's two fire extinguishers and a harness. It falls, slowly, after going up.
ba03|nibs|crew|panic|I've tested it! I've tested it by looking at it!
ba04|gary|crew|slow|Goes up. Comes down.
ba05|reg|crew|calm|Everything does, in the end.
ba06|ares|crew|bright|What's for dinner, Zebra?
ba07|zebra|crew|flat|Beans.
ba08|ares|crew|bright|And what was for lunch?
ba09|zebra|crew|flat|Beans, but earlier.
ba10|kepler|crew|dreamy|I've named that hill.
ba11|zebra|crew|flat|That hill has a number.
ba12|kepler|crew|dreamy|It's called Susan now.
ba13|reg|crew|calm|She does look like a Susan.
ba14|nibs|crew|panic|Did anybody lock the door? Did anybody lock the front door?
ba15|zebra|crew|flat|We're on Mars, Nibs.
ba16|nibs|crew|panic|That isn't a yes!
ba17|ares|crew|bright|Buttons! Status report!
ba18|buttons|crew|sleepy|Horizontal.
ba19|ares|crew|bright|Does anybody know a song?
ba20|gary|crew|slow|Yep. I know one.
ba21|ares|crew|patient|Gary? Are you going to sing it?
ba22|gary|crew|slow|You said know.
ba23|zebra|crew|flat|There are leaves in the water tank.
ba24|buttons|crew|sleepy|That's tea.
ba25|zebra|crew|flat|There are leaves in the binder.
ba26|buttons|crew|sleepy|That's a bookmark.
ba27|zebra|crew|flat|There's a leaf in my helmet. I'm wearing the helmet.
ba28|buttons|crew|sleepy|Is it a good one?
ba29|reg|crew|calm|I've found a very interesting bone.
ba30|zebra|crew|flat|It's a rock, Reg.
ba31|reg|crew|calm|You haven't even seen it.
ba32|zebra|crew|flat|Is it a rock?
ba33|reg|crew|calm|It has a rock's confidence.
ba34|nibs|crew|panic|I've updated the will. Everybody gets something.
ba35|ares|crew|patient|Nobody's dying, Nibs.
ba36|nibs|crew|panic|You get the good parachute.
ba37|ares|crew|bright|How good?
ba38|kepler|crew|dreamy|If I stand on my toes, I can see tomorrow.
ba39|nibs|crew|panic|What does it look like? Is it bad?
ba40|kepler|crew|dreamy|It's orange.
ba41|ares|crew|bright|I'm giving everybody a thumbs up!
ba42|zebra|crew|flat|We can't see you, Commander.
ba43|ares|crew|bright|It's still up!
ba44|ares|crew|bright|Gary! Where are you?
ba45|gary|crew|slow|I'm on my way.
ba46|ares|crew|patient|You left on Tuesday.
ba47|gary|crew|slow|Nearly out the door.
ba48|zebra|crew|flat|Here is the weather. Dust. And here is tomorrow's weather. See today.
ba49|buttons|crew|sleepy|Somebody's snoring on channel two.
ba50|nibs|crew|panic|That's you, Buttons! That's you!
ba51|buttons|crew|sleepy|It's very good.
ba52|reg|crew|calm|I weigh a third of what I used to.
ba53|kepler|crew|dreamy|You look lovely, Reg.
ba54|reg|crew|calm|I look like soup, dear.
ba55|nibs|crew|panic|One of the parachutes is missing!
ba56|zebra|crew|flat|You're wearing it.
ba57|nibs|crew|panic|Oh. Oh no. Then there's two missing!
ba58|ares|crew|bright|I once got eleven thousand people to do a wave!
ba59|zebra|crew|flat|In which direction?
ba60|ares|crew|bright|Several!
ba61|zebra|crew|flat|There's one card in the suggestion box. It says, more leaves.
ba62|buttons|crew|sleepy|I stand by that.
ba63|kepler|crew|dreamy|I waved at Earth.
ba64|nibs|crew|panic|Did it wave back?
ba65|kepler|crew|dreamy|It's shy.
ba66|zebra|crew|flat|Radios off after dark, please. That isn't a suggestion. It's on a sign.
ba67|nibs|crew|hushed|If you can hear me, it can hear you.
ba68|gary|crew|slow|Somebody's out there. They're just standing about.
ba69|reg|crew|hushed|I'd turn that off, if I were you. I'd like to go on not being you.
ba70|kepler|crew|dreamy|There are five lovely things out there, and nobody's looked at any of them.
ba71|kepler|crew|glad|That's all five! They'll be so pleased.
ba72|nibs|crew|panic|I want three shelters put up! Four would be showing off! Three!
ba73|nibs|crew|glad|Three places to hide! I could sleep! I won't! But I could!
ba74|reg|crew|calm|I've left my best rock out there somewhere. It's round. You'll know it when you see it.
ba75|reg|crew|calm|Not that one.
ba76|reg|crew|calm|No. That one's dull.
ba77|reg|crew|calm|Goodness, no.
ba78|reg|crew|glad|That's the one! Look at it. It's never let me down.
ba79|zebra|crew|flat|There are six safety signs out there. I'd like to know if anybody's ever read one.
ba80|zebra|crew|glad|Six out of six. You're the first. You're also the only one.
ba81|buttons|crew|sleepy|I've lost some leaves. About twenty. They know who they are.
ba82|buttons|crew|awake|That's all of them. Those are good leaves.
ba83|gary|crew|slow|Could do with some lunch.
ba84|gary|crew|slow|Beans. Nice.
ba85|ares|crew|bright|There are six high places out there, and not one of them's got our flag on it!
ba86|ares|crew|glad|Six flags! It's a country now!
ba87|ares|crew|bright|Big voice! Hello! Is there any treasure?
ba88|zebra|crew|flat|According to page ninety, there's something over there.
ba89|kepler|crew|dreamy|Ooh. There's something nice, that way.
ba90|buttons|crew|sleepy|Mm. Leaves. That way.
ba91|reg|crew|calm|Something interesting, over there. Or a rock.
ba92|nibs|crew|panic|There's something over there! I don't like it!
ba93|gary|crew|slow|Over there. No rush.
ba94|kepler|crew|dreamy|Somebody's left a door out here. Just the door.
ba95|reg|crew|calm|That's a very polite knock, for a door with nothing behind it.
ba96|ares|crew|quiet|I know that gnome.
ba97|ares|crew|quiet|Sixty feet, six inches. Somebody's measured it.
ba98|zebra|crew|flat|There's no pitcher, there's no crowd, and there's no air. Please don't slide into second.
ba99|buttons|crew|awake|There's one growing. There's a leaf out here, and it's growing.
bb01|ares|crew|bright|That's a patch! Sew it on! That's a win!
bb02|ares|crew|bright|Another patch! You're running out of sleeve!
bb03|zebra|crew|flat|I've been asked to give you a patch. I've filed an objection.
bb04|nibs|crew|panic|How did you survive that? Can you teach me?
bb05|zebra|crew|flat|You ran out of push. It's on the label. The label says, don't.
bb06|reg|crew|calm|Down's easier. It's the last inch that's the trouble.
bb07|ares|crew|bright|Going out? Good! Bring back something shiny!
bb08|gary|crew|slow|Want to see it get dark? Won't take long.
bb09|gary|crew|slow|There. That's an hour. That's the good bit gone.
bb10|kepler|crew|awe|You can see everything from up there. You can see where we fell.

# --- Chapter 7: Gary, and how he gets about --------------------------------------------------------
gg01|gary|suit|slow|That's a long way. I'll get a lift.
gg02|gary|suit|slow|Room for one more?
gg03|gary|suit|slow|This is me.
gg04|gary|suit|slow|Is this the one for the far end?
gg05|gary|suit|slow|Bit crowded.
gg06|gary|suit|slow|Evening.
gg07|gary|suit|slow|That'll take an hour. I've got an hour.
gg08|gary|suit|slow|There it goes.
gg09|gary|suit|slow|No, no. After you.
gg10|gary|suit|slow|Wrong way. Nice, though.
gg11|gary|suit|slow|He's stopped. I've stopped. That's new.
gg12|gary|suit|slow|You're waiting for me. Nobody waits for me.
gg13|gary|suit|slow|Go on, then. I'm not in a hurry.
gg14|gary|suit|slow|Mind the gap.
gg15|gary|suit|slow|Nobody ever looks up.
gg16|gary|suit|slow|That one's got the wrong horn. I'll fix that.

# --- Chapter 5: the pictures -----------------------------------------------------------------------
jj01|kepler|suit|dreamy|That's lovely. I'm keeping that one.
jj02|zebra|crew|flat|Kepler. We gave you that camera to photograph the antenna.
jj03|kepler|crew|dreamy|It's in the background of some of them.
jj04|kepler|suit|dreamy|That one looks like a loaf.
jj05|kepler|suit|awake|There's a smudge on this one. No. It's somebody standing.
jj06|kepler|suit|awake|There wasn't anybody there. I'd have said hello.
jj07|kepler|suit|hushed|They're closer in this one.
jj08|kepler|suit|afraid|I didn't take this one. I'm in it.

# --- Chapter 6: everything that makes a noise ------------------------------------------------------
nn01|buttons|suit|sleepy|The kettle's going to sing. They always want to sing.
nn02|buttons|suit|sleepy|That's an alarm clock. Nibs sets four.
nn03|buttons|suit|sleepy|Drip.
nn04|buttons|suit|sleepy|That's my stomach. There's nothing I can do about that.
nn05|buttons|suit|sleepy|Ares is humming. Ares doesn't know he's humming.
nn06|buttons|suit|sleepy|That's three alarm clocks.
nn07|buttons|suit|sleepy|Four.
nn08|buttons|suit|awake|That wasn't in here. Something outside's dripping back.
nn09|buttons|suit|hushed|Shush. Shush, kettle.

# --- Chapter 7: up in the roof ---------------------------------------------------------------------
qq01|reg|suit|calm|There's warm air coming up off the lamps. How thoughtful.
qq02|reg|suit|calm|Somebody's slung a hammock up here. That's somebody who didn't like sharing.
qq03|reg|suit|calm|A nest! No. It's a hat. It had ambitions.
qq04|reg|suit|glad|Round again!
qq05|reg|suit|quiet|They've written their names up here. All six. You'd have to fly to read it.
# Cab, the hitchhiker's knock and the last street
cab01|nibs|suit|panic|Gary, floor it!
cab02|gary|suit|slow|I am. This is four.
cab03|nibs|suit|afraid|Two taps. That was the roof.
cab04|gary|suit|slow|I know. I was hoping it was the floor.
cab05|gary|suit|quiet|It waited till you came back.
cab06|nibs|suit|panic|I'm trying very hard to find that sweet.
cab07|nibs|suit|hushed|I think it's asking if we're still here.
cab08|gary|suit|quiet|Then I'm glad we answered.
cab09|gary|suit|patient|I'll take the next walk.
cab10|nibs|suit|quiet|Just stay where I can see you.
cab11|nibs|suit|quiet|Buttons? It's me.
cab12|buttons|room|sleepy|I know.
# Reg, the four witnesses and the night desk
perch01|reg|suit|flat|Exhibit one. Where were you on day fifty-two? I see. Sedentary. An excellent alibi.
perch02|reg|suit|sharp|Exhibit two has a seed under it. Whoever cleaned this place swept round the evidence.
perch03|reg|suit|awake|Exhibit three was holding a door open. Scratches underneath. Someone small kept trying to get out.
perch04|reg|suit|awe|Exhibit four. Same green paint as the perch. They took the cage apart to let her choose.
perch05|delacroix|tape|tired|Three fifty-eight. I tap twice with the good spoon. She answers. I told the others she was scared of the dark.
perch06|reg|suit|quiet|She was watching over you, wasn't she? I did the same for Gary. Told him I was checking his pulse.
perch07|delacroix|tape|quiet|Day fifty-two. She flew back to the hold to be with us. Left the little door open.
perch08|reg|suit|quiet|I called you an interesting bone. I'm sorry. It's easier to write that down than to say I was too late.
perch09|reg|suit|tired|I counted six patients in that hold. I went right past you. I'm sorry, small one. Seven. I'll write seven.
# Buttons and the press. Use the launch reporter for the leaf in the front row.
tea01|nibs|suit|afraid|Buttons? It's been five minutes. I can't wake him up.
tea02|reporter|room|sharp|You slept through the launch announcement. When you're pretending to sleep, who are you listening for?
tea03|reporter|room|sharp|You kept those eyes open for the cameras. When you're pretending to sleep, who are you listening for?
tea04|buttons|suit|quiet|Nibs. When he gets to the bottom of his list he starts again. I give him something to listen to between numbers.
tea05|buttons|suit|tired|Me. If I'm asleep I can't be the one who missed a call. You can print that. Leave my name off it.
tea06|nibs|suit|quiet|I got lost. I thought I was talking to myself out there. You were counting with me.
tea07|nibs|suit|quiet|I never got to eighty-seven. You always brought the tea at eighty-six. You were counting with me.
tea08|nibs|suit|panic|Still here. Cut your mic, then send my voice to a speaker away from you.
tea09|buttons|room|hushed|I know how you take your tea. I know the names of all your fears. Why do you pretend you're asleep?
tea10|buttons|suit|afraid|If I tell him I'm awake, he'll apologise for keeping me up. Then he won't tell me about number eighty-seven.
tea11|buttons|suit|quiet|I listened to every second of that call. I was scared that the second I fell asleep I'd miss somebody asking for help.
tea12|buttons|room|awake|Then who stays up for you? I don't know that one.
tea13|nibs|suit|patient|You've done enough. Let me count this time.
tea14|buttons|suit|quiet|All stations, check in. Please. I need to hear you.
tea15|buttons|suit|awake|Who stays awake for you?
# Kepler, Nibs and the dish
far01|nibs|suit|quiet|Buttons slept till lunch. I watched. That's a thing I can do for him.
far02|nibs|suit|awake|I checked the roll again. Whoever asked about the kettle isn't on it.
far03|nibs|suit|hushed|I heard that chair too. It scraped twice. Like someone getting up.
far04|nibs|suit|panic|Marvellous. The dish turned in its sleep. It's listening to our bunks.
far05|kepler|suit|quiet|Then I'll turn it round. Nibs? If I say I'm fine, ask me what colour tomorrow is.
far06|nibs|suit|afraid|Why did you ask me to turn the lights out?
far07|kepler|suit|hushed|I didn't.
far08|kepler|suit|dreamy|I used to tell the telescope what I could see. Silly. I know.
far09|nibs|suit|bright|Did you ever let it get a word in?
far10|kepler|suit|awe|There's a little light on a porch. Somebody's left it on for...
far11|nibs|suit|hushed|It's trying to say that back. Listen. It hasn't got her voice yet.
far12|kepler|suit|afraid|If I answer, it learns where to find her. How do I get back to Nibs?
far13|nibs|suit|panic|I cut the bridge motors. Follow the floor stripes. The suits can still hear your radio.
far14|kepler|suit|sharp|Follow my voice. Leave hers alone. Nibs, I'm coming!
far15|nibs|suit|patient|I'm on the wire. I can send the echo down the far rail for you. Come home.
far16|nibs|suit|afraid|Something just tried the door. I told it we weren't home. It sat down.
far17|nibs|suit|panic|I cut the line!
far18|nibs|suit|afraid|What colour's tomorrow?
far19|kepler|suit|quiet|I don't know. I was scared to look.
far20|nibs|suit|glad|Oh, thank goodness. It's you. You turned off the porch light. How did you find me?
far21|nibs|suit|glad|Oh, thank goodness. It's you. I heard you describing every star. Twice. You ran out, didn't you?
far22|nibs|suit|quiet|Oh, thank goodness. It's you. The private line worked. It didn't hear a word. I did.
far23|zebra|suit|flat|Nobody open that door. I want to know who taught it manners.
far24|pruitt|tape|bright|If you're going to sing in the shower, at least let me do harmony.
far25|okafor|tape|quiet|On Friday nights my little girl thinks I'm home. I'd like to keep it that way.
# Earth, delayed return
desk01|control|room|awake|Seven heartbeats, sir. Who do I put on the rescue request?
desk02|control|room|quiet|One of them keeps asking us to tell his mother he's all right.
desk03|spokes|room|smooth|Mark her number as a test frequency. We need him to keep trying.
# The time on Frontier Zero's chart. Put the public feed between this and input eight.
desk04|control|room|quiet|It wants the time we lost contact.
desk05|spokes|room|flat|Four ten in the morning.
desk06|control|room|awake|Sir, they're still talking.
desk07|spokes|room|smooth|They were last time, too.
cab13|nibs|suit|brave|My turn to drive.
perch10|reg|suit|quiet|They've had enough of being played back.
tea16|ship|room|chime|Passenger present. Pulse absent.
# 15. The Lodger. An old staff hotel off the service lock. Only the house speakers go on air.
inn01|zebra|suit|flat|I said nobody open that door.
inn02|nibs|suit|panic|I didn't! It went round the back!
inn03|zebra|suit|sharp|Gary? Where are you?
inn04|gary|suit|calm|Room eight. I came for the ice.
inn05|zebra|suit|flat|You're on Mars. Look outside.
inn06|gary|suit|quiet|I did. Somebody was looking in.
inn07|nibs|suit|awake|The hotel locks up when it gets dark. The big brass pads need a human boot.
inn08|zebra|suit|quiet|Well. We have two of those.
inn09|zebra|suit|hushed|Kepler left the light off. How did it find this place?
inn10|zebra|suit|awake|Kepler told it about the stars. Look where it's pointing.
inn11|zebra|suit|hushed|It couldn't hear the private wire. It's following the cable.
inn12|zebra|pa|control|Would our guests kindly follow the sound of my voice? Mind the step.
inn13|zebra|pa|flat|Breakfast is served until ten. After that, breakfast is served cold.
inn14|zebra|pa|patient|This way, please. Just a little further. You're nearly there.
inn15|nibs|suit|sharp|Cut the speaker! Wait for the steam to clear!
inn16|gary|suit|quiet|It waited for me once. At the train.
inn17|zebra|suit|calm|Fine. It's a gentleman. With somebody else's feet.
inn18|okafor|tape|tired|I checked out at noon. At four ten the desk rang to ask if I'd slept well.
inn19|pruitt|tape|quiet|Took the bells out of every room. Last night the book rang.
inn20|gary|suit|afraid|There are three doors with my number.
inn21|zebra|suit|patient|Tap the pipes, Gary. I'll watch the little lights.
inn22|gary|suit|quiet|Give me time to finish.
inn23|zebra|suit|hushed|That one answered before you did.
inn24|zebra|suit|quiet|Your sandwiches. Who cut them into triangles?
inn25|gary|suit|slow|I don't know. I left it half.
inn26|zebra|suit|awake|The guest book. There's a charge for every night since they died.
inn27|gary|suit|quiet|Who's been paying?
inn28|zebra|suit|afraid|Six voices. A night.
inn29|ship|room|chime|Late checkout. Please arrange a replacement guest.
inn30|zebra|suit|sharp|Get on the luggage belt. I'll race you!
inn31|gary|suit|brave|You're on.
inn32|nibs|suit|panic|They're coming out of the walls! Cut the speaker!
inn33|zebra|suit|sharp|That's the fire alarm!
inn34|zebra|suit|tired|We can shut the place down. Or check somebody in.
inn35|zebra|suit|quiet|No more guests. Here's your key back.
inn36|zebra|suit|brave|Put me down for one night. I'll sit up with you.
inn37|zebra|suit|flat|Send the bill to Mission Control. I have their number.
inn38|control|room|awake|Frontier night desk. How did you get this line?
inn39|gary|suit|calm|I won.
inn40|zebra|suit|tired|You were on a conveyor belt.
inn41|gary|suit|quiet|You waited for me.
inn42|zebra|suit|quiet|I know how long you take. I budget for it.
inn43|ship|room|chime|Good morning. Did you sleep well?
inn44|gary|suit|quiet|It's coming from your book.
inn45|gary|suit|calm|I let you win.
inn46|zebra|suit|tired|You were leaning forward the whole way.
inn47|zebra|suit|quiet|Two taps on the rail. What came back?
inn48|gary|suit|quiet|One long one. Somebody who talks at my speed.
inn49|zebra|suit|quiet|What took you so long to get the ice?
inn50|gary|suit|slow|I held the door. People kept coming through.
inn51|gary|suit|quiet|I thought you might leave me here.
inn52|zebra|suit|quiet|I did the head count three times. It kept coming up wrong.
# 16. Wake-Up Call. The telephone exchange under the Meridian.
bell01|ship|room|chime|Good morning. This is your requested wake-up call.
bell02|buttons|suit|sleepy|I'd like to report a crime.
bell03|zebra|suit|flat|Buttons. That's my guest book.
bell04|buttons|suit|patient|Well, could you turn it to silent?
bell05|zebra|suit|hushed|I gave the key back. It rang all the way down here.
bell06|zebra|suit|tired|I sat up all night. It waited till I blinked.
bell07|zebra|suit|flat|I billed the director. He transferred me to a basement.
bell08|nibs|suit|panic|Buttons! Don't answer it! I'm in the wall!
bell09|buttons|suit|awake|Which wall, mate?
bell10|nibs|suit|afraid|The one with my mum's phone number on it.
bell11|zebra|suit|sharp|I'll hold the lift. Get him out of there.
bell12|buttons|suit|quiet|All right, little man. Keep the light on.
bell13|zebra|suit|sharp|The red light sweeps the floor. Get in a booth!
bell14|buttons|suit|flat|Lovely. A phone box. Can I ring the police?
bell15|ship|room|chime|Your call is important to us.
bell16|buttons|suit|tired|I walked into that one.
bell17|okafor|tape|quiet|I made her seven good mornings. One for each day I was away.
bell18|pruitt|tape|tired|Her little girl lost a tooth. The tape kept asking about school.
bell19|nibs|suit|whisper|I can see you. There's two of you.
bell20|buttons|suit|quiet|Tap the glass. I'll do it backwards.
bell21|nibs|suit|awake|The other one did it the right way round.
bell22|buttons|suit|calm|First time I've ever been accused of that.
bell23|nibs|suit|panic|That's what I did! You're supposed to do it backwards!
bell24|nibs|suit|afraid|Mum rang. She said she'd been leaving me messages.
bell25|buttons|suit|hushed|Did she wait for you to answer?
bell26|nibs|suit|quiet|She asked if I'd eaten. Three times. Exactly the same.
bell27|buttons|suit|patient|That's a fair question. Have you?
bell28|nibs|suit|quiet|No.
bell29|buttons|suit|brave|Right. Breakfast. Come on.
bell30|nibs|suit|plea|Keep talking. When you stop I can hear her.
bell31|buttons|room|bright|Today's special is a boiled egg.
bell32|buttons|room|flat|We had a chicken. She's in management now.
bell33|buttons|room|brave|Keep going, mate. I'm right beside you.
bell34|zebra|suit|sharp|Throw your voice to the far speaker. They'll follow it!
bell35|buttons|pa|bright|Attention, all passengers. There's a human in the lost and found.
bell36|nibs|suit|panic|Wait! The line's live! Stop talking!
bell37|nibs|suit|hushed|There's a hand on my side of the glass.
bell38|buttons|suit|calm|Five fingers? Mine's got three.
bell39|nibs|suit|afraid|It's counting down.
bell40|nibs|suit|quiet|When you're asleep, I put my hand on your back.
bell41|buttons|suit|quiet|I know.
bell42|nibs|suit|afraid|I just want to feel you breathing.
bell43|buttons|suit|quiet|I know. Sometimes I snore a bit louder for you.
bell44|ship|room|chime|Seven messages ready for delivery. Please confirm.
bell45|buttons|suit|brave|Erase them. She's allowed to miss him.
bell46|nibs|suit|quiet|Can I keep mine? Just for me?
bell47|buttons|suit|patient|Of course you can.
bell48|buttons|suit|awake|Put the originals through. Let them hear both sides.
bell49|nibs|suit|quiet|Mum, it's me. I haven't eaten yet.
bell50|buttons|suit|flat|I'm making him an egg.
bell51|nibs|suit|awake|We haven't got any eggs.
bell52|buttons|suit|calm|I'm improvising. Don't tell your mother.
bell53|control|room|afraid|Sir, a family just answered the recording.
bell54|spokes|room|smooth|How much did we charge for the return call?
bell55|control|room|hushed|It's your house, sir.
bell56|ship|room|chime|You have one unheard message.
# build 33: Chapters 9 to 13 get films of their own, and the road and the shop windows get livelier
wk01|gary|suit|slow|That's my alarm. It's set for Thursday.
wk02|zebra|suit|flat|Seven bunks. Seven breakfasts. Eight sets of footprints.
wk03|buttons|suit|sleepy|One of us walks in our sleep.
wk04|nibs|suit|afraid|In somebody else's boots?
wk05|reg|suit|hushed|They stop at every bed. Then they stand there a while.
wk06|ares|suit|brave|All right. Nobody panic. Count heads, check the beds, find out who's up early.
wk07|gary|suit|calm|It's only Tuesday.
wk08|zebra|suit|flat|The recycler's on its backup. Twelve days of air. After that it's a very quiet morning.
wk09|kepler|suit|awe|There's a town. Under the dust. A thousand miles that way.
wk10|ares|suit|bright|Then we go and turn the lights on. Who's driving?
wk11|gary|suit|calm|I've got a licence.
wk12|zebra|suit|flat|Gary. This was issued next March.
wk13|nibs|suit|awake|How long's it going to take?
wk14|gary|suit|slow|Eleven days.
wk15|nibs|suit|quiet|I'll make sandwiches.
wk16|ares|suit|bright|Mirrors. Belts. Thumbs up. You've got this, buddy!
wk17|gary|suit|slow|Which one's the big pedal?
wk18|nibs|suit|panic|I've changed my mind about the front seat!
wk19|zebra|suit|flat|There's only a front seat.
wk20|buttons|suit|calm|Send us a postcard, mate.
wk21|nibs|suit|tired|Eleven days. Eleven lunches. I've only got one left.
wk22|gary|suit|calm|I saved you mine.
wk23|nibs|suit|awake|Which one?
wk24|gary|suit|slow|All of them.
wk25|nibs|suit|hushed|It's a street. There's a whole street down here.
wk26|gary|suit|slow|There's parking.
wk27|nibs|suit|afraid|If I'm not back in an hour, come and find me.
wk28|gary|suit|calm|I'll set off now.
wk29|nibs|suit|hushed|Reg? There's something whistling in the pipes.
wk30|reg|suit|sharp|Does it go up at the end?
wk31|nibs|suit|whisper|Yes.
wk32|reg|suit|quiet|Don't touch anything. I'm on my way.
wk33|gary|suit|slow|How will I know it's you coming back?
wk34|reg|suit|flat|I'll be rude.
wk35|gary|suit|calm|It can copy that.
wk36|reg|suit|sharp|Not well.
wk37|gary|suit|slow|Did you find her?
wk38|reg|suit|quiet|Seven. There were seven of them. I've put it in ink.
wk39|gary|suit|calm|Camp rang. Buttons wants five more minutes.
wk40|reg|suit|flat|Buttons always wants five more minutes.
wk41|gary|suit|slow|That was on Sunday.
wk42|reporter|room|sharp|Buttons! Over here! Are you asleep?
wk43|buttons|room|sleepy|Resting my eyes. Next question.
wk44|reporter|room|hushed|Sir? There's a suit standing behind you.
wk45|buttons|room|calm|There's always a suit standing behind me.
wk46|nibs|suit|glad|You're awake! You snored for nine hours!
wk47|buttons|suit|tired|I was working.
wk48|kepler|suit|hushed|I took a picture while you were out. It's the big dish. It's turned round.
wk49|buttons|suit|awake|Which way's it looking?
wk50|kepler|suit|quiet|At the beds.
rd01|nibs|suit|panic|Gary! That hill's moving!
rd02|gary|suit|slow|Which way?
rd03|nibs|suit|scream|Towards us!
rd04|gary|suit|calm|That's handy. I was going to drive round it.
rd05|nibs|suit|panic|They're running! Gary, they're running!
rd06|gary|suit|slow|We're doing four.
rd07|nibs|suit|scream|Do five!
rd08|gary|suit|calm|There's one on the front.
rd09|nibs|suit|panic|Shake it off! Left! No, the other left!
rd10|gary|suit|slow|Sorry, sir.
rd11|nibs|suit|awake|You said sorry to it!
rd12|gary|suit|quiet|It said please.
rd13|nibs|suit|glad|It let go! You did it! We're doing six!
jp01|nibs|suit|panic|Gary, there's a hill! There's no other side to the hill!
jp02|gary|suit|calm|There's always another side.
jp03|nibs|suit|glad|We flew! Four miles an hour, and we flew!
st01|nibs|suit|whisper|That one was sitting down.
st02|nibs|suit|afraid|I'm going to blink now. Nobody do anything.
st03|nibs|suit|hushed|Why's that one got a name badge? Why's it got my name on it?
st04|nibs|suit|brave|You're only shop dummies. I've been stared at by worse. I've been on television.
st05|nibs|suit|panic|All right! We're closed! We're closed!
# Night shift, the return path. Seen by the audience between chapters.
mc01|control|room|awake|We lost the picture. Are we declaring an emergency?
mc02|spokes|room|calm|We're declaring a short break.
mc03|control|room|hushed|Seven live signals. One good circuit. I can keep the tape or send a flare.
mc04|control|room|quiet|Keeping the original. The last frame has a hand on the outside.
mc05|control|room|sharp|Look up, little guys. I've lit the bottles for you.
mc06|spokes|room|smooth|And we're back. Didn't they do well?
mc07|spokes|room|control|Who's been reading the casualty report?
mc08|control|room|flat|The casualties, sir.
mc09|spokes|room|smooth|Clear that channel. The weather office needs it.
mc10|control|room|quiet|I made a copy. The ink was dry before they took off.
mc11|control|room|awake|I'm giving the giraffe a break in the storm.
mc12|spokes|room|smooth|I do hope nobody's getting attached.
mc13|control|room|afraid|There's a voice coming up the lift. It sounds like you.
mc14|spokes|room|flat|Does it have an appointment?
mc15|control|room|hushed|It knows what you're about to say.
mc16|control|room|afraid|I've got both of you on tape.
mc17|control|room|sharp|I'm cutting power to the hall speakers.
mc18|spokes|room|flat|Does it have an appointment?
mc19|control|room|tired|The driver has been out there eleven days.
mc20|spokes|room|smooth|Send him a little something from home.
mc21|control|room|awake|That's his own voice. You recorded it while he was asleep.
mc22|control|room|quiet|I'm putting this one away with the others.
mc23|control|room|brave|I'm sending them the street map instead.
mc24|spokes|room|quiet|I'd like to hear what you say in your sleep.
mc25|control|room|hushed|I've got four originals. Is anybody listening?
mc26|gary|room|quiet|Take your time. I'm here.
# --- Crossover: Off the Dial. Meridian, on three stations: June 1923, Ashfall, and Mars. Outside canon: Buttons's dream
# In the rover, on watch
xo01|zebra|crew|flat|Buttons, it's your watch. Wake me if anything talks.
xo02|buttons|suit|sleepy|Nothing ever talks. Mostly.
xo03|gary|room|slow|Four miles an hour. I'm making very good time.
xo04|wmrd|pa|bright|And that was the Maple Leaf Rag. You're listening to WMRD, the Voice of the Harbor, broadcasting from atop the Hotel Royale.
xo05|buttons|suit|awake|That's not one of ours.
xo06|wmrd|pa|smooth|The clocks on the plaza say a quarter to twelve. They have said so for some time.
xo07|gary|room|slow|Is it lunch?
xo08|buttons|suit|sleepy|Five more minutes.
# Founders Avenue, June 1923. And then it isn't
xo09|buttons|suit|dreamy|Oh, no. I've fallen asleep on the radio again.
xo10|buttons|suit|awe|Somebody built a whole town out of a song.
xo11|wmrd|pa|bright|Good afternoon, Meridian! It's Founders Day, nineteen twenty-three, and the weather is, ah, blue. The weather is blue.
xo12|buttons|suit|flat|Everybody's wearing a hat. Nobody's walking.
xo13|wmrd|pa|smooth|Please hold still between programs, folks. Our listeners like to know where you are.
xo100|wmrd|pa|smooth|We now pause, briefly, for Mars.
xo101|buttons|suit|flat|Same street. Wrong planet. Ours.
xo40|zebra|crew|sharp|Buttons. You're talking in your sleep, and every suit on Mars just turned round.
xo41|reg|crew|calm|His pulse is lovely. Let him finish the dream.
xo103|buttons|suit|quiet|When we talk, they walk. Even in here.
xo105|buttons|suit|quiet|And that's later. I don't like later.
xo107|buttons|suit|awake|Three stations. One town. And I've got the dial.
xo204|buttons|suit|flat|There's something standing there, on that one. I'd rather not be in it.
# Street closed
xo110|zebra|room|sharp|Halt. Street closed. It's been closed since nineteen twenty-three.
xo111|buttons|room|flat|Zebra? Why are you a policeman?
xo112|zebra|room|flat|Somebody had to be. Have you got a permit for that hat?
xo113|buttons|room|flat|I'm not wearing a hat.
xo114|zebra|room|sharp|Then that's two offences.
xo115|buttons|suit|quiet|It's shut here. It might not be shut everywhere.
xo116|zebra|room|flat|No permit, no street. I didn't make the rules. I'm only very fond of them.
# Reg's fire, in Ashfall
xo120|reg|room|calm|Evening, Buttons. Mind the green. It's not the minty sort.
xo121|buttons|room|hushed|Reg, what happened to the town?
xo122|reg|room|calm|Time. Mostly time. And one very bad afternoon.
xo123|buttons|room|quiet|Where did everybody go?
xo124|reg|room|quiet|They left their hats.
xo125|reg|room|calm|Nobody's talking on this station, so nobody walks. But your counter's clicking. I'd give it forty seconds. Then I'd be somewhere else.
xo126|reg|room|patient|Drink this. It tastes of pennies. You'll last a bit longer.
xo127|buttons|room|flat|You're very calm about all this.
xo128|reg|room|calm|I'm a vulture. This is my idea of a garden.
# The newsstand
xo14|nibs|room|panic|Extra! Extra! Read all about it! Please don't come over here!
xo15|buttons|room|whisper|Nibs. It's me. You can stop selling papers.
xo16|nibs|room|whisper|I can't stop. I sold one to a man with no face. He read it anyway.
xo17|nibs|room|panic|Buttons, the headline's about us. Man walks on Mars. We're not men. Is it about the other ones?
xo18|buttons|room|calm|It's a dream. Mine, I think. Go to the station and wait for me.
xo130|nibs|room|hushed|The telephone lady keeps ringing for you. The door's bolted. There's a hole in it later.
xo19|nibs|room|quiet|Can I keep the hat?
xo20|buttons|room|sleepy|It's your hat. It's my dream. Go on.
# The Meridian Exchange
xo132|buttons|suit|flat|Dead. Nobody's paid the electric in seventy years.
xo133|buttons|suit|flat|There's sand in the telephone.
xo21|operator|pa|chime|Number, please.
xo22|buttons|suit|flat|I don't have a number. I'm a koala.
xo23|operator|pa|chime|I'm sorry. All circuits to Mars are busy. Please hold the line.
xo24|kepler|room|dreamy|Buttons? I'm up here. There are two moons, and one of them is going backwards.
xo25|buttons|room|hushed|Kepler, come down before somebody hears you.
xo26|kepler|room|dreamy|The lift wants a number. The lady says it's the station's letters, in the order the horns say them.
xo27|operator|pa|chime|Connecting you now. Thank you for using the Meridian Exchange.
xo28|operator|pa|chime|That isn't a number, dear. That's a noise. I'll put it through anyway.
xo29|kepler|room|awe|Oh, it's moving. It's lovely in here. It's all hats.
xo131|kepler|room|dreamy|I've unbolted the door. It's only shut in the past.
xo30|kepler|room|quiet|I'll wait at the station. Gary's there. He waved at me. It took a while.
# The plaza
xo31|ares|pa|shout|Ladies and gentlemen! Boys and girls! Welcome to Meridian!
xo32|ares|pa|bright|Give me a thumbs up! Come on, everybody! There it is!
xo33|ares|pa|bright|What a crowd tonight. Very quiet. Very respectful. Very close.
xo140|ares|pa|bright|And now, a few words from me! About me!
xo34|buttons|suit|flat|He's on every horn in town. He's never been happier.
xo141|buttons|suit|flat|Padlocked. Padlocks rust, if you give them long enough.
xo142|buttons|suit|flat|That one wants the electric on.
xo143|buttons|suit|quiet|That one's up on the roof. I'm a lot lighter on Mars.
xo35|ares|room|glad|Buttons! You made it! Did you see the crowd?
xo36|buttons|room|calm|They're not a crowd. They haven't got any faces.
xo37|ares|room|quiet|I know. I just didn't want them to be disappointed.
xo38|ares|room|patient|Thumbs up. That's how we'll know you're all right.
xo144|ares|room|quiet|There's a little girl up the clock. She won't come down for anybody. I did the whole show at her.
xo145|ares|room|patient|You're good with quiet people. Go on up. I've opened the gate.
xo39|ares|room|bright|To the station! Always leave them wanting more.
# Up the clock
xo150|buttons|suit|flat|It's got stairs, in nineteen twenty-three.
xo151|buttons|suit|flat|And then it hasn't.
xo152|buttons|suit|hushed|This bit's only standing up because nobody's told it.
xo153|buttons|suit|sleepy|You don't land, in dreams. You just get another go.
xo154|wmrd|pa|smooth|To the gentleman climbing the clock. Meridian thanks you not to.
# Addie, at the top
xo160|addie|room|sad|Go away. Everybody always goes away, so you might as well start.
xo161|buttons|room|tired|I've just come up all those stairs. I'm going to sit down first.
xo162|addie|room|wonder|You're a koala.
xo163|buttons|room|flat|You're a little girl in a yellow dress. It's that sort of night.
xo164|addie|room|quiet|I stopped the clock. If it's never noon, then nobody has to go.
xo165|buttons|room|quiet|It's midnight where I am. We've been going for ages. We're all still in the same car.
xo166|addie|room|sad|What if I go to sleep, and it's all gone when I wake up?
xo167|buttons|room|calm|I go to sleep all the time. I'm very good at it. It's always still there. Slightly worse, usually. But there.
xo168|addie|room|quiet|Show me, then.
xo169|buttons|room|sleepy|Lean on something. Pick a sound. Let it be somebody else's watch.
xo170|addie|room|wonder|The box plays a waltz. I'll wind it. You mustn't let it stop before I do.
xo171|buttons|room|quiet|I've got the watch.
xo172|wmrd|pa|awe|Ladies and gentlemen. The clock on the plaza says eleven forty-six.
xo173|buttons|suit|flat|Oh. That's done it.
xo175|buttons|suit|sleepy|You never land, in dreams.
# Twelve strikes, and a run for the train
xo180|wmrd|pa|bright|That's three! Folks, I've never seen four. I'm told it's a good one.
xo181|wmrd|pa|bright|There goes a koala, ladies and gentlemen, at a very steady pace.
xo182|wmrd|pa|smooth|Seven! Would the gentlemen in grey kindly let him through? No? No.
xo183|wmrd|pa|bright|Ten! Hold on to your hats. Hold on to somebody else's, if you've lost yours.
xo184|wmrd|pa|awe|Thirteen? I do believe the clock is enjoying itself.
xo185|dj|pa|smooth|Somebody's running up Founders Avenue. Nobody's run up Founders Avenue in seventy years. Go on, friend.
# Union Station, and the Harbor Line
xo187|nibs|room|panic|You're late! You're not late. I just like saying it.
xo42|gary|room|slow|All aboard. Take your time. I'm going to.
xo174|gary|room|slow|All aboard. Last train. I'm in no hurry, but the train is.
xo43|buttons|room|sleepy|Gary, you're driving a train.
xo44|gary|room|slow|It only goes forwards. I like that in a vehicle.
xo190|ares|room|glad|Look! It's all going past in the right order!
xo191|kepler|room|awe|That's a sea. I've only ever seen one on a chart.
xo192|reg|room|quiet|There's a light on, over there. Somebody's still up.
xo193|zebra|room|flat|I've let the street open. Just this once. I've put it in the book.
xo198|ares|room|hushed|I carried her down. She never woke up. I did a very small show.
xo197|gary|room|slow|This is us. Mind the step. It's about a hundred years.
xo45|wmrd|pa|smooth|Ladies and gentlemen, WMRD signs off at midnight. We have never yet reached midnight.
xo46|wmrd|pa|quiet|Is there anybody out there who'd like to make a request?
xo47|buttons|crew|sleepy|WMRD, this is Buttons, on the Ares. Play us something to drive home to.
xo48|wmrd|pa|glad|A request! From a very long way off. This one's for the folks on the Ares.
xo49|buttons|crew|quiet|This is Buttons, for WMRD. It's midnight in Meridian. Goodnight, everybody.
xo50|wmrd|pa|awe|Midnight. Well, I'll be. Goodnight, Meridian.
xo194|addie|room|sleepy|Goodnight, koala.
xo51|buttons|crew|calm|And now the weather. Tomorrow, dust. The day after, dust. Then, if we're lucky, a little more dust.
xo52|wmrd|pa|glad|Did you hear that, folks? There's a tomorrow!
# Back in the rover
xo53|gary|room|slow|You were talking in your sleep.
xo54|buttons|room|sleepy|Was I any good?
xo55|gary|room|slow|You got a request.
xo56|gary|room|slow|You said goodnight to somebody. They said it back.
xo57|gary|room|slow|You said there'd be dust tomorrow. I hope you're right.
xo195|zebra|crew|sleepy|Buttons? Anything talk?
xo196|buttons|crew|sleepy|Only everybody.
# Around town: the horns, the headset, and Buttons on the air
xo58|wmrd|pa|bright|WMRD, the Voice of the Harbor. Stay tuned, and stay put.
xo59|wmrd|pa|smooth|Lost something? Lost somebody? Stand by your nearest loudspeaker, and we'll come and find you.
xo60|wmrd|pa|bright|A word for the gentleman in the space suit. Lovely suit. Wrong planet.
xo61|wmrd|pa|smooth|Telegram for Mister Okafor. Telegram for Mister Okafor. No? Telegrams so rarely are good news.
xo62|wmrd|pa|bright|Here's a little tune to stand still to.
xo200|zebra|crew|sharp|Who left the radio on?
xo201|gary|crew|slow|Nobody touch anything. I'm indicating.
xo202|nibs|crew|panic|Is he breathing? He's breathing. I'm checking again.
xo203|ares|crew|quiet|He's smiling. I like to think it's about me.
xo63|buttons|crew|sleepy|Hello? Anybody? I'm in a town. It's got hats.
xo64|buttons|crew|sleepy|This is Buttons. Over. Under. Whatever.
xo65|buttons|crew|tired|Is this thing on? Please say it isn't.
xo66|buttons|suit|flat|There. Have a different station.
# WMRD as Ashfall: Meridian has him: his own recordings, copied from that game (tools/voice/crossover.py)
xo70|wmrd|pa|bright|Good afternoon, Meridian! This is WMRD, the Voice of the Harbor, broadcasting from atop the Hotel Royale.
xo71|wmrd|pa|bright|WMRD brings you the latest in syncopated music. Roll back the rugs, ladies and gentlemen.
xo72|wmrd|pa|smooth|The Harbor Line reminds patrons that the twelve-ten departs from Union Station, platform one. All aboard, as they say.
xo73|wmrd|pa|smooth|Weather for Meridian: fair and mild, with not a cloud in the sky. As yesterday. As tomorrow.
xo74|wmrd|pa|smooth|This hour of music comes to you by courtesy of Pell and Daughter, Market Street, toys and fine clockwork since eighteen ninety.
xo75|wmrd|pa|smooth|A reminder from the Department of Streets: pedestrians will kindly cross at the corners, and motorists will kindly let them.
xo76|wmrd|pa|bright|Tonight at the Orpheum, Mister Charles Chaplin in The Pilgrim. Matinee at two, if you can't wait.
xo77|wmrd|pa|smooth|Sal Marconi wishes it known that the best shave on Market Street is still thirty-five cents, and the conversation is free.
xo78|wmrd|pa|smooth|News of the city: the new Exchange building rises another floor. Our engineers tell us it will be the tallest in the state.
xo79|wmrd|pa|quiet|Is anyone listening? This is WMRD. The clocks on the plaza say a quarter to twelve. They have said so for some time.
xo80|wmrd|pa|quiet|And now, a waltz, for all the sweethearts in Meridian, and for anyone who has lost theirs.
xo81|wmrd|pa|smooth|WMRD signs off at midnight. We have never yet reached midnight. Here is another tune.
# and Meridian Free Radio as Ashfall has it, the same way
xo90|dj|pa|smooth|This is Meridian Free Radio, broadcasting from somewhere with a roof. Mostly a roof.
xo91|dj|pa|smooth|Weather for the valley: dust, then more dust, with a chance of something green after dark. Stay under cover.
xo92|dj|pa|smooth|If you hear clicking and you aren't near a pool, that's your counter. Find Rad Flush. Find it soon.
xo93|dj|pa|smooth|Reminder that the old reactor still hums. Do not go and listen to it. It is not singing to you.
xo94|dj|pa|smooth|Night coming on. Lights off, doors barred, and if something knocks twice, don't answer.
xo95|dj|pa|smooth|That was a song. This is me. Between us we've got a radio station.
xo96|dj|pa|smooth|Here's one for everybody walking the valley tonight. Keep your canteen full and your boots dry.
# --- Walkabout. Return to Sender and the three legs home -----------------------------------
arc01|nibs|suit|quiet|Buttons? Play the last one.
arc02|buttons|suit|awake|I erased the lot. Where's it keeping this one?
arc03|buttons|suit|quiet|Your copy's in my pocket. What's ringing?
arc04|buttons|suit|hushed|We sent everything to Earth. That was quick.
arc05|ares|crew|shout|Get away from the windows!
arc06|zebra|suit|flat|Commander, when did you record that?
arc07|ares|suit|hushed|I didn't.
arc08|kepler|suit|panic|Something just came down through the clouds!
arc09|reg|suit|calm|Can either of you tell me what it is?
arc10|buttons|suit|flat|Well, it's unidentified. And it's finished flying.
arc11|gary|suit|slow|Still an object.
arc12|ares|suit|brave|Helmets on. If anybody's alive, we get them out.
arc13|reg|suit|sharp|The wreck's calling for help. Every suit in the valley can hear it.
arc14|buttons|suit|awake|I'll put my voice on the hotel speakers. Give me a nod.
arc15|buttons|room|bright|Valet parking! Anybody lose a very large dinner plate?
arc16|kepler|suit|hushed|It dragged the sand uphill. Look at the furrow.
arc17|reg|suit|calm|That's the pump. Mind the frost.
arc18|nibs|suit|quiet|There's a handprint in the ice. Inside the pipe.
arc19|reg|suit|brave|Good. The cell's still warm. That's our power.
arc20|zebra|suit|afraid|That's a human serial number. It's off the Providence.
arc21|kepler|suit|awe|It's a lens. Tilt it. You can see two skies.
arc22|ares|suit|quiet|Found the latch. Gary, stay behind me.
arc23|gary|suit|calm|Way ahead of you.
arc24|ares|suit|tired|How did you get in there?
arc25|gary|suit|slow|Door was open.
arc26|kepler|suit|quiet|Seven seats. Whoever built this knew about Gary.
arc27|zebra|suit|hushed|There's a dent in mine where I keep my binder.
arc28|reg|suit|calm|Fix the cooling loop first. Keep the needle in the blue.
arc29|reg|suit|bright|That's pressure. Now give me a path from the cell to the drive.
arc30|buttons|suit|tired|Lovely. The seat's warm. I'm trying not to think about that.
arc31|kepler|suit|patient|Line up the two stars. The one that moves is ours.
arc32|pruitt|tape|afraid|Found my own wrench in the sand. I'm still holding it.
arc33|okafor|tape|quiet|Don't give it a map. Give it a sound you know.
arc34|nibs|suit|afraid|The distress call's coming from under the seats.
arc35|ares|suit|brave|We take the transmitter away from camp. One orbit. Straight back.
arc36|gary|suit|quiet|You fly. I'll read.
arc37|buttons|suit|flat|What's that one say?
arc38|gary|suit|slow|I'll let you know.
arc39|kepler|suit|bright|We're clear. That's Mars below us. That's our little hotel!
arc40|reg|suit|calm|Take her out to the two beacons. Brake before you scan.
arc41|nibs|suit|glad|I can see our footprints from here!
arc42|buttons|suit|flat|Those are canyons, mate.
arc43|nibs|suit|quiet|One of them just took another step.
arc44|kepler|suit|hushed|The signal's nineteen minutes ahead of us.
arc45|zebra|suit|sharp|The beacon's clear. We can shut that thing up now.
arc46|ares|suit|calm|Gary, pull the little lever by your knee. The brake.
arc47|gary|suit|patient|This knee?
arc48|buttons|suit|panic|That's the other bloody lever!
arc49|kepler|suit|panic|We're at warp speed! There's a hole opening in front of us!
arc50|gary|suit|hushed|Found the brake.
arc51|ares|suit|shout|Get away from the windows!
arc52|nibs|suit|afraid|That's the message. We just made it.
arc53|kepler|suit|hushed|I'm looking at the back of my own head.
arc54|zebra|suit|sharp|Count the axes, Kepler. How many?
arc55|kepler|suit|afraid|Nine. We're in the ninth dimension.
arc56|buttons|suit|hushed|Who's holding my hand?
arc57|gary|suit|quiet|I am.
arc58|buttons|suit|afraid|Right. Who's holding the other one?
arc59|nibs|suit|brave|I'll knock on the glass. Remember how you answered me?
arc60|kepler|suit|brave|There's the exit! Take us through!
arc61|reg|suit|shout|Planet! Brake! Both hands!
arc62|ares|suit|afraid|Tell me that's Mars.
arc63|kepler|suit|quiet|Mars hasn't got an ocean.
arc64|nibs|suit|hushed|It's got our hotel.
arc65|gary|suit|quiet|I got us lost.
arc66|ares|suit|quiet|Yeah. Come sit with me. Let's get us found.
arc67|zebra|suit|calm|We need a bearing, a way back through, and a place to land.
arc68|buttons|suit|flat|And seven pairs of dry trousers.
arc69|kepler|suit|awe|The lights on the coast are blinking. Watch the dark side.
arc70|reg|suit|sharp|The signal's drowning in sunlight. Get behind the planet.
arc71|nibs|suit|quiet|It's all the lights in all the rooms. One at a time.
arc72|kepler|suit|hushed|That's a pulse. It's trying to draw us a map.
arc73|zebra|suit|sharp|Don't send our position. Listen between the pulses.
arc74|nibs|suit|panic|Something's coming up out of the water!
arc75|gary|suit|quiet|That's our ship.
arc76|buttons|suit|flat|Good. Tell them they can have the payments.
arc77|kepler|suit|hushed|They've got a light on in the cabin. Just one.
arc78|ares|suit|brave|Bring us alongside. No radio. We go across on a cable.
arc79|reg|suit|calm|Pressure's equal. You can open the collar.
arc80|nibs|suit|afraid|They've got our breakfast on the table.
arc81|buttons|suit|hushed|I hadn't worked out how to make that egg yet.
arc82|zebra|suit|quiet|Somebody put page forty back in my book.
arc83|ares|suit|afraid|Whoever it is, they're still here.
arc84|reg|suit|sharp|Pull the flight recorder. Watch what moves when the tape plays.
arc85|gary|tape|quiet|I can hear myself apologising.
arc86|ares|suit|quiet|You can stop now, Gary.
arc87|gary|suit|afraid|I did.
arc88|okafor|tape|hushed|It gets the words right. It never waits for the answer.
arc89|nibs|suit|brave|Leave it a sound. Something that can't tell it where Earth is.
arc90|buttons|suit|calm|Use my snoring. Let it put the whole planet to sleep.
arc91|zebra|suit|flat|For once, I agree with Buttons.
arc92|gary|suit|brave|Use my knock. I'll wait for it to answer.
arc93|kepler|suit|panic|The other ship's folding up! Get back across!
arc94|reg|suit|sharp|Cable's clear. We've got a way home.
arc95|gary|suit|quiet|Could I do the lever this time?
arc96|buttons|suit|flat|Has anybody got a pencil? I'm updating my will.
arc97|ares|suit|patient|Tell me which one. Then wait for my hand.
arc98|gary|suit|calm|Short lever. Blue stripe. Your hand.
arc99|kepler|suit|awake|Two ways out. One goes straight to Earth.
arc100|ares|suit|brave|If it follows us there, we take it home to everybody.
arc101|nibs|suit|hushed|I can hear Buttons snoring. That's our way back.
arc102|nibs|suit|quiet|One long knock. It waited for you, Gary.
arc103|reg|suit|sharp|There's Mars! Bleed off speed. Watch the rocks.
arc104|zebra|suit|quiet|I can see the lift. They're still holding it for us.
arc105|ares|suit|quiet|Seven down. Seven breathing.
arc106|gary|suit|quiet|I used the right one.
arc107|buttons|suit|calm|You did, mate. You got us home.
arc108|nibs|suit|bright|Now can we have breakfast?
arc109|buttons|suit|tired|Oh, for the love of...
arc110|control|room|hushed|Sir, the missing crew just landed on Mars.
arc111|spokes|room|smooth|Which crew?
arc112|control|room|afraid|That's what they asked me.
# build 33: the other ship, the breakfast guests, the road home
hb01|reg|suit|sharp|It's copying our engines. It can't copy the brakes till it hears them.
hb02|kepler|suit|panic|Those are hotel doors! Go through the one with the light on!
hb03|reg|suit|sharp|Wait till it's right beside us. Then brake.
hb04|nibs|suit|hushed|There's nobody in there. They're waving.
hb05|zebra|suit|sharp|Nobody wave back.
hb06|gary|suit|quiet|It went past.
hb07|buttons|suit|bright|It missed us! It's turning round. I take it back.
hb08|kepler|suit|panic|It's coming straight at us! Duck!
hb09|buttons|suit|flat|It's a spaceship, mate. Where would I duck to?
hb10|ares|suit|brave|One more time. It goes when we go. So let it go.
hb11|gary|suit|quiet|It's still going.
hb12|reg|suit|calm|It thinks we're in front.
hb13|nibs|suit|quiet|Should somebody tell it?
hb14|gary|suit|flat|No.
hb15|reg|suit|sharp|Too soon! It heard us!
hb16|buttons|suit|panic|That's my side! It's leaning on my side!
hb20|ares|suit|brave|Down we go. Sound off, everybody. Take your time.
hb21|zebra|suit|calm|Zebra. Here. I've ticked the box.
hb22|kepler|suit|awake|Kepler! Here! Oh, look at it! Here!
hb23|buttons|suit|tired|Buttons. Regrettably.
hb24|nibs|suit|bright|Nibs! I'm here! I'm still here!
hb25|reg|suit|calm|Reg. Here. Everybody's got a pulse.
hb26|buttons|suit|flat|Gary? He's sitting right next to you, Commander.
hb27|gary|suit|quiet|Sorry. I was waiting for my turn.
hb28|ares|suit|quiet|And me. That's seven.
hb29|ares|suit|hushed|Anybody else?
hb30|ares|suit|quiet|Good.
hb31|nibs|suit|hushed|Commander? How many of those seats were empty?
hb32|buttons|suit|hushed|All of them. Why?
hb33|ares|suit|afraid|Excuse me. Sorry. Coming through. Don't get up.
hb34|zebra|suit|hushed|They've laid a place for you. Don't sit in it.
hb40|buttons|pa|bright|Would the owner of a small white moon please move it? It's blocking the door.
hb41|buttons|pa|flat|Lost property is now closed. We've lost it.
hb42|buttons|pa|calm|Could Mister Nobody come to the front desk? There's a call for you.
hb43|buttons|room|calm|Left foot. Right foot. That's the whole trick, mate.
hb44|buttons|room|bright|When we get home, I'm teaching you to sleep in.
hb45|buttons|room|flat|I spy with my little eye. No, don't guess. Walk.
# the islands: Mica, Sedge, Brass and Pip
own00|mica|room|bright|The children think the reeds make bubbles for fun. They grow our air. Can you open both nursery valves?
own10|sedge|room|tired|My chick is lost in the whiteout. She knows our bells. Ring three, one, two. Ignore the fourth. That's Pip, down south.
own20|brass|room|flat|My courier fell out of the sky with one letter left. Bring two coils and a lens to the wreck. I'll pay double.
own30|pip|room|hushed|I borrowed Sedge's voice. It kept talking after I stopped. Shut off Echo, then Reply. Do not tell it your name.
own01|mica|room|bright|One valve at each end of the nursery. Follow the amber lamps.
own11|sedge|room|patient|Ring bell three first, then one, then two. Once each. Get it wrong and the gulls come instead.
own21|brass|room|sharp|Search the striped cases. I also trade parts for pearls. The courier is by the west lamp.
own31|pip|room|sharp|The west mirror first. East second. If you hear your mother, she's lying. Mine hates phones.
own02|mica|room|glad|That smell? Rain. We haven't had it for eleven years. Take these cuttings. You can grow a garden anywhere.
own12|sedge|room|quiet|There. That whistle after the second bell. She heard you. Keep the echo lens. If Pip asks, I'm still taller.
own22|brass|room|flat|The letter's for somebody on Mars. Signed in your hand. It says 'Don't send the ship.' Still want me to post it?
own32|pip|room|hushed|I sent Sedge an apology. Something sent it back. It had my baby teeth inside. Owls don't have teeth.
own03|mica|room|bright|We named a reed after Gary. It falls over whenever someone mentions the lever.
own13|sedge|room|calm|My chick's home. Pip sent a fruit basket. Every apple has the same little bite out of it.
own33|pip|room|awake|Sedge thinks I took up running to get fit. You've heard what's behind me.
own23|brass|room|flat|Our warning came back marked delivered. It says 'Open yesterday.'
own24|brass|room|hushed|The letter's still sealed. It gets heavier every night. It says 'Open yesterday.'
own05|mica|room|bright|What've you got for me, then?
own15|sedge|room|patient|Let me see it, dear. Closer.
own25|brass|room|flat|No refunds. No returns. No smiling.
own35|pip|room|hushed|Trade fast. It counts the pearls.
"""
NAMES = {"ares": "ARES", "zebra": "ZEBRA", "nibs": "NIBS", "kepler": "KEPLER", "reg": "REG", "buttons": "BUTTONS", "gary": "GARY",
	"human": "VOICE", "ship": "SHIP", "zebra_copy": "ZEBRA", "crewman": "RECORDING", "okafor": "RECORDING", "marsh": "RECORDING", "pruitt": "RECORDING", "delacroix": "RECORDING", "spokes": "SPOKESPERSON", "reporter": "REPORTER", "control": "MISSION CONTROL", "ian": "IAN", "shelby": "SHELBY", "ballgame": "RADIO", "wmrd": "WMRD", "operator": "OPERATOR", "dj": "FREE RADIO", "addie": "ADDIE", "mica": "MICA", "sedge": "SEDGE", "brass": "BRASS", "pip": "PIP"}
WHOSE = {"six1": "HALE", "six2": "MARSH", "six3": "PRUITT", "six4": "DELACROIX", "six5": "OKAFOR", "six6": "LINDQVIST", "tp1": "DELACROIX", "tp2": "PRUITT", "tp3": "MARSH", "tp4": "OKAFOR", "tp5": "HALE"}      # these six are signed
WHOSE.update({"perch05": "DELACROIX", "perch07": "DELACROIX", "tea02": "LEAF", "tea03": "LEAF",
	"tea09": "THE OTHER BUTTONS", "tea12": "THE OTHER BUTTONS", "far24": "PRUITT", "far25": "OKAFOR",
	"desk01": "NIGHT DESK", "desk02": "NIGHT DESK", "desk03": "DIRECTOR", "desk04": "NIGHT DESK",
	"desk05": "DIRECTOR", "desk06": "NIGHT DESK", "desk07": "DIRECTOR"})
WHOSE.update({"inn18":"OKAFOR", "inn19":"PRUITT", "inn38":"NIGHT DESK", "inn29":"FRONT DESK", "inn43":"FRONT DESK"})
WHOSE.update({"bell01":"FRONT DESK", "bell15":"EXCHANGE", "bell17":"OKAFOR", "bell18":"PRUITT",
	"bell44":"EXCHANGE", "bell53":"NIGHT DESK", "bell54":"DIRECTOR", "bell55":"NIGHT DESK", "bell56":"EXCHANGE","arc32":"PRUITT","arc33":"OKAFOR","arc88":"OKAFOR","arc110":"NIGHT DESK","arc111":"DIRECTOR","arc112":"NIGHT DESK"})
for k in range(1, 26):
	WHOSE["mc%02d" % k] = "DIRECTOR" if k in (2, 6, 7, 9, 12, 14, 18, 20, 24) else "NIGHT DESK"
out = {}
for l in S.strip().splitlines():
	if not l.strip() or l.startswith("#"): continue
	i, who, ch, mood, text = l.split("|", 4)
	assert i not in out, i
	out[i] = {"who": who, "name": WHOSE.get(i, "MISSION CONTROL" if who == "spokes" and ch == "open" else NAMES[who]), "ch": ch, "mood": mood, "text": text, "click": who not in ("human", "zebra_copy", "wmrd", "operator", "dj", "addie") and ch in ("crew", "open", "pa") and who != "ship"}
# what the radio says back: pieces of lines the crew has already said, cut out of the recordings themselves
for i, who, name, text, src in [("x1", "ares_copy", "ARES", "We are... afraid.", "m33"), ("x2", "ares_copy", "ARES", "This is Ares Actual.", "m33"), ("x3", "okafor_copy", "VOICE", "All six.", "y2"), ("x4", "zebra_copy", "ZEBRA", "What do you want?", "g87"),
	("x5", "ares_copy", "ARES", "Kepler. Keep left. Keep left.", "j43"), ("x6", "ares_copy", "ARES", "Right. You're doing great. Keep going.", "j75"), ("x7", "ares_copy", "ARES", "I can't see you. I'm worried. Come home.", "j77"),
	("x8", "ares_copy", "ARES", "Left. Left. You're doing great.", "j79"), ("x9", "kepler_copy", "KEPLER", "I'm okay.", "j41"),
	("x10", "ares_copy", "ARES", "It's Ares. Open the door.", "n17"), ("x11", "kepler_copy", "KEPLER", "I'm okay. I can see camp. I'm okay.", "j47"), ("x12", "nibs_copy", "NIBS", "It's me. Everything's fine. Open the door.", "n99"),
	("x13", "nibs_copy", "NIBS", "Good night, everybody.", "n99"), ("x14", "ares_copy", "ARES", "Open the door, and just stand in it.", "n17"), ("x15", "nibs_copy", "NIBS", "It's me. I'm still talking.", "n99"),
	# chapter 7: the first crew, taking turns
	("ring1", "marsh", "MARSH", "Who's got the good spoon?", "six2"), ("ring2", "delacroix", "DELACROIX", "I've got it.", "six4"), ("ring3", "pruitt", "PRUITT", "It's your move, Delacroix.", "six3"), ("ring4", "delacroix", "DELACROIX", "I'm in the hold, if anybody wants me.", "six4"),
	("ring5", "human", "LINDQVIST", "Is anyone there?", "six6"), ("ring6", "okafor", "OKAFOR", "We're all in here.", "six5"), ("ring7", "okafor", "OKAFOR", "Come and sit down.", "six5"), ("ring8", "crewman", "HALE", "Goodnight, everybody.", "six1"), ("ring9", "marsh", "MARSH", "Goodnight, then.", "six2"), ("ring10", "crewman", "HALE", "Somebody say it back.", "six1"),
	("ring11", "human", "LINDQVIST", "We can hear you both, singing.", "six6"), ("ring12", "pruitt", "PRUITT", "All's well.", "six3"),
	("ring13", "ares_copy", "ARES", "You're doing great.", "j39"), ("ring14", "zebra_copy", "ZEBRA", "I want it on the record.", "e02"), ("ring15", "buttons_copy", "BUTTONS", "Five more minutes.", "o10"), ("ring16", "reg_copy", "REG", "We have a spare.", "u29"), ("ring17", "reg_copy", "REG", "I'm coming up.", "q49"), ("ring18", "gary_copy", "GARY", "Night.", "q65"),
	("ring19", "ares_copy", "ARES", "Say something.", "q41"),
	# chapter 8: Mission Control, as far as it knows. And then something it was given
	("c1", "spokes_copy", "MISSION CONTROL", "Thank you for calling the First Frontier Initiative.", "j60"), ("c2", "spokes_copy", "MISSION CONTROL", "Wonderful. Wonderful.", "o11"), ("c3", "spokes_copy", "MISSION CONTROL", "There is no risk.", "o06"),
	("c4", "spokes_copy", "MISSION CONTROL", "Is there anything you'd like to say to the people of Earth?", "o07"), ("c5", "spokes_copy", "MISSION CONTROL", "Next question.", "o13"),
	("c6", "gary_copy", "GARY", "May I.", "f65"), ("c7", "gary_copy", "VOICE", "May I. Sit down.", "f65"), ("c8", "gary_copy", "VOICE", "Goodnight. Gary.", "six1"),
	("c9", "ares_copy", "ARES", "Boys and girls!", "b01"), ("c10", "ares_copy", "ARES", "Come on up! There's plenty of room up here!", "b04"), ("c11", "ares_copy", "ARES", "You've been a terrific crowd.", "b18")]:
	assert i not in out, i
	out[i] = {"who": who, "name": name, "ch": "pa", "mood": "cut", "text": text, "click": False, "cut_from": src}
p = os.path.join(os.path.dirname(__file__), "../../game/data/lines.json")
json.dump(out, open(p, "w"), indent=1, ensure_ascii=False)
print(len(out), "lines")
