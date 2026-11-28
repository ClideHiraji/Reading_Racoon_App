"""The English track (D-048): every level and both tests in English. Draft for teacher review.

Levels 1-2 and 5 come from the English items the game already had (content/levels.json,
content/levels_5.json at the pilot tag). Levels 3-4 are written here, and the tests' Filipino
items are given English versions (written for English readers, not word for word).
"""
import copy
import json
import os
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
REPO = os.path.normpath(os.path.join(GAME, ".."))
PILOT = "pilot-2026-12-01"


def _old(path):
    """A content file as it was at the pilot tag (the game's old one-language files)."""
    out = subprocess.run(["git", "show", "%s:reading-racoon/%s" % (PILOT, path)], cwd=REPO,
                         capture_output=True, check=True)
    return json.loads(out.stdout.decode("utf-8"))


def item(iid, skill, level, comp, task, prompt, answer, **more):
    it = {"id": iid, "sub_skill": skill, "level": level, "competency": comp, "language": "en-placeholder",
          "task_type": task, "prompt": prompt, "tts_text": more.pop("tts", prompt), "answer": answer,
          "recovery": more.pop("recovery", False), "tier": more.pop("tier", 1)}
    it.update(more)
    return it


def pics(*names):
    return [{"id": n, "picture": n} for n in names]


def words(*ws):
    return [{"id": w, "label": w} for w in ws]


def rows(*pairs):
    return [{"id": i, "label": t} for i, t in pairs]


# Level 3 and 4 stories (60 / 100 words at most), with their questions.
PASSAGES = {
    "e3-dog": {"level": 3, "scene": "village", "title": "Lito's Dog",
               "text": "Lito has a dog. Its name is Bantay. Bantay is small and white. Every morning, they play in "
                       "the yard of their bahay kubo. One day, Lito's ball is lost. Bantay looks for it. He finds the "
                       "ball under a tree. Lito is happy!"},
    "e3-river": {"level": 3, "scene": "river", "title": "At the River",
                 "text": "Mia and her father go to the Agusan River. They ride a small boat. Father throws his net. "
                         "Mia sees birds flying over the water. After a while, they pull up the net. They catch "
                         "three fish. Mia claps her hands."},
    "e3-hen": {"level": 3, "scene": "village", "title": "The Red Hen",
               "text": "Lola has a red hen. The hen lives under the house. Every day, the hen lays one egg. Ben "
                       "picks up the egg and gives it to Lola. Lola cooks the egg for breakfast. Ben says, "
                       "\"Thank you, Lola!\""},
    "e4-boat": {"level": 4, "scene": "bay", "title": "The Balangay",
                "text": "Long ago, people in Butuan sailed in big wooden boats called balangay. A balangay was long "
                       "and strong. Many people could ride in one boat. They used paddles and sails to cross the sea. "
                       "They carried rice, fish and pots to trade with other islands. Today, Ana visits the museum "
                       "with her class. She sees an old balangay. \"It is so big!\" she says. Her teacher smiles and "
                       "says, \"Our town has a proud story.\""},
    "e4-rain": {"level": 4, "scene": "village", "title": "A Rainy Day",
                "text": "One afternoon, dark clouds covered the sky. Soon, the rain began to fall. Paolo and his "
                        "little sister were still playing outside. Paolo took his sister's hand, and they ran home. "
                        "Mother gave them dry clothes and warm soup. They sat by the window and watched the rain. "
                        "When the rain stopped, they saw a rainbow over the trees. Paolo's sister laughed and "
                        "pointed at the colors."},
    "e4-garden": {"level": 4, "scene": "grove", "title": "The School Garden",
                  "text": "Our class has a garden behind the school. Each child plants one seed. I plant a pumpkin "
                          "seed. Every morning, I water it. After one week, a small green leaf comes out. After "
                          "two months, my plant has a big yellow flower. Then a little pumpkin grows. My teacher "
                          "says, \"You took good care of your plant.\" I feel proud."},
}
for p in PASSAGES.values():
    p["language"] = "en-placeholder"


