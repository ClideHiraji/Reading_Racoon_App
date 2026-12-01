"""Lesson stories: real Filipino folk tales retold in short Grade 1 sentences, with their questions.

Every story keeps the tale's real characters, events and ending (only cruel parts are softened) and
names where it came from. Draft for teacher review.
- Sources: Dean S. Fansler, Filipino Popular Tales (1921), and Mabel Cook Cole, Philippine Folk Tales
  (1916), both public domain on Project Gutenberg. The printed tales are long and for adults, so they
  are retold, not copied.
- One story per story lesson, and every question in that lesson is about it (GameStyles.OWN_QUESTIONS
  for What Next and Story Detective; Story Shuffle takes only these sequence questions):
  World 3 What Next, World 4 Story Detective and Story Shuffle, World 5 What Next, Story Detective
  and Story Shuffle.
- Medium length, quick to read: about 60 words in World 3, 70-90 in World 4, 85-110 in World 5
  (caps 60 / 100 / 130, tests check them).
- The bridge track reads Worlds 3-4 in Filipino and World 5 in English; the English track reads all
  of them in English.
A question is (competency, prompt, "answer|wrong|wrong", what the story says). The answer is
moved to a different place in each question. A Story Shuffle story has "events" (in story order) and
"sets": which events each question puts in order (3 events easy, 4 medium, 5 hard).
"""

FANSLER = ("Dean S. Fansler, Filipino Popular Tales (1921)", "https://www.gutenberg.org/ebooks/8299")
COLE = ("Mabel Cook Cole, Philippine Folk Tales (1916)", "https://www.gutenberg.org/ebooks/12814")
HINT = {"en": "Read the story again. Look for the answer.", "fil": "Basahin muli ang kuwento. Hanapin ang sagot."}
EXPLAIN = {"en": "The story says: %s", "fil": "Sabi sa kuwento: %s"}
ORDER_HINT = {"en": "Read the story again. What happened first?",
              "fil": "Basahin muli ang kuwento. Ano ang unang nangyari?"}
# The same cue words the Story Shuffle slots show (order_tiles_task.gd CUES).
CUES = {"en": ["First", "Next", "Then", "After that", "Last"], "fil": ["Una", "Sunod", "Pagkatapos", "Saka", "Huli"]}

