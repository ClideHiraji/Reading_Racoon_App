"""Lists every lesson's questions (as the game picks them) into docs/review/lesson-questions.md."""
import collections
import json
import os
import sys

CONTENT, OUT = sys.argv[1], sys.argv[2]
FOOD = {"apple", "banana", "coconut", "corn", "grapes", "mango", "pear", "pumpkin", "tomato", "watermelon"}
OWN = {"feed_buddy", "sound_baskets", "fishing", "river_hop", "what_next", "story_detective"}


def acc(style, it):
    """A copy of GameStyles.accepts / lesson_takes."""
    t = it.get("task_type", "")
    v = it.get("variant", "")
    ch = it.get("choices", []) or []
    n = len(ch)
    story = "passage" in it
    pics = n > 0 and all(c.get("picture") for c in ch)
    labels = n > 0 and all(c.get("label") for c in ch)
    plain = t == "tap_choice" and not story and 2 <= n <= 4 and "count" not in it \
        and not any(("spot" in c or "repeat" in c) for c in ch)
    ss = it.get("sub_skill")
    rules = {
        "feed_buddy": lambda: plain and ((pics and all(c.get("picture") in FOOD for c in ch))
                                         or (labels and it.get("picture") in FOOD)),
        "river_hop": lambda: plain and pics,
        "sound_baskets": lambda: plain and pics and (it.get("audio") or {}).get("kind") == "sound",
        "rhyme_pop": lambda: plain and (pics or labels) and "picture" in it and it.get("competency") == "RL1PA-I-3",
        "fishing": lambda: plain and (pics or labels),
        "word_catch": lambda: plain and labels,
        "sound_boxes": lambda: "count" in it,
        "magic_wand": lambda: t == "drag_letter",
        "syllable_train": lambda: t == "order_tiles" and v == "syllables",
        "jumble": lambda: t == "order_tiles" and v == "letters",
        "sentence_builder": lambda: t == "order_tiles" and v == "sentence",
        "story_shuffle": lambda: t == "order_tiles" and v == "sequence",
        "what_next": lambda: t == "tap_choice" and n >= 2 and (story or "clues" in it) and ss == "literal_comprehension",
        "story_detective": lambda: t == "tap_choice" and n >= 2 and (story or "clues" in it) and ss == "literal_comprehension",
        "read_make": lambda: t == "tap_choice" and n >= 2 and all("spot" in c for c in ch),
    }
    ok = rules[style]() if style in rules else t == style
    return ok and (style not in OWN or v == style)


NAMES = {"feed_buddy": "Feed the Buddy", "rhyme_pop": "Rhyme Pop", "sound_baskets": "Sound Baskets", "fishing": "Fishing",
         "river_hop": "River Hop", "sound_boxes": "Sound Boxes", "magic_wand": "Magic Wand Swap", "spin_words": "Spin the Words",
         "jumble": "Letter Jumble", "syllable_train": "Syllable Train", "combo_lock": "Combination Lock",
         "word_match": "Word Match", "word_catch": "Word Catch", "sentence_builder": "Sentence Builder",
         "what_next": "What Happens Next?", "word_search": "Word Search", "crossword": "Picture Crossword",
         "read_make": "Read It, Make It Happen", "story_detective": "Story Detective", "story_shuffle": "Story Shuffle"}
WORLDS = {1: ["feed_buddy", "rhyme_pop", "sound_baskets", "fishing", "river_hop"],
          2: ["sound_boxes", "magic_wand", "spin_words", "jumble", "syllable_train"],
          3: ["combo_lock", "word_match", "word_catch", "sentence_builder", "what_next"],
          4: ["word_search", "crossword", "read_make", "story_detective", "story_shuffle"],
          5: ["read_make", "sentence_builder", "what_next", "story_detective", "story_shuffle"]}
WN = {1: "Agusan River", 2: "Mango Grove", 3: "Bahay Kubo Village", 4: "Balangay Bay", 5: "Mount Mayapay"}
SK = {"phonological_awareness": "PA", "phonics": "Phonics", "vocabulary": "Vocabulary", "fluency": "Fluency",
      "literal_comprehension": "Comprehension"}