def stories():
    S = "literal_comprehension"
    out = [
        item("e3-lc01", S, 3, "RL1CAT-I-2a", "tap_choice", "What is the dog's name?", "bantay", passage="e3-dog",
             choices=rows(("bantay", "Bantay"), ("lito", "Lito"), ("bola", "Bola"))),
        item("e3-lc02", S, 3, "RL1CAT-I-2a", "tap_choice", "What did Lito lose?", "ball", passage="e3-dog",
             choices=pics("ball", "hat", "book")),
        item("e3-lc03", S, 3, "RL1CAT-I-2a", "tap_choice", "Where did Bantay find the ball?", "tree", passage="e3-dog",
             choices=[{"id": "tree", "label": "under a tree", "picture": "tree"},
                      {"id": "house", "label": "in the house", "picture": "house"},
                      {"id": "river", "label": "in the river", "picture": "waves"}]),
        item("e3-lc04", S, 3, "RL1CAT-I-2c", "tap_choice", "How did Lito feel at the end?", "happy", passage="e3-dog",
             choices=rows(("happy", "happy"), ("sad", "sad"), ("angry", "angry"))),
        item("e3-lc05", S, 3, "RL1CAT-I-2a", "tap_choice", "Where do Mia and her father go?", "river", passage="e3-river",
             choices=[{"id": "river", "label": "to the river", "picture": "waves"},
                      {"id": "mountain", "label": "to the mountain", "picture": "mountain"},
                      {"id": "school", "label": "to school", "picture": "book"}]),
        item("e3-lc06", S, 3, "RL1CAT-I-2a", "tap_choice", "How many fish do they catch?", "3", passage="e3-river",
             choices=[{"id": "1", "picture": "fish", "repeat": 1}, {"id": "2", "picture": "fish", "repeat": 2},
                      {"id": "3", "picture": "fish", "repeat": 3}]),
        item("e3-lc07", S, 3, "RL1CAT-I-2a", "tap_choice", "What does Mia see over the water?", "bird", passage="e3-river",
             choices=pics("bird", "bee", "butterfly")),
        item("e3-lc08", S, 3, "RL1CAT-I-2b", "order_tiles", "Put the story in order.", "a|b|c", passage="e3-river",
             variant="sequence", tiles=[{"id": "a", "text": "They ride a small boat.", "picture": "boat"},
                                        {"id": "b", "text": "Father throws his net.", "picture": "waves"},
                                        {"id": "c", "text": "They catch three fish.", "picture": "fish"}]),
        item("e3-lc09", S, 3, "RL1CAT-I-2a", "tap_choice", "Where does the hen live?", "house", passage="e3-hen",
             choices=[{"id": "house", "label": "under the house", "picture": "house"},
                      {"id": "tree", "label": "in a tree", "picture": "tree"},
                      {"id": "boat", "label": "in a boat", "picture": "boat"}]),
        item("e3-lc10", S, 3, "RL1CAT-I-2a", "tap_choice", "Who picks up the egg?", "ben", passage="e3-hen",
             choices=rows(("ben", "Ben"), ("lola", "Lola"), ("hen", "the hen"))),
        item("e3-lc11", S, 3, "RL1CAT-I-2f", "tap_choice", "Why does Ben say thank you?", "cook", passage="e3-hen",
             choices=rows(("cook", "Lola cooks the egg for him."), ("hen", "The hen is red."), ("play", "He wants to play."))),
        item("e3-lc12", S, 3, "RL1CAT-I-2d", "tap_choice", "What will the hen do tomorrow?", "egg", passage="e3-hen",
             choices=rows(("egg", "lay another egg"), ("fly", "fly to the moon"), ("swim", "swim in the river"))),
        item("e4-lc01", S, 4, "RL1CAT-I-3a", "tap_choice", "What is a balangay?", "boat", passage="e4-boat",
             choices=[{"id": "boat", "label": "a big wooden boat", "picture": "boat"},
                      {"id": "house", "label": "a small house", "picture": "house"},
                      {"id": "fish", "label": "a kind of fish", "picture": "fish"}]),
        item("e4-lc02", S, 4, "RL1CAT-I-3a", "tap_choice", "What did people carry to trade?", "rice",
             passage="e4-boat", choices=rows(("rice", "rice, fish and pots"), ("cars", "cars and buses"),
                                             ("books", "books and pencils"))),
        item("e4-lc03", S, 4, "RL1CAT-I-2a", "tap_choice", "Where does Ana see the old balangay?", "museum",
             passage="e4-boat", choices=rows(("museum", "at the museum"), ("sea", "at the sea"), ("home", "at home"))),
        item("e4-lc04", S, 4, "RL1CAT-I-2c", "tap_choice", "How does the teacher feel about the town's story?", "proud",
             passage="e4-boat", choices=rows(("proud", "proud"), ("scared", "scared"), ("bored", "bored"))),
        item("e4-lc05", S, 4, "RL1CAT-I-2f", "tap_choice", "Why did Paolo and his sister run home?", "rain",
             passage="e4-rain", choices=rows(("rain", "The rain began to fall."), ("dog", "A dog chased them."),
                                             ("food", "They were hungry."))),
        item("e4-lc06", S, 4, "RL1CAT-I-2a", "tap_choice", "What did Mother give them?", "soup", passage="e4-rain",
             choices=rows(("soup", "dry clothes and warm soup"), ("cake", "a big cake"), ("ball", "a new ball"))),
        item("e4-lc07", S, 4, "RL1CAT-I-2a", "tap_choice", "What did they see after the rain?", "rainbow",
             passage="e4-rain", choices=rows(("rainbow", "a rainbow"), ("moon", "the moon"), ("snow", "snow"))),
        item("e4-lc08", S, 4, "RL1CAT-I-2b", "order_tiles", "Put the story in order.", "a|b|c|d", passage="e4-rain",
             variant="sequence", tiles=[{"id": "a", "text": "Dark clouds covered the sky.", "picture": "cloud"},
                                        {"id": "b", "text": "They ran home.", "picture": "house"},
                                        {"id": "c", "text": "They watched the rain by the window."},
                                        {"id": "d", "text": "They saw a rainbow."}]),
        item("e4-lc09", S, 4, "RL1CAT-I-2a", "tap_choice", "What seed does the child plant?", "pumpkin",
             passage="e4-garden", choices=pics("pumpkin", "corn", "mango")),
        item("e4-lc10", S, 4, "RL1CAT-I-2b", "tap_choice", "What comes out first?", "leaf", passage="e4-garden",
             choices=pics("leaf", "flower", "pumpkin")),
        item("e4-lc11", S, 4, "RL1CAT-I-2c", "tap_choice", "How does the child feel at the end?", "proud",
             passage="e4-garden", choices=rows(("proud", "proud"), ("sleepy", "sleepy"), ("angry", "angry"))),
        item("e4-lc12", S, 4, "RL1CAT-I-3b", "tap_choice", "What helps the plant grow?", "water", passage="e4-garden",
             choices=rows(("water", "water every morning"), ("toys", "toys and games"), ("dark", "a dark box"))),
        # Easier rescue questions: two answers with pictures.
        item("e3-lr01", S, 3, "RL1CAT-I-2a", "tap_choice", "What did Bantay find?", "ball", passage="e3-dog",
             recovery=True, choices=pics("ball", "hat")),
        item("e3-lr02", S, 3, "RL1CAT-I-2a", "tap_choice", "Where do Mia and her father go?", "waves",
             passage="e3-river", recovery=True, choices=pics("waves", "mountain")),
        item("e3-lr03", S, 3, "RL1CAT-I-2a", "tap_choice", "Who lives under the house?", "hen", passage="e3-hen",
             recovery=True, choices=pics("hen", "dog")),
    ]
    return out