STORIES = [
    # --- World 3: What Next -------------------------------------------------------------------------
    {"key": "croc", "world": 3, "lesson": "what_next", "scene": "river", "book": FANSLER,
     "tale": "The Monkey and the Crocodile (Tagalog version)", "teller": "Engracio Abasola, of Manila",
     "en": ("The Monkey and the Crocodile",
            "A monkey wants to cross the river. He asks a crocodile for help. \"Sit on my back,\" says the "
            "crocodile. In the river, he laughs. \"I will eat your liver!\" The monkey says, \"I left it on the "
            "macopa tree. Let us go back.\" Back on land, he runs up the tree. \"I am a fool,\" says the crocodile.",
            [("2a", "Who wants to cross the river?", "the monkey|the crocodile|the turtle", "A monkey wants to cross the river."),
             ("2a", "Who does the monkey ask for help?", "the crocodile|a bird|a carabao", "He asks a crocodile for help."),
             ("2a", "Where does the monkey sit?", "on the crocodile's back|on a boat|on a log", "\"Sit on my back,\" says the crocodile."),
             ("2a", "What does the crocodile want to eat?", "the monkey's liver|macopa fruit|fish", "\"I will eat your liver!\""),
             ("2a", "Where does the monkey say his liver is?", "on the macopa tree|in the river|in his house", "\"I left it on the macopa tree.\""),
             ("2f", "Why do they go back?", "The monkey says his liver is on the tree.|It starts to rain.|The crocodile is tired.", "\"I left it on the macopa tree. Let us go back.\""),
             ("2d", "What does the monkey do on land?", "He runs up the tree.|He jumps in the river.|He goes to sleep.", "Back on land, he runs up the tree."),
             ("2a", "Who says, \"I am a fool\"?", "the crocodile|the monkey|a bird", "\"I am a fool,\" says the crocodile."),
             ("2d", "What kind of animal is the monkey?", "clever|lazy|sleepy", "\"I left it on the macopa tree. Let us go back.\" Back on land, he runs up the tree.")]),
     "fil": ("Ang Matsing at ang Buwaya",
             "Gustong tumawid ng matsing sa ilog. Humingi siya ng tulong sa buwaya. \"Sumakay ka sa likod ko,\" "
             "sabi ng buwaya. Sa gitna ng ilog, tumawa ang buwaya. \"Kakainin ko ang atay mo!\" Sabi ng matsing, "
             "\"Naiwan ko ito sa puno ng makopa. Bumalik tayo.\" Pagdating sa pampang, umakyat sa puno ang matsing. "
             "\"Naloko ako!\" sabi ng buwaya.",
             [("2a", "Sino ang gustong tumawid sa ilog?", "ang matsing|ang buwaya|ang pagong", "Gustong tumawid ng matsing sa ilog."),
              ("2a", "Kanino humingi ng tulong ang matsing?", "sa buwaya|sa ibon|sa kalabaw", "Humingi siya ng tulong sa buwaya."),
              ("2a", "Saan sumakay ang matsing?", "sa likod ng buwaya|sa bangka|sa troso", "\"Sumakay ka sa likod ko,\" sabi ng buwaya."),
              ("2a", "Ano ang gustong kainin ng buwaya?", "ang atay ng matsing|ang makopa|ang isda", "\"Kakainin ko ang atay mo!\""),
              ("2a", "Saan daw naiwan ng matsing ang atay niya?", "sa puno ng makopa|sa ilog|sa bahay niya", "\"Naiwan ko ito sa puno ng makopa.\""),
              ("2f", "Bakit sila bumalik?", "Sabi ng matsing, naiwan sa puno ang atay niya.|Umulan nang malakas.|Pagod na ang buwaya.", "\"Naiwan ko ito sa puno ng makopa. Bumalik tayo.\""),
              ("2d", "Ano ang ginawa ng matsing pagdating sa pampang?", "Umakyat siya sa puno.|Tumalon siya sa ilog.|Natulog siya.", "Pagdating sa pampang, umakyat sa puno ang matsing."),
              ("2a", "Sino ang nagsabing \"Naloko ako!\"?", "ang buwaya|ang matsing|ang ibon", "\"Naloko ako!\" sabi ng buwaya."),
              ("2d", "Anong klaseng hayop ang matsing?", "matalino|tamad|antukin", "\"Naiwan ko ito sa puno ng makopa. Bumalik tayo.\" Pagdating sa pampang, umakyat sa puno ang matsing.")])},

    # --- World 4: Story Detective -------------------------------------------------------------------
    {"key": "hoof", "world": 4, "lesson": "story_detective", "scene": "mountain", "book": FANSLER,
     "tale": "An Unequal Match; or, Why the Carabao's Hoof is Split", "teller": "Godofredo Rivera, a Tagalog from Pagsanjan, La Laguna",
     "en": ("Why the Carabao's Hoof Is Split",
            "A turtle wants to be friends with a carabao. \"You are too slow,\" says the carabao. The turtle gets "
            "angry. \"Let us race over seven hills!\" The carabao asks for three days to get ready. The turtle puts "
            "a turtle friend on top of each hill. On race day, the carabao runs fast. But at every hill, a turtle "
            "shouts, \"Here I am!\" At the seventh hill, the carabao gets angry and kicks the turtle. The hard shell "
            "does not break. But the carabao's hoof splits in two.",
            [("2a", "Who wants to be friends?", "the turtle|the carabao|the monkey", "A turtle wants to be friends with a carabao."),
             ("2a", "What does the carabao say to the turtle?", "\"You are too slow.\"|\"You are too big.\"|\"You are too loud.\"", "\"You are too slow,\" says the carabao."),
             ("2c", "How does the turtle feel then?", "angry|happy|sleepy", "The turtle gets angry."),
             ("2a", "How many hills do they race over?", "seven|three|two", "\"Let us race over seven hills!\""),
             ("2a", "How many days does the carabao ask for?", "three|seven|two", "The carabao asks for three days to get ready."),
             ("2f", "How does the turtle win?", "His friends wait on the hills.|He runs very fast.|He rides on the carabao.", "The turtle puts a turtle friend on top of each hill."),
             ("2a", "What does a turtle shout at every hill?", "\"Here I am!\"|\"Run faster!\"|\"Stop!\"", "But at every hill, a turtle shouts, \"Here I am!\""),
             ("2a", "What does the carabao do at the seventh hill?", "He kicks the turtle.|He goes to sleep.|He says sorry.", "At the seventh hill, the carabao gets angry and kicks the turtle."),
             ("2f", "Why does the turtle's shell not break?", "It is hard.|It is soft.|It is wet.", "The hard shell does not break."),
             ("2a", "What splits in two?", "the carabao's hoof|the turtle's shell|the hill", "But the carabao's hoof splits in two.")]),
     "fil": ("Bakit Hati ang Kuko ng Kalabaw",
             "Gusto ni Pagong na maging kaibigan si Kalabaw. \"Napakabagal mo,\" sabi ni Kalabaw. Nagalit si Pagong. "
             "\"Magkarera tayo sa pitong burol!\" Humingi si Kalabaw ng tatlong araw para maghanda. Naglagay si Pagong "
             "ng kaibigang pagong sa tuktok ng bawat burol. Sa araw ng karera, mabilis tumakbo si Kalabaw. Pero sa "
             "bawat burol, may pagong na sumisigaw, \"Narito ako!\" Sa ikapitong burol, nagalit si Kalabaw at sinipa "
             "ang pagong. Hindi nabasag ang matigas na talukab ni Pagong. Pero nahati sa dalawa ang kuko ni Kalabaw.",
             [("2a", "Sino ang gustong makipagkaibigan?", "si Pagong|si Kalabaw|si Matsing", "Gusto ni Pagong na maging kaibigan si Kalabaw."),
              ("2a", "Ano ang sabi ni Kalabaw kay Pagong?", "\"Napakabagal mo.\"|\"Napakalaki mo.\"|\"Napakaingay mo.\"", "\"Napakabagal mo,\" sabi ni Kalabaw."),
              ("2c", "Ano ang naramdaman ni Pagong?", "galit|masaya|antok", "Nagalit si Pagong."),
              ("2a", "Ilang burol ang tatakbuhin nila?", "pito|tatlo|dalawa", "\"Magkarera tayo sa pitong burol!\""),
              ("2a", "Ilang araw ang hiningi ni Kalabaw para maghanda?", "tatlo|pito|dalawa", "Humingi si Kalabaw ng tatlong araw para maghanda."),
              ("2f", "Paano nanalo si Pagong?", "Naghintay ang mga kaibigan niya sa mga burol.|Tumakbo siya nang napakabilis.|Sumakay siya kay Kalabaw.", "Naglagay si Pagong ng kaibigang pagong sa tuktok ng bawat burol."),
              ("2a", "Ano ang sinisigaw ng pagong sa bawat burol?", "\"Narito ako!\"|\"Bilisan mo!\"|\"Tumigil ka!\"", "Pero sa bawat burol, may pagong na sumisigaw, \"Narito ako!\""),
              ("2a", "Ano ang ginawa ni Kalabaw sa ikapitong burol?", "Sinipa niya ang pagong.|Natulog siya.|Humingi siya ng tawad.", "Sa ikapitong burol, nagalit si Kalabaw at sinipa ang pagong."),
              ("2f", "Bakit hindi nabasag ang talukab ni Pagong?", "Matigas ito.|Malambot ito.|Basa ito.", "Hindi nabasag ang matigas na talukab ni Pagong."),
              ("2a", "Ano ang nahati sa dalawa?", "ang kuko ni Kalabaw|ang talukab ni Pagong|ang burol", "Pero nahati sa dalawa ang kuko ni Kalabaw.")])},

    # --- World 4: Story Shuffle ---------------------------------------------------------------------
    {"key": "crow", "world": 4, "lesson": "story_shuffle", "scene": "grove", "book": FANSLER,
     "tale": "The Greedy Crow", "teller": "Agapito O. Gaa, from Taal, Batangas",
     "sets": [(0, 1, 2), (1, 2, 3), (2, 3, 4), (3, 4, 5), (0, 2, 4), (1, 3, 5), (0, 1, 2, 3), (2, 3, 4, 5), (0, 2, 3, 5),
              (0, 1, 2, 3, 4), (1, 2, 3, 4, 5)],   # five events: the hard ones, for a child who has mastered it
     "en": ("The Greedy Crow",
            "A crow finds some meat. He eats it on top of a tree. A small bird flies by with a dead rat. \"Give me "
            "some!\" says the crow. The small bird does not stop. The crow leaves his meat and chases the small bird. "
            "But she is too fast. A hawk sees the meat and takes it. Now the crow has nothing to eat.",
            ["A crow finds some meat.", "He eats it on top of a tree.", "A small bird flies by with a rat.",
             "The crow chases the small bird.", "A hawk takes the meat.", "Now the crow has nothing to eat."]),
     "fil": ("Ang Sakim na Uwak",
             "May nakitang karne ang uwak. Kinain niya ito sa itaas ng puno. Dumaan ang maliit na ibon na may "
             "dalang daga. \"Bigyan mo ako!\" sabi ng uwak. Hindi tumigil ang maliit na ibon. Iniwan ng uwak ang "
             "karne at hinabol ang maliit na ibon. Pero mas mabilis ang ibon. Nakita ng lawin ang karne at kinuha "
             "ito. Wala nang pagkain ang uwak.",
             ["May nakitang karne ang uwak.", "Kinain niya ito sa itaas ng puno.",
              "Dumaan ang maliit na ibon na may dalang daga.", "Hinabol ng uwak ang maliit na ibon.",
              "Kinuha ng lawin ang karne.", "Wala nang pagkain ang uwak."])},

    # --- World 5: What Next (English on both tracks) -------------------------------------------------
    {"key": "coconuts", "world": 5, "lesson": "what_next", "scene": "village", "book": COLE,
     "tale": "The Man with the Cocoanuts", "teller": "a Tinguian tale",
     "en": ("The Man with the Coconuts",
            "A man loaded his horse with many coconuts. He wanted to get home fast. On the road, he met a boy. The "
            "boy said, \"If you go slowly, you will get home soon. If you go fast, it will take you all day.\" The "
            "man did not listen. He made his horse go fast. But the coconuts kept falling off the horse. Each time, "
            "he had to stop and pick them up. The man got home only at night. Going slowly would have been faster. "
            "As people say, \"Haste makes waste.\"",
            [("2a", "What did the man carry on his horse?", "coconuts|mangoes|rice", "A man loaded his horse with many coconuts."),
             ("2a", "Who did the man meet on the road?", "a boy|a farmer|a dog", "On the road, he met a boy."),
             ("2a", "What did the boy tell him?", "Go slowly to get home soon.|Go fast to get home soon.|Stay here tonight.", "\"If you go slowly, you will get home soon.\""),
             ("2a", "What did the man do?", "He made his horse go fast.|He went slowly.|He stayed with the boy.", "The man did not listen. He made his horse go fast."),
             ("2a", "What kept falling off the horse?", "the coconuts|the man|the boy's hat", "But the coconuts kept falling off the horse."),
             ("2a", "What did the man do each time?", "He stopped and picked them up.|He left them on the road.|He ate them.", "Each time, he had to stop and pick them up."),
             ("2a", "When did the man get home?", "at night|in the morning|at noon", "The man got home only at night."),
             ("2f", "Why did the man get home late?", "The coconuts kept falling off.|The horse fell asleep.|He got lost.", "But the coconuts kept falling off the horse."),
             ("2d", "What does \"Haste makes waste\" mean?", "Going too fast can make things go wrong.|Always eat fast.|Run every day.", "Going slowly would have been faster.")])},

    # --- World 5: Story Detective (English on both tracks) -------------------------------------------
    {"key": "pugu", "world": 5, "lesson": "story_detective", "scene": "grove", "book": FANSLER,
     "tale": "The Pugu's Case", "teller": "Bienvenido Tan, of Manila, who got the story from Pampanga",
     "en": ("Who Broke the Pugu's Eggs?",
            "A pugu bird found her eggs broken. \"Why did you break my eggs?\" she asked the horse. \"The rooster "
            "crowed, and I was startled,\" said the horse. The pugu asked the rooster. \"I saw the turtle carrying his "
            "house,\" said the rooster. The turtle said, \"The firefly was carrying fire. I was afraid he would burn "
            "my house.\" The firefly said, \"I need a light, or the mosquito will sting me.\" The mosquito said, "
            "\"Juan put up his mosquito net, so I could not sting him.\" At last the pugu asked Juan. \"I did not want "
            "to lose any blood,\" said Juan.",
            [("2a", "What happened to the pugu's eggs?", "They broke.|They hatched.|They were lost.", "A pugu bird found her eggs broken."),
             ("2a", "Who did the pugu ask first?", "the horse|the rooster|Juan", "\"Why did you break my eggs?\" she asked the horse."),
             ("2f", "Why was the horse startled?", "The rooster crowed.|A dog barked.|It started to rain.", "\"The rooster crowed, and I was startled,\" said the horse."),
             ("2a", "What was the turtle carrying?", "his house|fire|eggs", "\"I saw the turtle carrying his house,\" said the rooster."),
             ("2a", "Who was carrying fire?", "the firefly|the turtle|the mosquito", "The turtle said, \"The firefly was carrying fire.\""),
             ("2f", "Why did the firefly carry a light?", "so the mosquito would not sting him|to see the road|to cook his food", "\"I need a light, or the mosquito will sting me.\""),
             ("2f", "Why could the mosquito not sting Juan?", "Juan put up his mosquito net.|Juan ran away.|It was raining.", "\"Juan put up his mosquito net, so I could not sting him.\""),
             ("2a", "Who was the last one the pugu asked?", "Juan|the horse|the mosquito", "At last the pugu asked Juan."),
             ("2f", "Why did Juan put up his mosquito net?", "He did not want to lose blood.|It was cold.|He wanted to catch fish.", "\"I did not want to lose any blood,\" said Juan.")])},

    # --- World 5: Story Shuffle (English on both tracks) ---------------------------------------------
    {"key": "coling", "world": 5, "lesson": "story_shuffle", "scene": "bay", "book": FANSLER,
     "tale": "The Hawk and the Coling", "teller": "Agapito Gaa, of Taal, Batangas",
     # "took salt" and "took cotton" never sit side by side: either order reads right to a child.
     "sets": [(0, 1, 3), (0, 2, 4), (2, 3, 4), (3, 4, 6), (1, 5, 6), (0, 3, 6), (0, 1, 3, 5), (0, 2, 4, 6), (2, 3, 5, 6),
              (0, 1, 3, 4, 6), (0, 2, 3, 5, 6)],
     "en": ("The Hawk and the Coling",
            "A hawk saw a small coling bird in a tree. \"Let us race up into the sky,\" said the hawk. \"Each of us "
            "will carry a load,\" said the coling. The coling took salt from the sea. The hawk took cotton. A crow "
            "was the judge. At first, the hawk flew higher. Then it began to rain. The wet cotton became very heavy. "
            "The rain melted the coling's salt, so his load was gone! The coling flew so high that his head touched "
            "the sun. The crow said the coling won the race.",
            ["The hawk asked the coling to race.", "The coling took salt from the sea.", "The hawk took cotton.",
             "It began to rain.", "The wet cotton became very heavy.", "The coling flew up to the sun.",
             "The crow said the coling won."])},
]


