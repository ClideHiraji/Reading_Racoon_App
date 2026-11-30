"""Builds the game content for both language tracks (draft: a teacher must check all of it).

    python build.py

Writes reading-racoon/content/<track>/ (levels_1..5, pretest, posttest, practice, story) and
docs/voice/needed-lines.json (every line that still needs a recorded clip).

- Bridge track: the v2 review draft (docs/review/content-draft-v2.json) for the lessons and
  tests, plus items for the new game styles. Bisaya levels 1-2, Filipino 3-4, English 5.
- English track: everything in English (english.py), plus the same new-style items.
- Practice: 10 levels per game style, made here from the word tables in words.py.
Items whose picture isn't drawn yet are left out and listed, so run it again after drawing.
"""
import copy
import json
import os
import random

import english
import fit_game
import story
from words import (ANCHORS, ANIMALS, CASES, COMPUTER, FACTS, LOOKALIKE, MOVERS, NEXT_STORIES, PIKO,
                   RHYMES_EN, SENTENCES, SEQUENCES, SIGHT, SPOT_WORDS, WORDS)

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
REPO = os.path.normpath(os.path.join(GAME, ".."))
PICS = {f[:-4] for f in os.listdir(os.path.join(GAME, "assets", "pictures")) if f.endswith(".svg")}
TAG = {"en": "en-placeholder", "fil": "fil-placeholder", "bis": "bis-placeholder"}
TRACK_LANG = {"bridge": {1: "bis", 2: "bis", 3: "fil", 4: "fil", 5: "en"},
              "english": {1: "en", 2: "en", 3: "en", 4: "en", 5: "en"}}
# Practice games and the world they first show up in (GameStyles.WORLD_LESSONS).
GAME_WORLD = {"feed_buddy": 1, "rhyme_pop": 1, "sound_baskets": 1, "fishing": 1, "river_hop": 1,
              "sound_boxes": 2, "magic_wand": 2, "spin_words": 2, "jumble": 2, "syllable_train": 2,
              "combo_lock": 3, "word_match": 3, "word_catch": 3, "sentence_builder": 3, "what_next": 3,
              "word_search": 4, "crossword": 4, "read_make": 4, "story_detective": 4, "story_shuffle": 4}
# The order Practice is drawn in: the old game order, so the shared random stream (and every game's draft
# questions) stays the same. Piko and Hidden Picture Hunt left the game; their rounds are drawn and dropped.
PRACTICE_ORDER = ["feed_buddy", "sound_baskets", "rhyme_pop", "fishing", "river_hop", "hidden_hunt", "magic_wand",
                  "spin_words", "word_catch", "syllable_train", "piko", "combo_lock", "sound_boxes", "sentence_builder",
                  "what_next", "read_make", "story_detective", "story_shuffle", "word_search", "crossword", "word_match",
                  "jumble"]
GONE_WORLD = {"hidden_hunt": 2, "piko": 3}
# Feed the Buddy feeds Racoon, so its choices are all food (GameStyles.FOOD in the game keeps the same list).
FOOD = ["apple", "banana", "coconut", "corn", "grapes", "mango", "pear", "pumpkin", "tomato", "watermelon"]
missing = {}


# --- Words -------------------------------------------------------------------------------

def li(lang):
    return {"en": 0, "fil": 1, "bis": 2}[lang]


def syl(pic, lang):
    return WORDS[pic][li(lang)].split("-")


def word(pic, lang):
    if pic not in WORDS:
        return pic
    return "".join(syl(pic, lang))


def has_pic(pic):
    if pic and pic not in PICS:
        missing[pic] = missing.get(pic, 0) + 1
        return False
    return True


def unique_parts(pic, lang):
    """No syllable twice (tiles and rings are matched by their text)."""
    return len(set(syl(pic, lang))) == len(syl(pic, lang))


def pics_of(lang, ok=None):
    """Pictured words in a language, short words first."""
    out = [p for p in WORDS if p in PICS and (ok is None or ok(p))]
    return sorted(out, key=lambda p: (len(word(p, lang)), p))


def item_pictures(it):
    out = [it.get("picture"), it.get("mover"), it.get("from_picture")]
    out += [c.get("picture") for c in it.get("choices", [])]
    out += [t.get("picture") for t in it.get("tiles", []) if isinstance(t, dict)]
    out += [w.get("picture") for w in it.get("words", [])]
    out += [c.get("picture") for c in it.get("pairs", [])]
    return [p for p in out if p]


def drawn(it):
    return all(has_pic(p) for p in item_pictures(it))


def rhymes(lang):
    """Pairs that rhyme: English by hand, Filipino and Bisaya by the last syllable."""
    if lang == "en":
        return [(a, b) for a, b in RHYMES_EN if a in PICS and b in PICS]
    out = []
    ps = pics_of(lang)
    for i, a in enumerate(ps):
        for b in ps[i + 1:]:
            if word(a, lang) != word(b, lang) and syl(a, lang)[-1] == syl(b, lang)[-1] \
                    and len(syl(a, lang)[-1]) >= 2:
                out.append((a, b))
    return out


def rhyme_word(pic, lang):
    return pic if pic not in WORDS else word(pic, lang)


# --- Lines in each language --------------------------------------------------------------

L = {
    "feed": {"en": "Feed your buddy the one you hear.", "fil": "Ipakain sa kaibigan ang narinig mo.",
             "bis": "Ipakaon sa imong higala ang imong nadungog."},
    "feed_sound": {"en": "Which food starts with this sound?",
                   "fil": "Aling pagkain ang nagsisimula sa tunog na ito?",
                   "bis": "Asa nga pagkaon ang nagsugod sa kini nga tingog?"},
    "hop": {"en": "Help Racoon cross the river! Tap the rock with the word you hear.",
            "fil": "Tulungan si Racoon na tumawid sa ilog! Pindutin ang batong may salitang narinig mo.",
            "bis": "Tabangi si Racoon sa pagtabok sa suba! Pindota ang bato nga adunay pulong nga imong nadungog."},
    "count_read": {"en": "Read the word. How many parts does %s have? One stone for each part.",
                   "fil": "Basahin ang salita. Ilang pantig mayroon ang %s? Isang bato sa bawat pantig.",
                   "bis": "Basaha ang pulong. Pila ka pantig ang %s? Usa ka bato sa matag pantig."},
    "basket": {"en": "Which one starts with this sound? Drop it in the basket.",
               "fil": "Alin ang nagsisimula sa tunog na ito? Ilagay sa basket.",
               "bis": "Asa ang nagsugod sa kini nga tingog? Ibutang sa bukag o basket."},
    "feed_letter": {"en": "Which letter does this food start with?",
                    "fil": "Sa anong titik nagsisimula ang pagkaing ito?",
                    "bis": "Sa unsang letra nagsugod kini nga pagkaon?"},
    "fish_letter": {"en": "Catch the fish with the letter you hear.",
                    "fil": "Hulihin ang isdang may titik na narinig mo.",
                    "bis": "Dakpa ang isda nga adunay letra nga imong nadungog."},
    "hop_sound": {"en": "Hop on the rock whose picture starts with this sound.",
                  "fil": "Lumukso sa batong ang larawan ay nagsisimula sa tunog na ito.",
                  "bis": "Lukso sa bato nga ang hulagway nagsugod sa kini nga tingog."},
    "rhyme": {"en": "Which one rhymes with %s?", "fil": "Alin ang katugma ng %s?",
              "bis": "Asa ang katugma sa %s?"},
    "count": {"en": "How many parts do you hear in %s? One stone for each part.",
              "fil": "Ilang pantig ang naririnig mo sa %s? Isang bato sa bawat pantig.",
              "bis": "Pila ka pantig ang imong madungog sa %s? Usa ka bato sa matag pantig."},
    "fish": {"en": "Catch the fish with the word you hear.", "fil": "Hulihin ang isdang may salitang narinig mo.",
             "bis": "Dakpa ang isda nga adunay pulong nga imong nadungog."},
    "hunt": {"en": "Find it in the picture!", "fil": "Hanapin ito sa larawan!", "bis": "Pangitaa kini sa hulagway!"},
    "wand": {"en": "Put in the missing letter.", "fil": "Ilagay ang nawawalang titik.",
             "bis": "Ibutang ang kulang nga letra."},
    "wand_from": {"en": "Change one letter: %s becomes this picture.",
                  "fil": "Palitan ang isang titik: ang %s ay magiging larawang ito.",
                  "bis": "Ilisi ang usa ka letra: ang %s mahimong kini nga hulagway."},
    "spin": {"en": "Spin to make the word for the picture.", "fil": "Paikutin para mabuo ang salita ng larawan.",
             "bis": "Tuyoka aron mabuo ang pulong sa hulagway."},
    "catch": {"en": "Catch the word for the picture.", "fil": "Hulihin ang salita ng larawan.",
              "bis": "Saloa ang pulong sa hulagway."},
    "train": {"en": "Hook the parts to make the word.", "fil": "Ikabit ang mga pantig para mabuo ang salita.",
              "bis": "Ikabit ang mga pantig aron mabuo ang pulong."},
    "piko": {"en": "Hop on the sound you hear.", "fil": "Lumukso sa pantig na narinig mo.",
             "bis": "Lukso sa pantig nga imong nadungog."},
    "lock": {"en": "Turn the rings to make the word, then open the lock.",
             "fil": "Paikutin ang mga gulong para mabuo ang salita, saka buksan ang kandado.",
             "bis": "Tuyoka ang mga ligid aron mabuo ang pulong, unya ablihi ang kandado."},
    "bingo": {"en": "Find the word you hear and mark it.", "fil": "Hanapin at markahan ang salitang narinig mo.",
              "bis": "Pangitaa ug markahi ang pulong nga imong nadungog."},
    "jumble": {"en": "Put the letters in order to spell the word you hear.",
               "fil": "Ayusin ang mga titik para mabuo ang salitang narinig mo.",
               "bis": "Hanaya ang mga letra aron mabuo ang pulong nga imong nadungog."},
    "build": {"en": "Put the words in order.", "fil": "Ayusin ang mga salita.", "bis": "Hanaya ang mga pulong."},
    "make": {"en": "Read it, then make it happen.", "fil": "Basahin, saka gawin ito.",
             "bis": "Basaha, unya buhata kini."},
    "detective": {"en": "Read the clues. %s", "fil": "Basahin ang mga palatandaan. %s",
                  "bis": "Basaha ang mga timailhan. %s"},
    "shuffle": {"en": "Put the story in order.", "fil": "Ayusin ang kuwento.", "bis": "Hanaya ang sugilanon."},
    "search": {"en": "Find the word in the letters.", "fil": "Hanapin ang salita sa mga titik.",
               "bis": "Pangitaa ang pulong sa mga letra."},
    "cross": {"en": "Fill in the words for the pictures.", "fil": "Punan ang mga salita ng mga larawan.",
              "bis": "Pun-a ang mga pulong sa mga hulagway."},
    "match": {"en": "Draw a line from each word to its picture.",
              "fil": "Gumuhit ng linya mula sa bawat salita papunta sa larawan nito.",
              "bis": "Pagdrowing og linya gikan sa matag pulong ngadto sa iyang hulagway."},
    "match_h": {"en": "Read each word slowly. Which picture is it?",
                "fil": "Basahin nang dahan-dahan ang bawat salita. Aling larawan ito?",
                "bis": "Basaha og hinay ang matag pulong. Unsang hulagway kini?"},
    "hint_listen": {"en": "Listen again, then look at each one.", "fil": "Makinig muli, saka tingnan ang bawat isa.",
                    "bis": "Paminaw pag-usab, unya tan-awa ang matag usa."},
    "is": {"en": "It is %s.", "fil": "Ito ay %s.", "bis": "Kini ang %s."},
    "starts": {"en": "%s starts with %s.", "fil": "Nagsisimula ang %s sa %s.", "bis": "Nagsugod ang %s sa %s."},
    "rhymes": {"en": "%s and %s end the same way.", "fil": "Magkatugma ang %s at %s.",
               "bis": "Magkatugma ang %s ug %s."},
    "parts": {"en": "%s has %d parts: %s.", "fil": "Ang %s ay may %d pantig: %s.",
              "bis": "Ang %s adunay %d ka pantig: %s."},
    "first_h": {"en": "Say each word slowly. Listen to its first sound.",
                "fil": "Sabihin nang dahan-dahan ang bawat salita. Pakinggan ang unang tunog.",
                "bis": "Isulti hinay-hinay ang matag pulong. Paminawa ang unang tingog."},
    "say_slow": {"en": "Say it slowly and clap for each part.", "fil": "Sabihin nang dahan-dahan at pumalakpak sa bawat pantig.",
                 "bis": "Isulti hinay-hinay ug pakpak sa matag pantig."},
}


