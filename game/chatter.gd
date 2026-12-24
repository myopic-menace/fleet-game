class_name Chatter
extends RefCounted
## What people say while they fly: short calls in a fight, and small talk when it is quiet.
## Nothing is said again until most of the rest has been heard.

const CALLS := {
	"launch": [["Captain Adeyemi", "Good morning, Lark One. The bay is clear. Take her out gently."], ["Captain Adeyemi", "The doors are open, Lark One. Mind the edges."], ["Captain Adeyemi", "You have the bay to yourself. Off you go."], ["Captain Adeyemi", "Clear ahead, Lark One. We will keep a light on."], ["Captain Adeyemi", "All lamps green. Fly well."]],
	"welcome": [["Captain Adeyemi", "We have you, Lark One. Hands off, we'll bring you in."], ["Captain Adeyemi", "Let go of the stick, Lark One. The deck has you."], ["Captain Adeyemi", "There you are. Sit back, we will do the last bit."], ["Captain Adeyemi", "Welcome back. The bay is yours."], ["Captain Adeyemi", "Caught you, Lark One. Nice and slow."], ["Captain Adeyemi", "Home again. Hands off, please."]],
	"landed": [["Ines", "Not bad at all. Breakfast?"], ["Ines", "All in one piece. I will tell the deck crew to look disappointed."], ["Ines", "That was a tidy landing. I am not jealous."], ["Tobin", "Home! I can smell toast. Is that toast?"], ["Tobin", "I call the good chair!"], ["Tobin", "Nobody move. I want to remember this parking."],
		["Wick", "Engines off. I like that sound."], ["Wick", "Quiet deck, warm lamps. That will do."], ["Sefa", "Boots off before the carpet, everybody."], ["Sefa", "There. Now somebody put the kettle on."], ["Rook", "I have landed on worse. I have been asked to leave better."], ["Rook", "Down. My knees thank you."], ["Linnet", "Is it always this bright in here? I love it."], ["Linnet", "We are back! Who do I tell that we are back?"],
		["Captain Adeyemi", "Down and safe. Get something to eat, Lark One."], ["Captain Adeyemi", "Good flying. The deck crew will take it from here."], ["Captain Adeyemi", "Lamps out in ten minutes, Lark One. Well done."]],
	"landed_softly": [["Captain Adeyemi", "You are home. Take your time getting out."], ["Captain Adeyemi", "Down safe. That is enough for one day."], ["Captain Adeyemi", "Get some rest, Lark One."]],
	"kill": [["Ines", "Got one."], ["Ines", "That is another."], ["Ines", "Down. Next."], ["Ines", "One less."], ["Ines", "Mine, thank you."],
		["Tobin", "Woo! Got him!"], ["Tobin", "I hit it! I actually hit it!"], ["Tobin", "And stay down! Please!"], ["Tobin", "Somebody write that one down!"], ["Tobin", "That was on purpose!"],
		["Wick", "That one is done."], ["Wick", "Sorry. Not very sorry."], ["Wick", "I used to teach that move."], ["Wick", "He never did look up."],
		["Sefa", "And stay out."], ["Sefa", "Off my road."], ["Sefa", "Manners, I said."], ["Sefa", "Another one for the scrap yard."], ["Rook", "Somebody had to."], ["Rook", "He owed me money."], ["Rook", "One fewer at the table."], ["Rook", "I did send him a letter first."], ["Linnet", "Shoo!"], ["Linnet", "I did tell him to leave."], ["Linnet", "That one will not nibble anything again."], ["Linnet", "Was that me? That was me!"], ["Linnet", "I said please first. You all heard me."]],
	"player_kill": [["Ines", "Nice shot."], ["Ines", "Clean. Very clean."], ["Ines", "I was about to get that one."], ["Ines", "Good. Do that again."],
		["Tobin", "Did you see that?"], ["Tobin", "Oh, that was lovely."], ["Tobin", "Lark One does it again!"], ["Tobin", "I am telling everybody about that one."],
		["Wick", "I am glad I am on this side now."], ["Wick", "They will talk about that."], ["Sefa", "That is how you do it."], ["Sefa", "Good eyes, that one."],
		["Captain Adeyemi", "Nice flying, Lark One."], ["Captain Adeyemi", "The whole deck saw that."], ["Captain Adeyemi", "Very good. Next."], ["Rook", "I am glad that we stopped fighting each other."], ["Rook", "You have been practising."], ["Linnet", "Oh, very neat."], ["Linnet", "You are good at weeding."], ["Linnet", "Do that again, I was looking the wrong way!"]],
	"streak": [["Ines", "Leave some for us."], ["Ines", "I have stopped counting. Tobin has not."], ["Tobin", "Are you even blinking?"], ["Tobin", "That is three! In a row! I am going to need more fingers!"],
		["Wick", "I would run, if I were them."], ["Sefa", "Somebody had a good breakfast."], ["Captain Adeyemi", "Remind me never to argue with you, Lark One."], ["Rook", "I used to have nightmares about this. It is much nicer from here."], ["Linnet", "Like leaves off a branch!"], ["Linnet", "Is there a prize? There should be a prize."]],
	"tail": [["Ines", "Behind you!"], ["Ines", "Break left, break left!"], ["Ines", "One on your six. Turn hard."], ["Ines", "Do not fly straight. Whatever you do."],
		["Tobin", "Uh, there's one behind you."], ["Tobin", "You have a friend! It is not a friend!"], ["Tobin", "Wiggle! Wiggle, wiggle!"],
		["Wick", "Check your tail, Lark One."], ["Wick", "He is lining up. Move."], ["Sefa", "One on your back, friend."], ["Sefa", "You are being followed, dear."], ["Rook", "Behind you. I would know, I taught him that."], ["Rook", "Turn. Now, please."], ["Linnet", "There is one on your tail! It is ever so rude!"], ["Linnet", "Duck! Do ships duck?"], ["Linnet", "Somebody is behind you, and he has not knocked!"]],
	"low": [["Ines", "Shields are gone. Cover me."], ["Ines", "That one hurt. I need a moment."], ["Ines", "I have red lights. A lot of red lights."],
		["Tobin", "Help would be lovely right now."], ["Tobin", "Bits are coming off! Important bits!"], ["Tobin", "I would like to swap places with somebody."],
		["Wick", "I am taking a lot of hits."], ["Wick", "They have not forgiven me, I think."], ["Sefa", "I could use some company here."], ["Sefa", "She is holding. Only just."], ["Rook", "I am too old for this many holes."], ["Rook", "A little help. I shall deny that I asked."], ["Linnet", "They are pulling bits off me!"], ["Linnet", "I would like to go behind something large."], ["Linnet", "Four years alone, and nobody ever shot at me. I did not know how lucky I was."]],
	"again": [["Ines", "Back in the fight."], ["Ines", "Fixed it. Do not ask how."], ["Tobin", "Okay. Okay, I'm still here."], ["Tobin", "I taped it! It is fine! It is taped!"],
		["Wick", "Patched up. Still with you."], ["Wick", "Where were we?"], ["Sefa", "Takes more than that."], ["Sefa", "Old ships mend quickly."], ["Rook", "I have had worse from the school choir."], ["Rook", "Still here. It is a habit."], ["Linnet", "All patched! I used moss."], ["Linnet", "There. New growth."], ["Linnet", "It is all right. I found the other switch."]],
	"carrier": [["Captain Adeyemi", "We are taking hits here."], ["Captain Adeyemi", "Shields are holding."], ["Captain Adeyemi", "There goes the good crockery. A little help, please."],
		["Captain Adeyemi", "They are getting through to us, Larks."], ["Ines", "They are on the carrier. Turn back!"], ["Tobin", "Hey! We live there!"]],
	"rocks": [["Ines", "Watch the rocks."], ["Ines", "Rocks. Big ones. In front of you."], ["Tobin", "The rocks are winning, Lark One!"], ["Sefa", "Mind the stones, now."], ["Wick", "Rocks do not move over. I have asked."], ["Rook", "Those are rocks, Lark One. We do not land on those."], ["Linnet", "Mind the stones! Things live on them!"], ["Linnet", "That is a rock! That is also a rock!"]],
	"clear": [["Ines", "Clear on this side."], ["Captain Adeyemi", "That is all of them. Well done."], ["Tobin", "Is that it? That is it! Ha!"], ["Ines", "Nothing on the screen. I like it like that."],
		["Wick", "Gone. All of them."], ["Sefa", "Quiet again. Lovely."], ["Captain Adeyemi", "Clear skies. Check your ships, and breathe."], ["Rook", "Quiet. I never do trust it. But it is pleasant."], ["Linnet", "All gone. Listen to that. You can hear yourself grow."], ["Linnet", "Is it over? Can we have toast now?"]],
	"order-1": [["Ines", "Fighting freely."], ["Ines", "Picking my own."], ["Tobin", "Off the lead!"], ["Tobin", "I get to choose? I get to choose!"], ["Wick", "My way, then."], ["Wick", "As I see fit. Good."], ["Sefa", "Suits me."], ["Sefa", "I never did like being told."], ["Rook", "I generally do."], ["Linnet", "I shall just wander about, then."], ["Linnet", "Nobody has told me what to do since I was fourteen. I will manage."]],
	"order0": [["Ines", "I've got your target."], ["Ines", "That one. Understood."], ["Tobin", "Going in!"], ["Tobin", "The one you are pointing at? That one? Got it!"], ["Wick", "I see it."], ["Wick", "Consider it done."], ["Sefa", "On it."], ["Sefa", "Right behind you."], ["Rook", "That one. With pleasure."], ["Linnet", "The noisy one? Right you are."], ["Linnet", "I see him. He has not seen me."]],
	"order1": [["Ines", "Covering the carrier."], ["Ines", "Nothing gets near it."], ["Tobin", "On my way."], ["Tobin", "Guarding the kitchen! I mean, the carrier!"], ["Wick", "Going back to the carrier."], ["Wick", "I will watch the door."], ["Sefa", "Nobody touches that ship."], ["Sefa", "Going to stand in the way."], ["Rook", "I shall stand by your front door. Imagine that."], ["Linnet", "I will mind the big one."], ["Linnet", "The one with the kitchen? Nobody touches the kitchen."]],
	"order1far": [["Ines", "Nobody gets past me."], ["Ines", "Standing guard."], ["Tobin", "I will be the wall! I have always wanted to be a wall!"], ["Tobin", "Nobody gets through! Probably!"], ["Wick", "I have the door."], ["Wick", "They will have to ask me first."], ["Sefa", "Get behind me, then."], ["Sefa", "I have stood in front of worse."], ["Rook", "A bodyguard. At my age."], ["Rook", "They all know my face. That should do it."], ["Linnet", "I shall be very large and very cross."], ["Linnet", "Nobody is getting by. I had ten older cousins. I know how it is done."]],
	"order2": [["Ines", "On your wing."], ["Ines", "Close. Lead on."], ["Tobin", "Right beside you, Lark One."], ["Tobin", "I could knock on your window!"], ["Wick", "Close as paint."], ["Wick", "With you."], ["Sefa", "Right here."], ["Sefa", "Not going anywhere."], ["Rook", "Beside you. Do not make a speech about it."], ["Linnet", "Close as bark."], ["Linnet", "Coming! It is nicer with company."]],
	"order3": [["Ines", "Falling back."], ["Ines", "Giving ground."], ["Tobin", "Backing off, backing off."], ["Tobin", "Running away! In good order!"], ["Wick", "Pulling back."], ["Wick", "I am good at leaving."], ["Sefa", "I am out, for now."], ["Sefa", "Taking a breather."], ["Rook", "I know the way out. I always do."], ["Linnet", "Back to the roots, everybody."], ["Linnet", "Going! I was going anyway!"]],
	"fleet-1": [["Captain Brandt", "Frigates, fight as you see fit."], ["Captain Brandt", "Free hand. My favourite order."]],
	"fleet0": [["Captain Brandt", "All frigates, that one. Together now."], ["Captain Brandt", "Your target is our target, Lark One."]],
	"fleet1": [["Captain Brandt", "Closing around the carrier. Nothing gets past us."], ["Captain Brandt", "Frigates, make a wall."]],
	"fleet1far": [["Captain Brandt", "We will stand in the way. We are good at being in the way."], ["Captain Brandt", "Frigates, close in. Nobody gets by."]],
	"fleet2": [["Captain Brandt", "Coming to you, Lark One. We are not quick, but we are coming."], ["Captain Brandt", "Frigates, form on the Lark."]],
	"fleet3": [["Captain Brandt", "Pulling out of the line. Shields first, then plates."], ["Captain Brandt", "Falling back to mend. Keep them busy for us."]],
	"fleet_plain": [["Captain Brandt", "Plain Sailing is here, Lark One. On time, as usual."]],
	"fleet_kettle": [["Captain Brandt", "Kettle On is with you. If you get hurt, fly close to her."]],
	"fleet_sorry": [["Captain Brandt", "So Sorry is here. She says that she is sorry about the noise."]],
	"fleet_night": [["Captain Brandt", "Night Light is here, with every lamp lit. Let them shoot at her. She likes it."]],
	"fleet_down": [["Captain Brandt", "She is finished, but everybody is off. They even saved the teapot. We will tow her home."]],
	"frigate_low": [["Captain Brandt", "One of ours is burning. Pull us out, or hurry."], ["Captain Brandt", "We cannot take much more of this."]],
	"big": [["Ines", "The big one is going. Give it room!"], ["Tobin", "Oh, that is a lot of ship. That was a lot of ship."], ["Wick", "I never thought I would see one of those break."], ["Sefa", "Down she goes."], ["Captain Adeyemi", "That is their heavy gone. Good work, everybody."], ["Rook", "I once dreamed of owning one of those. It was a bad dream."], ["Linnet", "Timber!"], ["Linnet", "It took them years to build that. What a waste of a good lamp."]],
}