def mid_levels():
    """English levels 3-4: phonics, vocabulary and fluency (the stories are above)."""
    V, F, P = "vocabulary", "fluency", "phonics"
    out = []
    l3_words = [("fish", "dog", "hen"), ("boat", "bus", "car"), ("apple", "banana", "grapes"),
                ("moon", "sun", "star"), ("frog", "snake", "goat"), ("book", "pencil", "bag"),
                ("tree", "cloud", "mountain"), ("hat", "shirt", "shoes"), ("cake", "bread", "corn"),
                ("bird", "bee", "butterfly")]
    for k, ws in enumerate(l3_words):
        out.append(item("e3-vo%02d" % (k + 1), V, 3, "RL1VWK-I-2a", "tap_choice", "Read the word. Tap its picture.",
                        ws[0], word=ws[0], choices=pics(*sorted(ws))))
    describe = [("Which one is big?", "elephant", ("elephant", "ant", "bee")),
                ("Which one is hot?", "sun", ("sun", "moon", "star")),
                ("Which one can fly?", "bird", ("bird", "fish", "dog")),
                ("Which one is sweet?", "cake", ("cake", "shoes", "box"))]
    for k, (q, a, ws) in enumerate(describe):
        out.append(item("e3-vd%02d" % (k + 1), V, 3, "RL1VWK-I-2b", "tap_choice", q, a, choices=pics(*ws)))
    l3_sent = ["I see a big dog.", "The cat is on the mat.", "We like to play.", "The sun is up.",
               "Mom has a red bag.", "I can run fast.", "The fish is in the water.", "Ben eats an apple."]
    for k, s in enumerate(l3_sent):
        ws = s.split(" ")
        out.append(item("e3-fl%02d" % (k + 1), F, 3, "RL1BPK-I-3a", "order_tiles", "Put the words in order.",
                        "|".join(ws), variant="sentence", tiles=ws, tts=s + " Put the words in order."))
    for k, s3 in enumerate(["I see Mom.", "We can play.", "I like cats."]):   # easier rescue sentences
        ws = s3.split(" ")
        out.append(item("e3-fr%02d" % (k + 1), F, 3, "RL1BPK-I-3a", "order_tiles", "Put the words in order.",
                        "|".join(ws), variant="sentence", tiles=ws, recovery=True, tts=s3 + " Put the words in order."))
    cloze3 = [("The bird can ___.", "fly", ("fly", "swim", "bark")), ("I drink ___.", "water", ("water", "rocks", "paper")),
              ("The fish can ___.", "swim", ("swim", "sing", "climb")), ("We sleep at ___.", "night", ("night", "lunch", "school"))]
    for k, (s, a, ws) in enumerate(cloze3):
        out.append(item("e3-fc%02d" % (k + 1), F, 3, "RL1PWS-I-5", "tap_choice", "What word is missing?", a,
                        sentence=s, choices=words(*ws)))
    trains = [("rabbit", ["rab", "bit"]), ("pencil", ["pen", "cil"]), ("apple", ["ap", "ple"]),
              ("monkey", ["mon", "key"]), ("banana", ["ba", "na", "na"]), ("table", ["ta", "ble"]),
              ("butterfly", ["but", "ter", "fly"]), ("tomato", ["to", "ma", "to"])]
    for k, (pic, parts) in enumerate(trains):
        if len(set(parts)) < len(parts):
            continue   # tiles are matched by their text
        out.append(item("e3-ph%02d" % (k + 1), P, 3, "RL1PWS-I-5", "order_tiles", "Build the word.", "|".join(parts),
                        variant="syllables", picture=pic, tiles=parts, tts="Build the word " + "".join(parts) + "."))
    spins = [("cat", "at", "c", "bhm"), ("dog", "og", "d", "lfh"), ("hen", "en", "h", "pmt"), ("box", "ox", "b", "fsl")]
    for k, (pic, rime, onset, other) in enumerate(spins):
        out.append(item("e3-sp%02d" % (k + 1), P, 3, "RL1PWS-I-4", "spin_words", "Spin to make the word.", onset,
                        picture=pic, rime=rime, choices=words(onset, *list(other))))
    # Level 4
    l4_words = [("elephant", "rabbit", "monkey"), ("umbrella", "airplane", "balloon"),
                ("scissors", "pencil", "book"), ("watermelon", "pumpkin", "tomato"),
                ("butterfly", "carabao", "duck"), ("mountain", "waves", "cloud")]
    for k, ws in enumerate(l4_words):
        out.append(item("e4-vo%02d" % (k + 1), V, 4, "RL1VWK-I-2a", "tap_choice", "Read the word. Tap its picture.",
                        ws[0], word=ws[0], choices=pics(*sorted(ws))))
    context = [("Lola gives you a gift. What do you say?", "thanks",
                (("thanks", "Thank you, Lola."), ("no", "I don't want that."), ("bye", "Goodbye."))),
               ("Your classmate is crying. What will you do?", "ask",
                (("ask", "I will ask if they are okay."), ("laugh", "I will laugh."), ("leave", "I will walk away."))),
               ("We use this to cut paper. What is it?", "scissors",
                (("scissors", "scissors"), ("spoon", "a spoon"), ("pillow", "a pillow"))),
               ("A farmer works in the ___.", "field",
                (("field", "field"), ("sky", "sky"), ("sea", "sea")))]
    for k, (q, a, choices) in enumerate(context):
        out.append(item("e4-vc%02d" % (k + 1), V, 4, "RL1VWK-I-4", "tap_choice", q, a, choices=rows(*choices)))
    l4_sent = ["The carabao pulls the cart.", "My sister reads a long story.", "We plant corn in the field.",
               "The children sing in class.", "Father fixes our roof.", "The boat sails on the bay."]
    for k, s in enumerate(l4_sent):
        ws = s.split(" ")
        out.append(item("e4-fl%02d" % (k + 1), F, 4, "RL1BPK-I-3a", "order_tiles", "Put the words in order.",
                        "|".join(ws), variant="sentence", tiles=ws, tts=s + " Put the words in order."))
    cloze4 = [("The farmer plants rice in the ___.", "field", ("field", "cloud", "cup")),
              ("When it rains, I use my ___.", "umbrella", ("umbrella", "pencil", "ball")),
              ("The eagle flies over the ___.", "mountain", ("mountain", "table", "bag")),
              ("We wash our hands with soap and ___.", "water", ("water", "sand", "milk"))]
    for k, (s, a, ws) in enumerate(cloze4):
        out.append(item("e4-fc%02d" % (k + 1), F, 4, "RL1PWS-I-5", "tap_choice", "What word is missing?", a,
                        sentence=s, choices=words(*ws)))
    return out