def _slug(label):
    s = "".join(ch if ch.isalnum() else "-" for ch in label.lower())
    return "-".join(p for p in s.split("-") if p)[:40]


def _questions(s, pid, lang, tag):
    items = []
    for n, (comp, prompt, choices, said) in enumerate(s[lang][2]):
        opts = [{"id": _slug(c), "label": c} for c in choices.split("|")]
        k = n % len(opts)   # the answer sits first, second or third
        opts = opts[1:k + 1] + opts[:1] + opts[k + 1:]
        items.append({"id": "%s-%d" % (pid, n + 1), "sub_skill": "literal_comprehension", "level": s["world"],
                      "competency": "RL1CAT-I-" + comp, "language": tag[lang], "task_type": "tap_choice",
                      "passage": pid, "prompt": prompt, "tts_text": prompt, "choices": opts,
                      "answer": _slug(choices.split("|")[0]), "recovery": False, "tier": 1,
                      "variant": s["lesson"], "hint": HINT[lang], "explain": EXPLAIN[lang] % said})
        if n < 3:   # the story's first questions, with 2 choices, for Racoon's Rescue
            right = items[-1]["answer"]
            items.append(dict(items[-1], id=items[-1]["id"] + "-r", recovery=True,
                              choices=[c for c in opts if c["id"] == right] + [c for c in opts if c["id"] != right][:1]))
    return items


