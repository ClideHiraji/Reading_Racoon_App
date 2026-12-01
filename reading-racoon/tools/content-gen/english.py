"""The English track (D-048): every level and both tests in English. Draft for teacher review.

Levels 1-2 and 5 come from the English items the game already had (content/levels.json,
content/levels_5.json at the pilot tag). Levels 3-4 are written here, and the tests' Filipino
items are given English versions (written for English readers, not word for word).
Lesson stories and their questions come from folk_stories.py (build.py adds them).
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
    items += mid_levels()
    for it in items:   # the pilot said "parts" of a word; the lessons say syllables now
        for k in ("prompt", "tts_text", "hint", "explain"):
            if k in it:
                it[k] = it[k].replace("for each part", "for each syllable").replace("Tap the parts", "Tap the syllables")
    return items, passages, tests()