## Small talk. Everybody in it has to be there.
const TALK := [
	[["Tobin", "Ines? What is the first thing you will eat when we are back?"], ["Ines", "Soup."], ["Tobin", "You always say soup."], ["Ines", "It is always soup."]],
	[["Tobin", "Do you think that rock looks like the captain?"], ["Ines", "No."], ["Captain Adeyemi", "Which rock?"], ["Tobin", "No rock, Captain."]],
	[["Tobin", "I have named my ship."], ["Ines", "It has a number, Tobin."], ["Tobin", "It has a number and a name. She is called Margaret."]],
	[["Ines", "Your left engine is rattling."], ["Tobin", "That is my lunch box."]],
	[["Tobin", "How do you stay so calm out here, Ines?"], ["Ines", "I count things."], ["Tobin", "What sort of things?"], ["Ines", "At the moment, how often you talk."]],
	[["Ines", "It is quiet. I always want to say something when it is this quiet."], ["Tobin", "Like what?"], ["Ines", "I never think of anything in time."]],
	[["Tobin", "If you fly backwards, does the clock go backwards?"], ["Ines", "Please do not try it."], ["Tobin", "I have already tried it."]],
	[["Captain Adeyemi", "Who has been at the biscuits on the bridge?"], ["Tobin", "What biscuits?"], ["Captain Adeyemi", "Thank you, Tobin. That was all I needed."]],
	[["Tobin", "I had a dream that we were all fish."], ["Ines", "Was I a good fish?"], ["Tobin", "You were an excellent fish."]],
	[["Ines", "My mother asked if I am eating properly."], ["Tobin", "What did you tell her?"], ["Ines", "I told her about the soup."]],
	[["Tobin", "What is the biggest number you can think of?"], ["Ines", "Eleven."], ["Tobin", "That is not very big."], ["Ines", "It is when it is raiders."]],
	[["Captain Adeyemi", "Larks, the cook wants to know who is in for supper."], ["Tobin", "Me!"], ["Ines", "Me."], ["Captain Adeyemi", "Lark One gets a double helping. Do not tell the others."]],
	[["Tobin", "I can see my cabin window from here! I left the light on."], ["Captain Adeyemi", "I can see it as well, Tobin."]],
	[["Ines", "Look at that colour, over there. There is not a word for that."], ["Tobin", "Blue?"], ["Ines", "You have no poetry in you at all."]],
	[["Tobin", "Would you rather fight one raider as big as the carrier, or a hundred as big as a cat?"], ["Ines", "Are they angry cats?"], ["Tobin", "All cats are angry."]],
	[["Tobin", "I bet I could get through that gap."], ["Ines", "I bet you could get stuck in that gap."]],
	[["Ines", "When I was small, I thought the stars were holes."], ["Tobin", "In what?"], ["Ines", "I never got as far as that."]],
	[["Tobin", "Knock knock."], ["Ines", "No."], ["Tobin", "You have to say, who is there."], ["Ines", "I know who is there. You have been there all day."]],
	[["Captain Adeyemi", "Somebody has written a poem on the hangar wall."], ["Ines", "Is it any good?"], ["Captain Adeyemi", "It rhymes engine with engine."], ["Tobin", "It is a very good word."]],
	[["Tobin", "My gran says that you should wave at every ship you pass."], ["Ines", "Even at raiders?"], ["Tobin", "She says it puts them off."]],
	[["Ines", "Tobin, are you singing?"], ["Tobin", "No."], ["Ines", "Your radio is on."], ["Tobin", "Then yes."]],
	[["Tobin", "I fixed the squeak in my seat."], ["Ines", "How?"], ["Tobin", "I sit very still."]],
	[["Wick", "On the other side, nobody talked while they flew."], ["Tobin", "Not at all? What did you do all day?"], ["Wick", "We listened to you, mostly."]],
	[["Wick", "Tobin, you told a joke in the spring. About a goat."], ["Tobin", "You heard that?"], ["Wick", "Eleven ships heard it. We never got the ending."]],
	[["Wick", "Nobody has ever kept a chair for me before."], ["Tobin", "It is the wobbly one."], ["Wick", "I know. I like it."]],
	[["Wick", "What is the tea like, over here?"], ["Captain Adeyemi", "Strong, and free of charge."], ["Wick", "Then I have made a good decision."]],
	[["Sefa", "Thirty years on haulers, and nobody ever asked me to go faster."], ["Tobin", "And how is it?"], ["Sefa", "I have some regrets about the thirty years."]],
	[["Sefa", "Who tied down that crate in the hangar?"], ["Tobin", "I did."], ["Sefa", "That was not a knot, love. That was a wish."]],
	[["Sefa", "There is stew in the mess tonight. I made it."], ["Tobin", "What is in it?"], ["Sefa", "Eat it first. Then ask."]],
	[["Sefa", "You all fly as if you are late for something."], ["Captain Adeyemi", "We usually are."]],
	[["Rook", "Your captain offered me a biscuit this morning."], ["Tobin", "That is how it starts."], ["Rook", "That is what I was afraid of."]],
	[["Tobin", "Rook? Did we ever nearly shoot each other down?"], ["Rook", "Twice."], ["Tobin", "Who was winning?"], ["Rook", "The biscuit is very good, Tobin. Let us talk about the biscuit."]],
	[["Rook", "I have left the station in charge of the school teacher for the day."], ["Captain Adeyemi", "And?"], ["Rook", "They have asked me not to hurry back."]],
	[["Ines", "Rook, you still fly as if you expect to be shot at."], ["Rook", "I am always so pleased when I am not."]],
	[["Rook", "You used to hum on the open channel. The whole of my wing knew the tune."], ["Ines", "That was not me."], ["Rook", "They will be sorry to hear it. They wrote words."]],
	[["Linnet", "What is that noise?"], ["Tobin", "Which noise?"], ["Linnet", "Exactly. Where are all the birds?"]],
	[["Linnet", "Your carrier has a plant in the mess. It is very sad."], ["Tobin", "It is plastic."], ["Linnet", "That would explain it."]],
	[["Linnet", "I have never been this far from a tree."], ["Captain Adeyemi", "How is it?"], ["Linnet", "Tidy."]],
	[["Linnet", "How do you people tell what time of year it is?"], ["Ines", "We look at the calendar."], ["Linnet", "And nothing falls on you?"]],
	[["Linnet", "Tobin showed me a film last night. A man and a woman could not decide about a train."], ["Tobin", "It is the best film there is."], ["Linnet", "I shouted at them to get on it. Everybody turned round."]],
	[["Linnet", "How many people live on your carrier?"], ["Ines", "Two hundred and twelve."], ["Linnet", "I have learned forty of them. Please do not hire anybody until I am done."]],
	[["Linnet", "Somebody taught me a card game yesterday. I won nine lamps and a boot."], ["Rook", "Eight lamps. I am keeping the ninth until you tell me how."]],
	[["Linnet", "Does anybody else lie awake because of the snoring?"], ["Captain Adeyemi", "That is the ventilation, Linnet."], ["Linnet", "It is called Tobin, Captain."]],
	[["Rook", "Linnet, is it true that you talk to them?"], ["Linnet", "Every day."], ["Rook", "And do they listen?"], ["Linnet", "Better than most people. They cannot leave."]],
	[["Captain Adeyemi", "Larks, ignore the call for help on the open channel."], ["Tobin", "Is somebody hurt?"], ["Captain Adeyemi", "It is Margot. Her bowl is half full."]],
	[["Ines", "There is a cat in my seat."], ["Tobin", "Which one?"], ["Ines", "I stopped to say good morning to Chip. So, Ash."]],
	[["Captain Adeyemi", "Nobody land, please. Chip has rolled over in the middle of the deck."], ["Tobin", "Can we go round her?"], ["Captain Adeyemi", "We can wait until she is finished."]],
	[["Tobin", "Somebody has been in the biscuit tin."], ["Ines", "The tin was locked."], ["Tobin", "Alice."], ["Ines", "Alice."]],
	[["Sefa", "Why is there a cable moving about in the hangar?"], ["Tobin", "Magnus has got the other end."], ["Sefa", "Magnus has got the same end, love. He is going round."]],
	[["Rook", "A grey cat sat on my report until I looked at him."], ["Ines", "That is Ash."], ["Rook", "He has signed it. With a foot."]],
	[["Linnet", "The small black cat has taken my glove."], ["Captain Adeyemi", "That is Alice. She will bring you one back."], ["Linnet", "Mine?"], ["Captain Adeyemi", "One."]],
	[["Tobin", "There is a very old game on the mess computer. It is called Envoy."], ["Ines", "What do you do in it?"], ["Tobin", "You talk to everybody until nobody is cross."], ["Ines", "That sounds harder than this."]],
	[["Ines", "Captain, your light was on all night."], ["Captain Adeyemi", "It was a puzzle. You colour in the squares until there is a picture."], ["Ines", "What was it?"], ["Captain Adeyemi", "Us."]],
	[["Sefa", "You two fly like a pair of old gates."], ["Rook", "I have been called worse, by better cooks."], ["Sefa", "No, you have not."]],
]

static var _heard: Array[String] = []
static var _talked: Array[int] = []

## One of the calls for a moment, from somebody who is there, and as long as possible since it was last heard.
static func pick(kind: String, there: Callable) -> Array:
	var found: Array = CALLS[kind].filter(func(c: Array) -> bool: return there.call(c[0]))
	if found.is_empty():
		return []
	var fresh := found.filter(func(c: Array) -> bool: return not c[1] in _heard)
	if fresh.is_empty(): # all of them heard: the older half may come round again
		found.sort_custom(func(a: Array, b: Array) -> bool: return _heard.find(a[1]) < _heard.find(b[1]))
		fresh = found.slice(0, maxi(found.size() / 2, 1))
	var c: Array = fresh.pick_random()
	_heard.erase(c[1])
	_heard.append(c[1])
	return c

## A bit of conversation, or nothing.
static func small_talk(there: Callable) -> Array:
	var free := range(TALK.size()).filter(func(i: int) -> bool: return not i in _talked and TALK[i].all(func(c: Array) -> bool: return there.call(c[0])))
	if free.is_empty():
		return []
	var i: int = free.pick_random()
	_talked.append(i)
	if _talked.size() > TALK.size() * 2 / 3:
		_talked.pop_front()
	return TALK[i]