def _shuffles(s, pid, lang, tag, prompt):
    """Story Shuffle: each question puts some of the story's events in order (tile ids e0, e1... in story order)."""
    events = s[lang][2]
    items = []
    for n, picks in enumerate(s["sets"]):
        cue = CUES[lang][:len(picks) - 1] + CUES[lang][-1:]
        items.append({"id": "%s-%d" % (pid, n + 1), "sub_skill": "literal_comprehension", "level": s["world"],
                      "competency": "RL1CAT-I-2b", "language": tag[lang], "task_type": "order_tiles",
                      "passage": pid, "prompt": prompt[lang], "tts_text": prompt[lang], "variant": "sequence",
                      "tiles": [{"id": "e%d" % i, "text": events[i]} for i in picks],
                      "answer": "|".join("e%d" % i for i in picks), "recovery": False, "tier": 1,
                      "hint": ORDER_HINT[lang],
                      "explain": " ".join("%s: %s" % (c, events[i]) for c, i in zip(cue, picks))})
    return items


def lesson_items(track, track_lang, tag, shuffle_prompt):
    """(items, passages) for one track: every story in the language its world reads in on that track."""
    items, passages = [], {}
    for s in STORIES:
        lang = track_lang[s["world"]] if track == "bridge" else "en"
        title, text = s[lang][0], s[lang][1]
        pid = "fs-" + s["key"]
        passages[pid] = {"level": s["world"], "language": tag[lang], "scene": s["scene"], "title": title,
                         "text": text, "source_url": s["book"][1],
                         "credit": "Retold from \"%s\" (told by %s) in %s." % (s["tale"], s["teller"], s["book"][0])}
        if s["lesson"] == "story_shuffle":
            items += _shuffles(s, pid, lang, tag, shuffle_prompt)
        else:
            items += _questions(s, pid, lang, tag)
    return items, passages