def t(key, lang, *args):
    s = L[key].get(lang, L[key]["en"])
    return s % args if args else s


def cap(s, lang="en"):
    """A capital for an English sentence's first word; Filipino and Bisaya lines start with "Ang"."""
    return s[:1].upper() + s[1:] if lang == "en" else s


# --- One item of each new shape ----------------------------------------------------------

def base(iid, skill, level, comp, lang, task, prompt, **more):
    it = {"id": iid, "sub_skill": skill, "level": level, "competency": comp, "language": TAG[lang],
          "task_type": task, "prompt": prompt, "tts_text": more.pop("tts", prompt), "recovery": False,
          "tier": more.pop("tier", 1), "new": True}
    it.update(more)
    return it


def pic_choice(pic, lang, label=True):
    c = {"id": pic, "picture": pic, "say": word(pic, lang)}
    if label:
        c["label"] = word(pic, lang)
    return c


def choose_others(rng, pool, n, avoid):
    pool = [p for p in pool if p not in avoid]
    rng.shuffle(pool)
    return pool[:n]


def i_hear_picture(iid, skill, level, comp, lang, key, target, others, rng, label=False, audio=True):
    choices = [pic_choice(p, lang, label) for p in [target] + others]
    rng.shuffle(choices)
    w = word(target, lang)
    return base(iid, skill, level, comp, lang, "tap_choice", t(key, lang), tts=w + ". " + t(key, lang),
                choices=choices, answer=target, audio={"kind": "word", "value": w},
                hint=t("hint_listen", lang), explain=t("is", lang, w))


def i_first_sound(iid, level, lang, target, others, rng):
    letter = word(target, lang)[0]
    choices = [pic_choice(p, lang) for p in [target] + others]
    rng.shuffle(choices)
    return base(iid, "phonics", level, "RL1PWS-I-3", lang, "tap_choice", t("basket", lang),
                tts=letter + ". " + t("basket", lang), choices=choices, answer=target,
                audio={"kind": "sound", "value": letter},
                hint=t("first_h", lang), explain=t("starts", lang, cap(word(target, lang), lang), letter))


def i_rhyme(iid, level, lang, a, b, others, rng):
    wa = rhyme_word(a, lang)
    choices = [{"id": p, "picture": p, "label": rhyme_word(p, lang), "say": rhyme_word(p, lang)}
               for p in [b] + others]
    rng.shuffle(choices)
    return base(iid, "phonological_awareness", level, "RL1PA-I-3", lang, "tap_choice", t("rhyme", lang, wa),
                picture=a, word=wa, choices=choices, answer=b, hint=t("say_slow", lang),
                explain=t("rhymes", lang, cap(wa, lang), rhyme_word(b, lang)))


def i_count(iid, level, lang, pic):
    parts = syl(pic, lang)
    w = word(pic, lang)
    return base(iid, "phonological_awareness", level, "RL1PA-I-2", lang, "tap_choice", t("count", lang, w),
                picture=pic, word=w, count="syllables", audio={"kind": "word", "value": w},
                choices=[{"id": str(n), "label": str(n)} for n in range(1, 5)], answer=str(len(parts)),
                hint=t("say_slow", lang), explain=t("parts", lang, cap(w, lang), len(parts), "-".join(parts)))


def i_words(iid, skill, level, comp, lang, key, target, others, rng, picture=None):
    """Answers are written words (Fishing, Word Catch)."""
    choices = [{"id": p, "label": word(p, lang)} for p in [target] + others]
    rng.shuffle(choices)
    w = word(target, lang)
    more = {"picture": picture} if picture else {"audio": {"kind": "word", "value": w}}
    return base(iid, skill, level, comp, lang, "tap_choice", t(key, lang), choices=choices, answer=target,
                hint=t("hint_listen", lang), explain=t("is", lang, w), **more)