def cell(s):
    return str(s).replace("|", "/").replace("\n", " ")


def label(c):
    return c.get("label") or c.get("say") or c.get("picture") or c.get("id")


def row(it, passages):
    t = it["task_type"]
    ch = it.get("choices") or []
    q = it.get("prompt", "")
    if it.get("sentence"):
        q += ' "%s"' % it["sentence"]
    if it.get("passage") and it["passage"] in passages:
        q = "(story: %s) %s" % (passages[it["passage"]].get("title", it["passage"]), q)
    heard = (it.get("audio") or {}).get("value")
    if heard:
        q += " · hears: %s" % heard
    if it.get("picture"):
        q += " · picture: %s" % it["picture"]
    if it.get("pattern"):
        q += " · word: %s" % it["pattern"]
    if t == "order_tiles":
        text = {(x.get("id") if isinstance(x, dict) else str(x)): (x.get("text", x.get("id")) if isinstance(x, dict) else str(x))
                for x in it["tiles"]}
        opts = " / ".join(x.get("text", x.get("id")) if isinstance(x, dict) else str(x) for x in it["tiles"])
        parts = [text.get(k, k) for k in it["answer"].split("|")]
        ans = {"letters": "".join, "syllables": "-".join, "sentence": " ".join}.get(it.get("variant"), " → ".join)(parts)
    elif t == "word_match":
        opts = ", ".join(p["label"] for p in it["pairs"])
        ans = "each word to its picture"
    elif t == "combo_lock":
        opts = " / ".join(",".join(r) for r in it["rings"])
        ans = it["answer"].replace("|", "-")
    elif t == "word_search":
        opts = "%dx%d letter grid" % (len(it["grid"]), len(it["grid"][0]))
        ans = it["answer"]
    elif t == "crossword":
        opts = "letters: " + " ".join(it["letters"])
        ans = it["answer"].replace("|", ", ")
    elif t == "spin_words":
        opts = " / ".join(str(label(c)) for c in ch) + ' + "%s"' % it.get("rime", "")
        ans = it["answer"] + it.get("rime", "")
    else:
        opts = " / ".join(str(label(c)) for c in ch)
        a = next((c for c in ch if str(c.get("id")) == str(it["answer"])), None)
        ans = label(a) if a else it["answer"]
    level = {1: "easy", 2: "medium", 3: "hard"}.get(int(it.get("difficulty", 2)), "medium")
    return "| %s | %s | %s | %s | **%s** |" % (SK.get(it["sub_skill"], it["sub_skill"]), level, cell(q), cell(opts), cell(ans))


out = ["# Questions for every lesson", "",
       "Made from `reading-racoon/content/<track>/levels_N.json` (draft content for teacher review), in the game's "
       "lesson order (D-053). Each lesson lists the questions its game can show. BKT picks which skill comes next, so "
       "a mixed lesson asks from more than one skill. Rescue questions are left out. Remake with "
       "`python lesson_questions.py <content dir> <this file>`.", ""]
for track, title in (("english", "English track"), ("bridge", "Bridge track (Bisaya in Worlds 1-2, Filipino in 3-4, English in 5)")):
    out += ["## " + title, ""]
    for w, styles in WORLDS.items():
        d = json.load(open(os.path.join(CONTENT, track, "levels_%d.json" % w), encoding="utf-8"))
        items = [i for i in d["items"] if not i.get("recovery")]
        out += ["### World %d · %s" % (w, WN[w]), ""]
        for k, st in enumerate(styles):
            mine = sorted([i for i in items if acc(st, i)], key=lambda i: (str(i.get("base", i["id"])), int(i.get("difficulty", 2))))
            c = collections.Counter(SK.get(i["sub_skill"]) for i in mine)
            out += ["#### %d-%d %s: %d questions (%s)" % (w, k + 1, NAMES[st], len(mine), ", ".join("%s %d" % x for x in c.items())),
                    "", "| Skill | Difficulty | Question | Choices or tiles | Answer |", "|---|---|---|---|---|"]
            out += [row(i, d.get("passages", {})) for i in mine] + [""]
with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out))
print("rows:", sum(1 for x in out if x.startswith("| ") and not x.startswith("| Skill")))