if __name__ == "__main__":   # self-check: word caps, one story per lesson, answers among the choices
    CAPS = {3: 60, 4: 100, 5: 130}
    LESSONS = ((3, "what_next"), (4, "story_detective"), (4, "story_shuffle"), (5, "what_next"),
               (5, "story_detective"), (5, "story_shuffle"))
    assert sorted((s["world"], s["lesson"]) for s in STORIES) == sorted(LESSONS)
    for s in STORIES:
        for lang in ("en", "fil"):
            if lang in s:
                n = len(s[lang][1].split())
                assert n <= CAPS[s["world"]], (s["key"], lang, n)
                if s["lesson"] == "story_shuffle":   # every event is told in the story, in this order
                    assert len(s[lang][2]) >= 5 and all(len(set(p)) == len(p) and list(p) == sorted(p) for p in s["sets"])
    prompt = {"en": "Put the story in order.", "fil": "Ayusin ang kuwento."}
    for track, tl in (("bridge", {3: "fil", 4: "fil", 5: "en"}), ("english", {3: "en", 4: "en", 5: "en"})):
        its, ps = lesson_items(track, tl, {"en": "en", "fil": "fil"}, prompt)
        assert len(ps) == len(STORIES) and len({i["id"] for i in its}) == len(its)
        for it in its:
            if it["task_type"] == "tap_choice":
                ids = [c["id"] for c in it["choices"]]
                assert it["answer"] in ids and len(set(ids)) == (2 if it["recovery"] else 3), it["id"]
        for w, st in LESSONS:
            mine = [i for i in its if i["level"] == w and i.get("variant") in (st, "sequence" if st == "story_shuffle" else st)]
            assert len(mine) >= 8 and len({i["passage"] for i in mine}) == 1, (track, w, st)
    print("ok:", len(STORIES), "stories")