def i_missing_letter(iid, level, lang, pic, where, rng, n, from_word=""):
    w = word(pic, lang)
    i = {"first": 0, "last": len(w) - 1}.get(where, len(w) // 2)
    right = w[i]
    others = []
    if right in LOOKALIKE and LOOKALIKE[right] != right:
        others.append(LOOKALIKE[right])
    pool = [c for c in "abdeiklmnopstu" if c != right and c not in others]
    rng.shuffle(pool)
    others = (others + pool)[: n - 1]
    letters = [right] + others
    rng.shuffle(letters)
    it = base(iid, "phonics", level, "RL1PWS-I-4" if from_word else "RL1PWS-I-3", lang, "drag_letter",
              t("wand_from", lang, from_word) if from_word else t("wand", lang),
              picture=pic, pattern=w[:i] + "_" + w[i + 1:], choices=[{"id": c, "label": c} for c in letters],
              answer=right, hint=t("say_slow", lang), explain=t("is", lang, w))
    if from_word:
        it["from_word"] = from_word
        it["word_after"] = w
    return it


def i_spin(iid, level, lang, pic, rng, n=4):
    parts = syl(pic, lang)
    w = word(pic, lang)
    onset = parts[0] if lang != "en" else w[0]
    rime = w[len(onset):]
    pool = [s for s in (PIKO[lang] if lang != "en" else list("bcdfghlmnprst")) if s != onset]
    rng.shuffle(pool)
    choices = [onset] + pool[:n - 1]
    rng.shuffle(choices)
    return base(iid, "phonics", level, "RL1PWS-I-4", lang, "spin_words", t("spin", lang), picture=pic,
                rime=rime, choices=[{"id": c, "label": c} for c in choices], answer=onset,
                hint=t("say_slow", lang), explain=t("is", lang, w))


def i_train(iid, level, lang, pic):
    parts = syl(pic, lang)
    return base(iid, "phonological_awareness" if level <= 2 else "phonics", level,
                "RL1PA-I-2" if level <= 2 else "RL1PWS-I-5", lang, "order_tiles", t("train", lang),
                variant="syllables", picture=pic, tiles=parts, answer="|".join(parts),
                hint=t("say_slow", lang), explain=t("parts", lang, cap(word(pic, lang), lang), len(parts), "-".join(parts)))


def i_jumble(iid, level, lang, pic):
    """Letter Jumble: the pictured word's letters, jumbled by the game; tap them in order. The word has no
    letter twice, so each tile is one letter and the answer is the letters in order."""
    w = word(pic, lang)
    letters = list(w)
    return base(iid, "vocabulary", level, "RL1VWK-I-2a", lang, "order_tiles", t("jumble", lang),
                tts=w + ". " + t("jumble", lang), variant="letters", picture=pic, tiles=letters, answer="|".join(letters),
                audio={"kind": "word", "value": w}, hint=t("first_h", lang), explain=t("is", lang, w))


def jumble_words(lang, lo, hi):
    """Pictured words of lo..hi letters with no letter twice (plain a-z), for Letter Jumble."""
    return pics_of(lang, lambda p: lo <= len(word(p, lang)) <= hi and word(p, lang).isalpha()
                   and word(p, lang).islower() and len(set(word(p, lang))) == len(word(p, lang)))


def i_piko(iid, level, lang, right, others, rng):
    choices = [right] + others
    rng.shuffle(choices)
    return base(iid, "phonics", level, "RL1PWS-I-2", lang, "tap_choice", t("piko", lang),
                tts=right + ". " + t("piko", lang), choices=[{"id": c, "label": c} for c in choices],
                answer=right, audio={"kind": "syllable", "value": right}, hint=t("hint_listen", lang),
                explain=t("is", lang, right))


def i_lock(iid, level, lang, pic, rng):
    parts = syl(pic, lang)
    if len(parts) == 2:   # the two-ring lock, as before (same random draws)
        firsts = sorted({syl(p, lang)[0] for p in WORDS if len(syl(p, lang)) == 2} - {parts[0]})   # sorted: same output each run
        seconds = sorted({syl(p, lang)[1] for p in WORDS if len(syl(p, lang)) == 2} - {parts[1]})
        rng.shuffle(firsts)
        rng.shuffle(seconds)
        rings = [[parts[0]] + firsts[:7], [parts[1]] + seconds[:7]]
    else:   # one ring per part, each with 7 other syllables
        every = sorted({s for p in WORDS for s in syl(p, lang)})
        rings = []
        for x in parts:
            others = [s for s in every if s != x]
            rng.shuffle(others)
            rings.append([x] + others[:7])
    for r in rings:
        rng.shuffle(r)
    w = word(pic, lang)
    return base(iid, "phonics", level, "RL1PWS-I-4", lang, "combo_lock", t("lock", lang), picture=pic,
                rings=rings, answer="|".join(parts), audio={"kind": "word", "value": w},
                hint=t("say_slow", lang), explain=t("parts", lang, cap(w, lang), len(parts), "-".join(parts)))


def i_bingo(iid, level, lang, right, others, rng):
    choices = [right] + others
    rng.shuffle(choices)
    return base(iid, "vocabulary", level, "RL1VWK-I-3", lang, "tap_choice", t("bingo", lang),
                tts=right + ". " + t("bingo", lang), choices=[{"id": c, "label": c} for c in choices],
                answer=right, audio={"kind": "word", "value": right}, hint=t("hint_listen", lang),
                explain=t("is", lang, right))


def i_sentence(iid, level, lang, text, skill="fluency"):
    words = text.split(" ")
    return base(iid, skill, level, "RL1BPK-I-3a", lang, "order_tiles", t("build", lang), variant="sentence",
                tiles=words, answer="|".join(words), tts=text + " " + t("build", lang),
                hint={"en": "A sentence starts with a capital letter.", "fil": "Nagsisimula ang pangungusap sa malaking titik.",
                      "bis": "Nagsugod ang sentence sa dakong letra."}[lang], explain=text)


def i_make(iid, level, lang, mover, anchor, spots, rng):
    right = spots[0]
    if lang == "en":
        sentence = "The %s is %s the %s." % (word(mover, "en"), SPOT_WORDS["en"][right], word(anchor, "en"))
    else:
        sentence = "Ang %s ay nasa %s ng %s." % (word(mover, "fil"), SPOT_WORDS["fil"][right], word(anchor, "fil"))
    sw = SPOT_WORDS["en" if lang == "en" else "fil"]
    choices = [{"id": s, "spot": s, "label": sw[s]} for s in spots]
    rng.shuffle(choices)
    # Read It, Make It Happen is the reading-fluency lesson: read the sentence well enough to act it out.
    return base(iid, "fluency", level, "RL1CAT-I-1", lang, "tap_choice", t("make", lang),
                tts=sentence + " " + t("make", lang), sentence=sentence, picture=anchor, mover=mover,
                choices=choices, answer=right, hint={"en": "Read the sentence again. Where does it go?",
                "fil": "Basahin muli ang pangungusap. Saan ito ilalagay?"}["en" if lang == "en" else "fil"],
                explain=sentence)


def i_detective(iid, level, lang, case, culprit, suspects, clues):
    q = CASES[case][0 if lang == "en" else 1]
    choices = [{"id": a, "picture": a, "label": word(a, lang)} for a in suspects]
    k = 0 if lang == "en" else 1
    return base(iid, "literal_comprehension", level, "RL1CAT-I-3a", lang, "tap_choice",
                t("detective", lang, q), clues=[FACTS[f][k] for f in clues], picture=case, choices=choices,
                answer=culprit, hint={"en": "Read each clue. Which one fits every clue?",
                "fil": "Basahin ang bawat palatandaan. Alin ang bagay sa lahat?"}["en" if lang == "en" else "fil"],
                explain=" ".join(FACTS[f][k] for f in clues))


def mystery(rng, level):
    """A culprit and suspects, with clues that leave only the culprit."""
    names = [a for a in ANIMALS if a in PICS]
    for _ in range(200):
        c, a, b = rng.sample(names, 3)
        f1 = sorted((ANIMALS[c] & ANIMALS[a]) - ANIMALS[b])
        f2 = sorted(ANIMALS[c] - ANIMALS[a])
        if not f2:
            continue
        if level <= 3:
            return c, [c, a], [rng.choice(sorted(ANIMALS[c] - ANIMALS[a]))]
        if not f1:
            continue
        clues = [rng.choice(f1), rng.choice(f2)]
        if level >= 8:
            common = sorted(ANIMALS[c] & ANIMALS[a] & ANIMALS[b])
            if common:
                clues = [rng.choice(common)] + clues
        s = [c, a, b]
        rng.shuffle(s)
        return c, s, clues
    raise RuntimeError("no mystery")


def i_shuffle(iid, level, lang, events):
    tiles = [{"id": "e%d" % i, "text": e[0], "picture": e[1]} for i, e in enumerate(events)]
    for tl in tiles:
        if tl["picture"] not in PICS:
            del tl["picture"]
    return base(iid, "literal_comprehension", level, "RL1CAT-I-2b", lang, "order_tiles", t("shuffle", lang),
                variant="sequence", tiles=tiles, answer="|".join(x["id"] for x in tiles),
                hint={"en": "What happened first?", "fil": "Ano ang unang nangyari?", "bis": "Unsa ang una nga nahitabo?"}[lang],
                explain=" ".join(e[0] for e in events))


def i_search(iid, level, lang, w, size, rng, skill="vocabulary", picture=None):
    w = w.upper()
    letters = "ABDEGHIKLMNOPRSTUWY" if lang != "en" else "ABCDEFGHIKLMNOPRSTUVWY"
    grid = [[rng.choice(letters) for _ in range(size)] for _ in range(size)]
    down = rng.random() < 0.4 and len(w) <= size
    r = rng.randint(0, size - (len(w) if down else 1))
    c = rng.randint(0, size - (1 if down else len(w)))
    for i, ch in enumerate(w):
        grid[r + (i if down else 0)][c + (0 if down else i)] = ch
    more = {"picture": picture} if picture else {}
    return base(iid, skill, level, "RL1VWK-I-2a", lang, "word_search", t("search", lang), tts=t("search", lang) + " " + w.lower(),
                grid=["".join(row) for row in grid], answer=w, at=[r, c, 1 if down else 0],
                hint={"en": "Find its first letter, then look across and down.", "fil": "Hanapin ang unang titik, saka tumingin pakanan at pababa."}["en" if lang == "en" else "fil"],
                explain=t("is", lang, w.lower()), **more)


def crossing(a, b):
    """Where word b (down) can cross word a (across): (index in a, index in b) or None."""
    for i, ch in enumerate(a):
        j = b.find(ch)
        if j >= 0:
            return i, j
    return None


def i_cross(iid, level, lang, pics, rng):
    ws = [word(p, lang).upper() for p in pics]
    a = ws[0]
    words = []
    x = crossing(a, ws[1])
    if not x:
        return None
    i, j = x
    row0 = j   # the across word sits on the down word's crossing row
    words.append({"word": a, "picture": pics[0], "row": row0, "col": 0, "down": False})
    words.append({"word": ws[1], "picture": pics[1], "row": 0, "col": i, "down": True})
    if len(ws) > 2:
        found = None
        for i2, ch in enumerate(a):
            if abs(i2 - i) < 2:
                continue
            j2 = ws[2].find(ch)
            if j2 >= 0 and j2 <= row0:
                found = (i2, j2)
                break
        if not found:
            return None
        i2, j2 = found
        words.append({"word": ws[2], "picture": pics[2], "row": row0 - j2, "col": i2, "down": True})
    letters = sorted(set("".join(ws)))
    extra = [ch for ch in "AEIOUKLMNST" if ch not in letters]
    rng.shuffle(extra)
    tray = letters + extra[:2]
    rng.shuffle(tray)
    return base(iid, "vocabulary", level, "RL1VWK-I-2a", lang, "crossword", t("cross", lang), words=words,
                letters=tray, answer="|".join(ws),
                hint={"en": "Say the picture's name slowly, one sound at a time.", "fil": "Sabihin nang dahan-dahan ang pangalan ng larawan."}["en" if lang == "en" else "fil"],
                explain=", ".join(w.lower() for w in ws))


def i_match(iid, level, lang, pics):
    """Word Match: each written word gets a line to its picture. The answer is the pair ids in order."""
    pairs = [{"id": p, "picture": p, "label": word(p, lang)} for p in pics]
    return base(iid, "vocabulary", level, "RL1VWK-I-2a", lang, "word_match", t("match", lang), pairs=pairs,
                answer="|".join(pics), hint=t("match_h", lang), explain=", ".join(word(p, lang) for p in pics))


def match_words(lang, n):
    """Pictured words for Word Match level n: short words first, longer ones later."""
    lo, hi = (3, 4) if n <= 3 else ((4, 5) if n <= 6 else (4, 8))
    return pics_of(lang, lambda p: lo <= len(word(p, lang)) <= hi)


def match_rounds(lang, n, rounds, pairs, rng):
    """`rounds` sets of `pairs` words for one level, no word twice in a set, no two first letters alike."""
    pool = spread(match_words(lang, n), n, rounds * pairs * 2 + 3)   # +3: no two levels start on the same word
    out = []
    used = set()
    for r in range(rounds):
        pick = []
        fresh = [p for p in pool[r * pairs * 2:] + pool if p not in used]
        for p in fresh + pool:
            if p not in pick and word(p, lang)[0] not in [word(q, lang)[0] for q in pick]:
                pick.append(p)
            if len(pick) == pairs:
                break
        used.update(pick)
        out.append(pick)
    return out


def i_next(pid, lang, story_row, level, rng):
    title, scene, text, q1, a1, o1, q2, a2, o2 = story_row
    p = {"level": level, "language": TAG[lang], "scene": scene, "title": title, "text": text}
    out = []
    for k, (q, a, o) in enumerate([(q1, a1, o1), (q2, a2, o2)]):
        choices = [{"id": x, "picture": x} for x in [a] + o]
        rng.shuffle(choices)
        out.append(base("%s-q%d" % (pid, k + 1), "literal_comprehension", level,
                        "RL1CAT-I-2d" if k == 0 else "RL1CAT-I-2a", lang, "tap_choice", q, passage=pid,
                        choices=choices, answer=a,
                        hint={"en": "Think about the story. What makes sense?", "fil": "Isipin ang kuwento. Ano ang may katuturan?"}["en" if lang == "en" else "fil"],
                        explain=text))
    return p, out


# --- Lesson items for the new styles -----------------------------------------------------

# Five-event stories for the hard Story Shuffle questions (draft, for teacher review). (event, picture or None)
LONG_STORIES = {
    "en": [
        [("Ben plants a seed.", "flower"), ("He waters it every day.", "water"), ("A small leaf comes out.", "leaf"),
         ("The plant grows tall.", "tree"), ("A red flower opens.", "flower")],
        [("Ana is hungry.", None), ("She takes a banana.", "banana"), ("She peels the banana.", "banana"),
         ("She eats it all.", None), ("She throws the peel in the bin.", None)],
        [("The hen lays an egg.", "hen"), ("The egg gets warm.", None), ("The egg cracks.", None),
         ("A chick comes out.", "bird"), ("The chick walks with the hen.", "hen")],
    ],
    "fil": [
        [("Nagtanim si Ben ng buto.", "flower"), ("Dinilig niya ito araw-araw.", "water"), ("May lumabas na maliit na dahon.", "leaf"),
         ("Tumaas ang halaman.", "tree"), ("Namukadkad ang pulang bulaklak.", "flower")],
        [("Gutom si Ana.", None), ("Kumuha siya ng saging.", "banana"), ("Binalatan niya ang saging.", "banana"),
         ("Kinain niya ito lahat.", None), ("Itinapon niya ang balat sa basurahan.", None)],
        [("Nangitlog ang inahin.", "hen"), ("Uminit ang itlog.", None), ("Nabasag ang itlog.", None),
         ("Lumabas ang sisiw.", "bird"), ("Naglakad ang sisiw kasama ang inahin.", "hen")],
    ],
}


def more_for_thin_lessons(track, lang, pre, anchors, movers):
    """More questions for the lessons that had fewer than 8, made easy to hard (fewer or more choices, longer
    words, more parts). Each block has its own random stream, so the other content stays the same."""
    out = []
    r = random.Random("%s-more" % track)
    l1, l2, l3, l4, l5 = (lang[k] for k in range(1, 6))
    # World 1, Rhyme Pop: 2, 3 or 4 choices
    pairs = rhymes(l1)
    ws1 = pics_of(l1)
    for k, (a, b) in enumerate(pairs[:6]):
        ends = lambda q: syl(q, l1)[-1] if q in WORDS and l1 != "en" else rhyme_word(q, l1)[-2:]
        others = [q for q in ws1 if ends(q) != ends(b) and q not in (a, b)]
        out.append(i_rhyme("%s-rp1-%02d" % (pre, k + 1), 1, l1, b, a, choose_others(r, others, 1 + k % 3, []), r))
    ws2 = pics_of(l2)
    # World 2, Sound Boxes: words of 2, 3 and 4 parts
    by_syl = lambda n: [p for p in ws2 if len(syl(p, l2)) == n]
    for k, p in enumerate(by_syl(4)[:2] + by_syl(2)[:3]):   # 4 parts hard, 2 parts easy
        out.append(i_count("%s-sx2-%02d" % (pre, k + 1), 2, l2, p))
    # World 2, Spin the Words: 2, 3 or 4 choices on the wheel
    spin = [p for p in ws2 if (len(syl(p, l2)) >= 2 or l2 == "en") and 3 <= len(word(p, l2)) <= 7]
    for k, p in enumerate(spin[5:11]):
        out.append(i_spin("%s-sw2-%02d" % (pre, k + 1), 2, l2, p, r, 2 + k % 3))
    # World 2, Syllable Train: words of 2, 3 and 4 parts, no part twice
    train = [p for n in (4, 3, 2) for p in ws2 if len(syl(p, l2)) == n and unique_parts(p, l2)]
    for k, p in enumerate([p for p in train if p not in ("banana", "rabbit", "butterfly")][:6]):
        out.append(i_train("%s-st2-%02d" % (pre, k + 1), 2, l2, p))
    # World 3, Combination Lock: more two-part words
    lock = pics_of(l3, lambda p: len(syl(p, l3)) == 2 and unique_parts(p, l3))
    for k, p in enumerate(lock[5:9]):
        out.append(i_lock("%s-cx3-%02d" % (pre, k + 1), 3, l3, p, r))
    # ... and three-part words, the hard locks
    for k, p in enumerate(pics_of(l3, lambda p: len(syl(p, l3)) == 3 and unique_parts(p, l3))[:3]):
        out.append(i_lock("%s-c3x3-%02d" % (pre, k + 1), 3, l3, p, r))
    # World 3, Word Match: two-pair sets, the easy ones
    for k, pics in enumerate(match_rounds(l3, 2, 3, 2, random.Random("%s-match3e" % track))):
        out.append(i_match("%s-wme3-%02d" % (pre, k + 1), 3, l3, pics))
    # World 3 and 5, Sentence Builder: long sentences (World 3, hard) and short ones (World 5, easy)
    s3 = SENTENCES[l3 if l3 in SENTENCES else "en"]
    for k, s in enumerate([s for s in s3 if len(s.split()) >= 7][:3] + [s for s in s3 if 5 <= len(s.split()) <= 6][:2]):
        out.append(i_sentence("%s-sl3-%02d" % (pre, k + 1), 3, l3, s))
    s5 = SENTENCES[l5 if l5 in SENTENCES else "en"]
    for k, s in enumerate([s for s in s5 if len(s.split()) <= 4][:3]):
        out.append(i_sentence("%s-ss5e-%02d" % (pre, k + 1), 5, l5, s))
    # World 2, Letter Jumble: spread over 3, 4 and 5 letters is in lesson_extras
    # World 4, Picture Crossword: more pairs and some threes
    ps = pics_of(l4, lambda p: 3 <= len(word(p, l4)) <= 5)
    made, tries = 0, 0
    while made < 4 and tries < 600:
        tries += 1
        pick = r.sample(ps, 2 if made < 2 else 3)
        it = i_cross("%s-cx4-%02d" % (pre, made + 1), 4, l4, pick, r)
        if it:
            out.append(it)
            made += 1
    # World 4, Word Search: small grids (easy)
    for k, p in enumerate(pics_of(l4, lambda p: len(word(p, l4)) == 3)[:3]):
        out.append(i_search("%s-wx4-%02d" % (pre, k + 1), 4, l4, word(p, l4), 4, r, picture=p))
    for k, p in enumerate(pics_of(l4, lambda p: len(word(p, l4)) in (4, 5))[:3]):   # middle grids
        out.append(i_search("%s-wm4-%02d" % (pre, k + 1), 4, l4, word(p, l4), 5, r, picture=p))
    # World 4 and 5, Story Shuffle: stories the lessons didn't use yet (3, 4 and 5 events)
    seq4 = SEQUENCES["en" if l4 == "en" else "fil"]
    for k in range(4):
        out.append(i_shuffle("%s-sx4-%02d" % (pre, k + 1), 4, l4, seq4[k]))
    for k in range(4):
        out.append(i_shuffle("%s-sx5-%02d" % (pre, k + 1), 5, "en", SEQUENCES["en"][4 + k]))
    # World 4 and 5, Story Shuffle: five-event stories, the hard ones (draft, for teacher review)
    for k, ev in enumerate(LONG_STORIES["en" if l4 == "en" else "fil"]):
        out.append(i_shuffle("%s-sl4-%02d" % (pre, k + 1), 4, l4, ev))
    for k, ev in enumerate(LONG_STORIES["en"]):
        out.append(i_shuffle("%s-sl5-%02d" % (pre, k + 1), 5, "en", ev))
    # World 5, Sentence Builder: short and long sentences
    for k, s in enumerate(SENTENCES[l5 if l5 in SENTENCES else "en"][44:48]):
        out.append(i_sentence("%s-sx5b-%02d" % (pre, k + 1), 5, l5, s))
    return out


def lesson_extras(track, rng):
    out = []
    lang = TRACK_LANG[track]
    pre = "x" + track[0]
    # Level 1: Sound Boxes (syllable counting) and Sound Baskets / Feed the Buddy (first sounds, words).
    l1 = lang[1]
    words1 = pics_of(l1)
    for k, p in enumerate([p for p in words1 if 1 <= len(syl(p, l1)) <= 3][:8]):
        out.append(i_count("%s-sb1-%02d" % (pre, k + 1), 1, l1, p))
    starts = {}
    for p in words1:
        starts.setdefault(word(p, l1)[0], []).append(p)
    k = 0
    for letter, ps in starts.items():
        others = [p for p in words1 if word(p, l1)[0] != letter]
        if k < 6 and len(others) >= 2:
            out.append(i_first_sound("%s-fs1-%02d" % (pre, k + 1), 1, l1, ps[0], choose_others(rng, others, 2, ps), rng))
            k += 1
    # Level 2: more counting (longer words), Magic Wand with an old word, Word Catch words.
    l2 = lang[2]
    for k, p in enumerate([p for p in pics_of(l2) if len(syl(p, l2)) >= 3][:6]):
        out.append(i_count("%s-sb2-%02d" % (pre, k + 1), 2, l2, p))
    if l2 == "en":
        pairs = [("cat", "hat"), ("box", "fox"), ("goat", "boat"), ("bear", "pear"), ("house", "mouse"),
                 ("hat", "cat"), ("car", "cat")]
        for k, (old, new) in enumerate(pairs):
            if new in PICS and new in WORDS:
                ow, nw = old, word(new, "en")
                i = next((j for j in range(len(nw)) if j >= len(ow) or ow[j] != nw[j]), 0)
                where = "first" if i == 0 else ("last" if i == len(nw) - 1 else "middle")
                out.append(i_missing_letter("%s-mw2-%02d" % (pre, k + 1), 2, "en", new, where, rng, 3, from_word=ow))
    else:
        for k, p in enumerate(pics_of(l2, lambda p: 3 <= len(word(p, l2)) <= 6)[:6]):
            out.append(i_missing_letter("%s-mw2-%02d" % (pre, k + 1), 2, l2, p, ["first", "last", "middle"][k % 3], rng, 3))
    # Level 3: Piko syllables, Bingo sight words, Combination Lock words.
    l3 = lang[3]
    for k in range(8):
        right = PIKO[l3][(k * 5) % len(PIKO[l3])]
        others = choose_others(rng, PIKO[l3], 2 + k % 3, [right])
        out.append(i_piko("%s-pk3-%02d" % (pre, k + 1), 3, l3, right, others, rng))
    for k in range(8):
        right = SIGHT[l3][k * 3 % len(SIGHT[l3])]
        out.append(i_bingo("%s-bg3-%02d" % (pre, k + 1), 3, l3, right, choose_others(rng, SIGHT[l3], 3, [right]), rng))
    for k, p in enumerate(pics_of(l3, lambda p: len(syl(p, l3)) == 2 and unique_parts(p, l3))[:5]):
        out.append(i_lock("%s-cl3-%02d" % (pre, k + 1), 3, l3, p, rng))
    # Level 4: Read It Make It Happen, Story Detective, Story Shuffle, Word Search, Crossword.
    l4 = lang[4]
    movers = [m for m in MOVERS if m in PICS]
    anchors = [a for a in ANCHORS if a in PICS]
    for k in range(8):
        a = anchors[k % len(anchors)]
        spots = ANCHORS[a][:]
        rng.shuffle(spots)
        out.append(i_make("%s-rm4-%02d" % (pre, k + 1), 4, l4, movers[k % len(movers)], a, spots[:3], rng))
    cases = [c for c in CASES if c in PICS]
    for k in range(4):
        c, s, clues = mystery(rng, 6)
        out.append(i_detective("%s-sd4-%02d" % (pre, k + 1), 4, l4, cases[k % len(cases)], c, s, clues))
    seq = SEQUENCES["en" if l4 == "en" else "fil"]
    for k in range(4):
        out.append(i_shuffle("%s-ss4-%02d" % (pre, k + 1), 4, l4, seq[10 + k]))
    for k, p in enumerate(pics_of(l4, lambda p: 3 <= len(word(p, l4)) <= 6)[:6]):
        out.append(i_search("%s-ws4-%02d" % (pre, k + 1), 4, l4, word(p, l4), 6, rng, picture=p))
    if track == "english":
        for k, w in enumerate(COMPUTER[:4]):
            out.append(i_search("%s-wc4-%02d" % (pre, k + 1), 4, "en", w, 8 if len(w) > 6 else 6, rng))
    k = 0
    ps = pics_of(l4, lambda p: 3 <= len(word(p, l4)) <= 5)
    for i, a in enumerate(ps):
        for b in ps[i + 1:]:
            if k < 4 and crossing(word(a, l4).upper(), word(b, l4).upper()):
                it = i_cross("%s-cw4-%02d" % (pre, k + 1), 4, l4, [a, b], rng)
                if it:
                    out.append(it)
                    k += 1
    # Level 5: a few more Story Shuffles in English. Word Match now lives in World 3 (vocabulary, below).
    for k in range(3):
        out.append(i_shuffle("%s-ss5-%02d" % (pre, k + 1), 5, "en", SEQUENCES["en"][14 + k]))
    l5 = lang[5]
    sets = match_rounds(l5, 7, 4, 3, rng) + match_rounds(l5, 9, 4, 4, rng)   # drawn only to keep the shared seed
    l3m = lang[3]
    mrng = random.Random("%s-match3" % track)
    sets = match_rounds(l3m, 4, 4, 3, mrng) + match_rounds(l3m, 6, 4, 4, mrng)
    for k, pics in enumerate(sets):
        out.append(i_match("%s-wm3-%02d" % (pre, k + 1), 3, l3m, pics))
    # Level 1: Feed the Buddy, the food that starts with a sound (all choices are food).
    frng = random.Random("%s-feed1" % track)
    food = [p for p in FOOD if p in PICS and p in WORDS]
    made = 0
    for p in food:
        first = word(p, l1)[0]
        others = [q for q in food if word(q, l1)[0] != first]
        if len(others) >= 2 and made < 8:
            it = i_first_sound("%s-fd1-%02d" % (pre, made + 1), 1, l1, p, choose_others(frng, others, 2, []), frng)
            it.update(sub_skill="phonological_awareness", competency="RL1PA-I-5", prompt=t("feed_sound", l1),
                      tts_text=first + ". " + t("feed_sound", l1))
            out.append(it)
            made += 1
    # Level 1: every World 1 game asks only its own questions, worded for that game ("variant" = the game;
    # GameStyles.OWN_QUESTIONS). Each block has its own random stream, so the other content stays the same.
    for it in out:
        if "-fd1-" in it["id"]:
            it["variant"] = "feed_buddy"
        elif "-fs1-" in it["id"]:
            it["variant"] = "sound_baskets"
    letters = sorted({word(p, l1)[0] for p in words1})
    # Sound Baskets: two more first-sound questions, so a lesson has 8.
    brng = random.Random("%s-basket1" % track)
    have = {it["audio"]["value"] for it in out if "-fs1-" in it["id"]}
    k = len(have)
    for letter, ps in starts.items():
        others = [p for p in words1 if word(p, l1)[0] != letter]
        if letter not in have and k < 8 and len(others) >= 2:
            it = i_first_sound("%s-fs1-%02d" % (pre, k + 1), 1, l1, ps[0], choose_others(brng, others, 2, ps), brng)
            it["variant"] = "sound_baskets"
            out.append(it)
            k += 1
    # Feed the Buddy: which letter a food starts with; he eats it when the right letter is picked.
    lrng = random.Random("%s-feedletter1" % track)
    for k, p in enumerate(food[:8]):
        first = word(p, l1)[0]
        choices = [{"id": x, "label": x} for x in [first] + choose_others(lrng, letters, 2, [first])]
        lrng.shuffle(choices)
        out.append(base("%s-fl1-%02d" % (pre, k + 1), "phonics", 1, "RL1PWS-II-3", l1, "tap_choice",
                        t("feed_letter", l1), tts=word(p, l1) + ". " + t("feed_letter", l1), picture=p,
                        picture_name=word(p, l1), choices=choices, answer=first, variant="feed_buddy",
                        hint=t("first_h", l1), explain=t("starts", l1, cap(word(p, l1), l1), first)))
    # Fishing: catch the fish with the letter you hear.
    hrng = random.Random("%s-fish1" % track)
    pick = letters[:]
    hrng.shuffle(pick)
    for k in range(8):
        right = pick[k % len(pick)]
        choices = [{"id": x, "label": x} for x in [right] + choose_others(hrng, letters, 2, [right])]
        hrng.shuffle(choices)
        out.append(base("%s-fh1-%02d" % (pre, k + 1), "phonics", 1, "RL1PWS-II-2", l1, "tap_choice",
                        t("fish_letter", l1), tts=right + ". " + t("fish_letter", l1), choices=choices,
                        answer=right, audio={"kind": "letter", "value": right}, variant="fishing",
                        hint=t("hint_listen", l1), explain=t("is", l1, right)))
    # River Hop: hop on the rock whose picture starts with the sound (other letters than the baskets first).
    rrng = random.Random("%s-hop1" % track)
    made = 0
    for letter, ps in reversed(list(starts.items())):
        others = [p for p in words1 if word(p, l1)[0] != letter]
        if made < 8 and len(others) >= 2:
            it = i_first_sound("%s-rh1-%02d" % (pre, made + 1), 1, l1, ps[-1], choose_others(rrng, others, 2, ps), rrng)
            it.update(sub_skill="phonological_awareness", competency="RL1PA-I-5", prompt=t("hop_sound", l1),
                      tts_text=letter + ". " + t("hop_sound", l1), variant="river_hop")
            out.append(it)
            made += 1
    # Level 3: Sound Boxes in World 3 (read the word, one stone per syllable): phonics, syllables.
    by_parts = [pics_of(l3, lambda p, n=n: len(syl(p, l3)) == n) for n in (2, 3, 4)]
    mixed = [g[i] for i in range(8) for g in by_parts if i < len(g)][:8]   # 2, 3 and 4 parts taking turns
    for k, p in enumerate(mixed):
        it = i_count("%s-sb3-%02d" % (pre, k + 1), 3, l3, p)
        w = word(p, l3)
        it.update(sub_skill="phonics", competency="RL1PWS-II-5", prompt=t("count_read", l3, w), tts_text=t("count_read", l3, w))
        out.append(it)
    # Level 2: Letter Jumble, spell the pictured word (vocabulary): 3-letter words first, then 4 and 5.
    jw = jumble_words(l2, 3, 3)[:4] + jumble_words(l2, 4, 4)[:3] + jumble_words(l2, 5, 6)[:3]   # easy to hard
    for k, p in enumerate(jw):
        out.append(i_jumble("%s-lj2-%02d" % (pre, k + 1), 2, l2, p))
    out += more_for_thin_lessons(track, lang, pre, anchors, movers)
    # Level 5: Read It, Make It Happen (reading fluency) with its own random stream.
    mk = random.Random("%s-make5" % track)
    l5m = lang[5]
    for k in range(8):
        a = anchors[(k + 3) % len(anchors)]
        spots = ANCHORS[a][:]
        mk.shuffle(spots)
        out.append(i_make("%s-rm5-%02d" % (pre, k + 1), 5, l5m, movers[(k + 2) % len(movers)], a, spots[:3], mk))
    return out


# --- Practice: 10 levels per game ---------------------------------------------------------

def n_choices(level):
    return 2 if level <= 3 else (3 if level <= 6 else 4)


def spread(lst, level, per):
    """`per` items for a level, walking through the list so each level gets its own."""
    if not lst:
        return []
    start = (level - 1) * per
    return [lst[(start + i) % len(lst)] for i in range(per)]


def practice(track, rng):
    games = {}
    passages = {}
    lang_of = lambda g: "en" if track == "english" else TRACK_LANG["bridge"][GAME_WORLD.get(g, GONE_WORLD.get(g))]
    for g in PRACTICE_ORDER:
        lang = lang_of(g)
        levels = []
        for n in range(1, 11):
            pre = "pr-%s-%s-%02d" % (track[0], g, n)
            items = []
            nc = n_choices(n)
            ws = pics_of(lang)
            if g == "feed_buddy":
                for k, p in enumerate(spread(ws, n, 5)):   # the old questions, only to keep the shared seed the same
                    choose_others(rng, ws, nc - 1, [p]); rng.shuffle([0] * nc)
                own = random.Random("%s-feed-%d" % (track, n))
                food = [p for p in FOOD if p in ws]
                for k, p in enumerate(spread(food, n, 5)):
                    items.append(i_hear_picture("%s-%d" % (pre, k), "vocabulary", n, "RL1VWK-I-2a", lang, "feed", p,
                                                choose_others(own, food, nc - 1, [p]), own))
            elif g == "river_hop":
                own = random.Random("%s-hop-%d" % (track, n))
                for k, p in enumerate(spread(ws[::3], n, 5)):
                    items.append(i_hear_picture("%s-%d" % (pre, k), "vocabulary", n, "RL1VWK-I-2a", lang, "hop", p,
                                                choose_others(own, ws, nc - 1, [p]), own))
            elif g == "hidden_hunt":
                for k, p in enumerate(spread(ws, n, 5)):
                    items.append(i_hear_picture("%s-%d" % (pre, k), "vocabulary", n, "RL1VWK-I-2a", lang, "hunt", p,
                                                choose_others(rng, ws, nc - 1, [p]), rng))
            elif g == "sound_baskets":
                for k, p in enumerate(spread(ws, n, 5)):
                    others = [q for q in ws if word(q, lang)[0] != word(p, lang)[0]]
                    items.append(i_first_sound("%s-%d" % (pre, k), 1, lang, p, choose_others(rng, others, nc - 1, []), rng))
            elif g == "rhyme_pop":
                pairs = rhymes(lang)
                for k, (a, b) in enumerate(spread(pairs, n, 5)):
                    a, b = (a, b) if (n + k) % 2 == 0 else (b, a)
                    ends = lambda q: syl(q, lang)[-1] if q in WORDS and lang != "en" else rhyme_word(q, lang)[-2:]
                    others = [q for q in ws if ends(q) != ends(b) and q not in (a, b)]
                    items.append(i_rhyme("%s-%d" % (pre, k), 1, lang, a, b, choose_others(rng, others, nc - 1, []), rng))
            elif g == "sound_boxes":
                lo, hi = (1, 2) if n <= 3 else ((2, 3) if n <= 6 else (2, 4))
                pool = [p for p in ws if lo <= len(syl(p, lang)) <= hi]
                for k, p in enumerate(spread(pool, n, 5)):
                    items.append(i_count("%s-%d" % (pre, k), 1, lang, p))
            elif g == "fishing":
                for k, p in enumerate(spread(ws, n, 5)):
                    items.append(i_words("%s-%d" % (pre, k), "vocabulary", n, "RL1VWK-I-3", lang, "fish", p,
                                         choose_others(rng, ws, nc - 1, [p]), rng))
            elif g == "word_catch":
                for k, p in enumerate(spread(ws[::-1], n, 5)):
                    items.append(i_words("%s-%d" % (pre, k), "vocabulary", n, "RL1VWK-I-2a", lang, "catch", p,
                                         choose_others(rng, ws, nc - 1, [p]), rng, picture=p))
            elif g == "magic_wand":
                pool = [p for p in ws if 3 <= len(word(p, lang)) <= 7]
                where = "first" if n <= 3 else ("last" if n <= 6 else "middle")
                for k, p in enumerate(spread(pool, n, 5)):
                    items.append(i_missing_letter("%s-%d" % (pre, k), 2, lang, p, where, rng, nc))
            elif g == "spin_words":
                pool = [p for p in ws if len(syl(p, lang)) >= 2 or lang == "en"]
                for k, p in enumerate(spread(pool, n, 5)):
                    items.append(i_spin("%s-%d" % (pre, k), 2, lang, p, rng))
            elif g == "syllable_train":
                want = 2 if n <= 4 else (3 if n <= 7 else 4)
                if lang == "en":   # English has few long words with no part twice
                    want = 2 if n <= 5 else 3
                pool = [p for p in ws if len(syl(p, lang)) == want and unique_parts(p, lang)]
                if len(pool) < 10:   # few long words (English): add the next shorter ones
                    pool += [p for p in ws if len(syl(p, lang)) == want - 1 and unique_parts(p, lang)]
                    pool = pool[:4] + pool[4:][(n * 3) % max(len(pool) - 4, 1):] + pool[4:][:(n * 3) % max(len(pool) - 4, 1)]
                for k, p in enumerate(spread(pool, n, 5)):
                    items.append(i_train("%s-%d" % (pre, k), 2, lang, p))
            elif g == "piko":
                tiles = 1 + (n + 1) // 2 + (1 if n >= 9 else 0)
                for k in range(5):
                    right = PIKO[lang][((n - 1) * 5 + k) % len(PIKO[lang])]
                    items.append(i_piko("%s-%d" % (pre, k), 3, lang, right, choose_others(rng, PIKO[lang], min(tiles, 6) - 1, [right]), rng))
            elif g == "combo_lock":
                pool = [p for p in ws if len(syl(p, lang)) == 2 and unique_parts(p, lang)]
                for k, p in enumerate(spread(pool, n, 4)):
                    items.append(i_lock("%s-%d" % (pre, k), 3, lang, p, rng))
            elif g == "sentence_builder":
                for k, s in enumerate(SENTENCES[lang][(n - 1) * 5:(n - 1) * 5 + 5]):
                    items.append(i_sentence("%s-%d" % (pre, k), 3, lang, s))
            elif g == "word_match":
                for k, pics in enumerate(match_rounds(lang, n, 4, nc, rng)):
                    items.append(i_match("%s-%d" % (pre, k), 3, lang, pics))
            elif g == "jumble":   # 3 letters at levels 1-3, 4 at 4-7, 5 at 8-10; own random stream
                size = 3 if n <= 3 else (4 if n <= 7 else 5)
                pool = jumble_words(lang, size, size) or jumble_words(lang, 3, size)
                for k, p in enumerate(spread(pool, n, 5)):
                    items.append(i_jumble("%s-%d" % (pre, k), 2, lang, p))
            elif g == "what_next":
                pid = "%s-story" % pre
                p, qs = i_next(pid, lang, NEXT_STORIES[lang][n - 1], 3, rng)
                passages[pid] = p
                items.extend(qs)
            elif g == "read_make":
                movers = [m for m in MOVERS if m in PICS]
                anchors = [a for a in ANCHORS if a in PICS]
                for k in range(5):
                    a = anchors[((n - 1) * 5 + k) % len(anchors)]
                    spots = ANCHORS[a][:]
                    rng.shuffle(spots)
                    count = 2 if n <= 3 else 3
                    items.append(i_make("%s-%d" % (pre, k), 4, lang, movers[((n - 1) * 5 + k) % len(movers)], a,
                                        spots[:count], rng))
            elif g == "story_detective":
                cases = [c for c in CASES if c in PICS]
                for k in range(3):
                    c, s, clues = mystery(rng, n)
                    items.append(i_detective("%s-%d" % (pre, k), 4, lang, rng.choice(cases), c, s, clues))
            elif g == "story_shuffle":
                for k, ev in enumerate(SEQUENCES[lang][(n - 1) * 2:(n - 1) * 2 + 2]):
                    items.append(i_shuffle("%s-%d" % (pre, k), 4, lang, ev))
            elif g == "word_search":
                size = 4 if n <= 3 else (5 if n <= 6 else 6)
                pool = [p for p in ws if 3 <= len(word(p, lang)) <= size]
                for k, p in enumerate(spread(pool, n, 3)):
                    items.append(i_search("%s-%d" % (pre, k), 4, lang, word(p, lang), size, rng, picture=p))
                if lang == "en" and track == "english" and n >= 6:
                    w = COMPUTER[(n - 6) % len(COMPUTER)]
                    items.append(i_search("%s-pc" % pre, 4, "en", w, max(6, len(w)), rng))
            elif g == "crossword":
                want = 2 if n <= 6 else 3
                pool = pics_of(lang, lambda p: 3 <= len(word(p, lang)) <= 6)
                made = 0
                tries = 0
                while made < 2 and tries < 400:
                    tries += 1
                    pick = rng.sample(pool, want)
                    it = i_cross("%s-%d" % (pre, made), 4, lang, pick, rng)
                    if it:
                        items.append(it)
                        made += 1
            items = [it for it in items if drawn(it)]
            for it in items:
                it.pop("new", None)
            levels.append(items)
        if g in GAME_WORLD:   # a game that left the game is drawn (same random stream) but not written
            games[g] = levels
        if g == "combo_lock":
            # shortcut: Bingo was removed, but its old questions (made and thrown away) still use the shared seed
            # here, so the games after it keep the same draft questions. Drop it at the next full content review.
            for n in range(1, 11):
                nc = n_choices(n)
                for right in spread(SIGHT[lang], n, 5):
                    choose_others(rng, SIGHT[lang], nc - 1 if n > 1 else 1, [right])
                    rng.shuffle([0] * (nc if n > 1 else 2))
    return {"version": 1, "note": "Practice levels (D-047), generated by tools/content-gen. Draft for teacher review.",
            "games": games, "passages": passages}


# --- Tracks --------------------------------------------------------------------------------

def by_level(items, passages):
    out = {lv: {"items": [], "passages": {}} for lv in range(1, 6)}
    for it in items:
        lv = int(it["level"])
        it["level"] = lv
        out[lv]["items"].append(it)
    for pid, p in passages.items():
        out[int(p["level"])]["passages"][pid] = p
    return out


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write("\n")


def difficulty(it):
    """1 easy, 2 medium, 3 hard, from what research on early reading says makes a task harder:
    - choices: more choices, and a choice that sounds or looks like the answer (variants() makes the easy
      2-choice and hard 4-choice versions of each choice question);
    - sounds: more syllables to hear or put in order; a missing letter at the start is easiest, then the end,
      then the middle;
    - words: longer words to spell, more pairs to match, a bigger letter grid;
    - reading: more words in a sentence, more places to choose from, more story events to put in order.
    Sources and notes: docs/knowledge/07-curriculum-content.md. The lesson picks the difficulty from the
    child's mastery (LessonSession)."""
    t = it.get("task_type")
    n = len(it.get("choices", []) or [])
    by_n = {2: 1, 3: 2}.get(n, 3)
    if "count" in it:   # Sound Boxes: 1-2 syllables easy, 3 medium, 4 hard
        return min(3, max(1, int(it["answer"]) - 1))
    if t == "drag_letter":
        p = it.get("pattern", "")
        p = "".join(p) if isinstance(p, list) else str(p)
        return 1 if p.startswith("_") else (2 if p.endswith("_") else 3)
    if t == "order_tiles":
        k = len(it["tiles"])
        v = it.get("variant")
        if v == "sentence":
            return 1 if k <= 4 else (2 if k <= 6 else 3)
        if v == "sequence":   # 3 events easy, 4 medium, 4 with long sentences (over 6 words each) hard
            words = sum(len(str(x.get("text", x) if isinstance(x, dict) else x).split()) for x in it["tiles"])
            return 1 if k <= 3 else (3 if k >= 5 or words / k > 6 else 2)
        if v == "letters":
            return {3: 1, 4: 2}.get(k, 3)
        return {2: 1, 3: 2}.get(k, 3)   # syllables
    if t == "word_match":
        return {2: 1, 3: 2}.get(len(it["pairs"]), 3)
    if t == "word_search":
        return 1 if len(it["grid"]) <= 4 else (2 if len(it["grid"]) == 5 else 3)
    if t == "crossword":   # two short words easy, two longer medium, three hard
        words = [str(w.get("word", "")) for w in it.get("words", [])]
        return 3 if len(words) >= 3 else (1 if max(map(len, words or [""])) <= 4 else 2)
    if t == "combo_lock":   # open syllables (ma, sa) easy, a closed one (pus, tur) medium, 3+ parts hard
        parts = str(it["answer"]).split("|")
        return 3 if len(parts) >= 3 else (1 if all(p[-1:] in "aeiou" for p in parts) else 2)
    if t == "spin_words":   # more choices on the wheel, and a two-letter start (fr, sh), is harder
        return min(3, by_n + (1 if len(str(it["answer"])) >= 2 and it.get("language", "").startswith("en") else 0))
    if t == "tap_choice" and n and all("spot" in c for c in it["choices"]):
        # Read It: 2 places easy; 3 places medium, hard when the answer is "beside" (children learn in, on and
        # under before beside, behind and in front of)
        return 1 if n <= 2 else (3 if str(it["answer"]) == "beside" else 2)
    return by_n   # choice questions and story questions


def _choice_word(c, lang):
    """What a choice says: its word, its label, or the word for its picture."""
    if c.get("say"):
        return str(c["say"]).lower()
    if c.get("label"):
        return str(c["label"]).lower()
    return word(str(c.get("id")), lang) if str(c.get("id")) in WORDS else str(c.get("id")).lower()


def _alike(a, b):
    """How much word b sounds or looks like word a: same first letter 3, a look-alike first letter (b/d,
    m/n) 2, same ending 1, else 0. Children find sound-alike choices harder to turn down."""
    if not a or not b:
        return 0
    if a[0] == b[0]:
        return 3
    if LOOKALIKE.get(a[0]) == b[0]:
        return 2
    return 1 if a[-2:] == b[-2:] else 0


def variants(items, passages_by_id=None):
    """Each choice question gets an easy and a hard version beside it (same question, "base" = its id):
    easy keeps only the choice least like the answer (2 choices), hard adds one that sounds or looks like the
    answer (4 choices). A lesson asks one version of a question (LessonSession), the one that fits the child.
    A new choice is never also right: not the same first sound in a first-sound question, not a rhyme in a
    rhyme question."""
    out = []
    by_passage = {}
    for it in items:
        if "passage" in it:
            by_passage.setdefault(it["passage"], []).append(it)
    for it in items:
        ch = it.get("choices") or []
        if it.get("recovery") or it.get("task_type") != "tap_choice" or len(ch) != 3 or "count" in it \
                or any("spot" in c or "repeat" in c for c in ch):
            continue
        lang = fit_game.lang_of(it)
        right = next((c for c in ch if str(c["id"]) == str(it["answer"])), None)
        if right is None:
            continue
        ans = _choice_word(right, lang)
        wrong = [c for c in ch if c is not right]
        it["base"] = it["id"]
        # easy: keep the wrong choice least like the answer
        keep = min(wrong, key=lambda c: (_alike(ans, _choice_word(c, lang)), str(c["id"])))
        easy = copy.deepcopy(it)
        easy.update(id=it["id"] + "-e", choices=[c for c in ch if c is right or c is keep])
        out.append(easy)
        # hard: add a choice like the answer, from the same kind of choices
        sound = (it.get("audio") or {}).get("kind") == "sound"
        rhyme = it.get("competency") == "RL1PA-I-3"
        letters = all(len(str(c.get("label", c["id"]))) == 1 for c in ch)
        have = {str(c["id"]) for c in ch}
        if "passage" in it:   # a choice from another question on the same story is the hardest lure
            pool = [c for q in by_passage.get(it["passage"], []) if q is not it for c in q.get("choices", [])
                    if str(c["id"]) not in have and _choice_word(c, lang) != ans]
        elif letters:
            pool = [{"id": x, "label": x} for x in "abcdefghiklmnopqrstuwyz" if x not in have]
        elif all("picture" in c for c in ch):
            food = it.get("variant") == "feed_buddy"
            names = [p for p in (FOOD if food else pics_of(lang)) if p in PICS and p not in have]
            pool = [dict({"id": p, "picture": p, "say": word(p, lang)}, **({"label": word(p, lang)} if "label" in wrong[0] else {}))
                    for p in names]
        else:
            pool = [{"id": p, "label": word(p, lang)} for p in pics_of(lang) if p not in have]
        ok = []
        for c in pool:
            w = _choice_word(c, lang)
            if not w or w == ans:
                continue
            if sound and w[:1] == str(it["audio"]["value"])[:1]:
                continue   # would also start with the sound
            if rhyme and w[-2:] == ans[-2:]:
                continue   # would also rhyme
            ok.append(c)
        if not ok:
            continue
        foil = max(ok, key=lambda c: (_alike(ans, _choice_word(c, lang)), -len(str(c["id"])), str(c["id"])))
        hard = copy.deepcopy(it)
        hard_ch = ch + [foil]
        random.Random(it["id"]).shuffle(hard_ch)
        hard.update(id=it["id"] + "-h", choices=hard_ch)
        out.append(hard)
    return items + out


def unique_tiles(it):
    """Tiles that repeat (ba-na-na, "the ... the") get their own ids ("na", "na#2") with the same text, so the
    game keeps a button for each; the answer uses the ids in order. The game lets look-alike tiles swap."""
    if it.get("task_type") != "order_tiles":
        return
    keys = [t["id"] if isinstance(t, dict) else str(t) for t in it["tiles"]]
    if len(set(keys)) == len(keys):
        return
    seen = {}
    tiles = []
    for t in it["tiles"]:
        tile = dict(t) if isinstance(t, dict) else {"id": str(t), "text": str(t)}
        tile.setdefault("text", tile["id"])
        k = tile["id"]
        seen[k] = seen.get(k, 0) + 1
        if seen[k] > 1:
            tile["id"] = "%s#%d" % (k, seen[k])
        tiles.append(tile)
    used = {}
    answer = []
    for k in str(it["answer"]).split("|"):   # the n-th time a key comes in the answer is its n-th tile
        used[k] = used.get(k, 0) + 1
        answer.append(k if used[k] == 1 else "%s#%d" % (k, used[k]))
    it["tiles"] = tiles
    it["answer"] = "|".join(answer)


def build_track(track, rng):
    if track == "bridge":
        v2 = json.load(open(os.path.join(REPO, "docs", "review", "content-draft-v2.json"), encoding="utf-8"))
        items = copy.deepcopy(v2["levels"]["items"])
        passages = copy.deepcopy(v2["levels"]["passages"])
        tests = {k: copy.deepcopy(v2[k + "test"]) for k in ("pre", "post")}
    else:
        items, passages, tests = english.track()
    items = [it for it in items + lesson_extras(track, rng) if drawn(it)]
    for it in items:
        it.pop("new", None)
        # Words, hints and explanations the game needs; the pilot's English items keep the game's own hints.
        if fit_game.lang_of(it) == "bis" or "tier" in it:
            fit_game.fit(it)
        unique_tiles(it)
    items = variants(items)
    for it in items:
        it["difficulty"] = 1 if it.get("recovery") else difficulty(it)   # the rescue keeps to easy ones
    for data in tests.values():
        for it in data["items"]:
            for tl in it.get("tiles", []):
                if isinstance(tl, dict) and "text" not in tl:
                    tl["text"] = tl.get("say", tl["id"])
            unique_tiles(it)
    levels = by_level(items, passages)
    root = os.path.join(GAME, "content", track)
    for lv, data in levels.items():
        write(os.path.join(root, "levels_%d.json" % lv), {"version": 2, "track": track, "level": lv,
              "note": "Lesson items for level %d, %s track (D-048). Draft for teacher review." % (lv, track),
              "passages": data["passages"], "items": data["items"]})
    for k, data in tests.items():
        data = dict(data)
        data.setdefault("version", 1)
        data["kind"] = k
        write(os.path.join(root, "%stest.json" % k), data)
    prac = practice(track, rng)
    write(os.path.join(root, "practice.json"), prac)
    write(os.path.join(root, "story.json"), story.build(track))
    return levels, tests, prac


def voice_lines(track, levels, tests, prac):
    lines = {}

    def add(text, lang, where):
        text = str(text).strip()
        if text:
            lines.setdefault((lang[:3].rstrip("-"), text), set()).add(where)

    def from_item(it, where):
        lang = it.get("language", "en")
        add(it.get("tts_text", it.get("prompt", "")), lang, where)
        a = it.get("audio", {})
        if a:
            add(a.get("value", ""), lang, where + " (speaker card)")
        for c in it.get("choices", []):
            if c.get("say"):
                add(c["say"], lang, where + " (answer)")
        for cl in it.get("clues", []):
            add(cl, lang, where + " (clue)")

    for lv, data in levels.items():
        for it in data["items"]:
            from_item(it, "lesson level %d" % lv)
        for p in data["passages"].values():
            add(p["text"], p["language"], "story " + p["title"])
    for k, data in tests.items():
        for it in data["items"]:
            from_item(it, k + "-test")
        for p in data.get("passages", {}).values():
            add(p["text"], p["language"], k + "-test story")
    for g, lvls in prac["games"].items():
        for n, items in enumerate(lvls):
            for it in items:
                from_item(it, "practice %s %d" % (g, n + 1))
    for p in prac["passages"].values():
        add(p["text"], p["language"], "practice story")
    for page in story.pages(story.build(track)):
        add(page["text"], page["lang"], "adventure story")
    return [{"track": track, "lang": lang, "text": text, "where": sorted(w)} for (lang, text), w in sorted(lines.items())]


def main():
    rng = random.Random(47)
    all_lines = []
    for track in ("bridge", "english"):
        levels, tests, prac = build_track(track, rng)
        counts = {lv: len(d["items"]) for lv, d in levels.items()}
        pcount = sum(len(lv) for g in prac["games"].values() for lv in g)
        print("%s: lesson items %s, practice items %d" % (track, counts, pcount))
        all_lines += voice_lines(track, levels, tests, prac)
    write(os.path.join(REPO, "docs", "voice", "needed-lines.json"),
          {"note": "Lines with no recorded clip yet (D-047, D-049). Record with the voice lab; the game plays a clip once it's in assets/voice.",
           "lines": all_lines})
    print("voice lines:", len(all_lines))
    if missing:
        print("left out for pictures not drawn yet:", dict(sorted(missing.items(), key=lambda x: -x[1])))


if __name__ == "__main__":
    main()