# English versions of the tests' Filipino items (same ids, skills and order).
TEST_EN = {
    "pre-saranggola": {"level": 3, "scene": "grove", "title": "Ana's Kite",
                       "text": "Ana has a new kite. It is yellow. Ana goes to the field with her big brother Jun. "
                               "The wind is strong. The kite flies up high. Ana is very happy. When they get home, "
                               "Ana puts the kite beside her bed."},
    "post-sapatos": {"level": 3, "scene": "village", "title": "The New Shoes",
                     "text": "Mother buys new shoes for Leo. The shoes are blue. Leo wears them to school. It rains "
                             "on his way home. The shoes get muddy. Leo cleans them when he gets home. Mother is happy."},
    "pre-ph3": {"prompt": "Build the word grapes.", "tts_text": "Grapes. Build the word grapes.", "picture": "rabbit",
                "tiles": ["rab", "bit"], "answer": "rab|bit"},
    "pre-vo2": {"prompt": "Read the word. Tap its picture.", "tts_text": "Read the word. Tap its picture.", "word": "fish"},
    "pre-vo3": {"prompt": "Lola gives you a gift. What do you say?", "tts_text": "Lola gives you a gift. What do you say?",
                "choices": [{"id": "salamat", "label": "Thank you, Lola."}, {"id": "ayoko", "label": "I don't want that."},
                            {"id": "wala", "label": "I won't say anything."}]},
    "pre-fl1": {"prompt": "Put the words in order.", "tts_text": "Bananas are sweet. Put the words in order.",
                "tiles": ["Bananas", "are", "sweet."], "answer": "Bananas|are|sweet."},
    "pre-fl2": {"prompt": "What word is missing?", "tts_text": "The what can fly? Pick the right word.",
                "sentence": "The ___ can fly.",
                "choices": [{"id": "ibon", "label": "bird"}, {"id": "isda", "label": "fish"}, {"id": "bahay", "label": "house"}]},
    "pre-lc1": {"prompt": "What color is the kite?", "tts_text": "What color is the kite?",
                "choices": [{"id": "pula", "label": "red"}, {"id": "dilaw", "label": "yellow"}, {"id": "asul", "label": "blue"}]},
    "pre-lc2": {"prompt": "Who goes with Ana?", "tts_text": "Who goes with Ana?",
                "choices": [{"id": "nanay", "label": "Mother"}, {"id": "lito", "label": "Lito"}, {"id": "jun", "label": "Big brother Jun"}]},
    "pre-lc3": {"prompt": "Where do they go?", "tts_text": "Where do they go?",
                "choices": [{"id": "bukid", "label": "to the field", "picture": "tree"},
                            {"id": "ilog", "label": "to the river", "picture": "waves"},
                            {"id": "paaralan", "label": "to school", "picture": "book"}]},
    "pre-lc4": {"prompt": "Put the story in order.", "tts_text": "What happened first? Put the story in order.",
                "tiles": [{"id": "a", "text": "They go to the field.", "picture": "tree"},
                          {"id": "b", "text": "The kite flies up high.", "picture": "cloud"},
                          {"id": "c", "text": "Ana puts the kite beside her bed.", "picture": "house"}]},
    "post-ph3": {"prompt": "Build the word.", "tts_text": "Pencil. Build the word pencil.", "picture": "pencil",
                 "tiles": ["pen", "cil"], "answer": "pen|cil"},
    "post-vo2": {"prompt": "Read the word. Tap its picture.", "tts_text": "Read the word. Tap its picture.", "word": "boat"},
    "post-vo3": {"prompt": "Your classmate is crying. What will you do?",
                 "tts_text": "Your classmate is crying. What will you do?",
                 "choices": [{"id": "tanong", "label": "I will ask if they are okay."},
                             {"id": "tawa", "label": "I will laugh at them."}, {"id": "alis", "label": "I will walk away."}]},
    "post-fl1": {"prompt": "Put the words in order.", "tts_text": "The elephant is big. Put the words in order.",
                 "tiles": ["The", "elephant", "is", "big."], "answer": "The|elephant|is|big."},
    "post-fl2": {"prompt": "What word is missing?", "tts_text": "I drink what? Pick the right word.",
                 "sentence": "I drink ___.",
                 "choices": [{"id": "bato", "label": "rocks"}, {"id": "tubig", "label": "water"}, {"id": "papel", "label": "paper"}]},
    "post-lc1": {"prompt": "What color are the shoes?", "tts_text": "What color are the shoes?",
                 "choices": [{"id": "asul", "label": "blue"}, {"id": "pula", "label": "red"}, {"id": "dilaw", "label": "yellow"}]},
    "post-lc2": {"prompt": "Who buys the shoes?", "tts_text": "Who buys the shoes?",
                 "choices": [{"id": "tatay", "label": "Father"}, {"id": "nanay", "label": "Mother"}, {"id": "leo", "label": "Leo"}]},
    "post-lc3": {"prompt": "Why did the shoes get muddy?", "tts_text": "Why did the shoes get muddy?",
                 "choices": [{"id": "ulan", "label": "It rained on his way home."},
                             {"id": "ilog", "label": "He played in the river."}, {"id": "kama", "label": "They fell on the bed."}]},
    "post-lc4": {"prompt": "Put the story in order.", "tts_text": "What happened first? Put the story in order.",
                 "tiles": [{"id": "a", "text": "Mother buys the shoes.", "picture": "bag"},
                           {"id": "b", "text": "The shoes get muddy.", "picture": "cloud"},
                           {"id": "c", "text": "Leo cleans the shoes.", "picture": "hand"}]},
}
# The pre-test's syllable word had to change: "grapes" is one syllable in English.
TEST_EN["pre-ph3"]["prompt"] = "Build the word rabbit."
TEST_EN["pre-ph3"]["tts_text"] = "Rabbit. Build the word rabbit."


def tests():
    out = {}
    for k in ("pre", "post"):
        d = copy.deepcopy(_old("content/%stest.json" % k))
        for pid, p in d.get("passages", {}).items():
            if pid in TEST_EN:
                p.update(TEST_EN[pid])
            p["language"] = "en-placeholder"
        for it in d["items"]:
            if it["id"] in TEST_EN:
                it.update(TEST_EN[it["id"]])
            it["language"] = "en-placeholder"
        d["note"] = "English track test (D-048): all English. Draft for teacher review."
        out[k] = d
    return out


def track():
    """(lesson items, passages, tests) for the English track."""
    items = []
    passages = {}
    for path in ("content/levels.json", "content/levels_5.json"):
        d = _old(path)
        items += d["items"]
        passages.update(d.get("passages", {}))
    items += mid_levels() + stories()
    passages.update(copy.deepcopy(PASSAGES))
    return items, passages, tests()
