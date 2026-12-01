"""Makes draft items fit the game as it is today (D-047): words where the v2 draft has only
pictures, and a hint and an explanation in the item's own language where it has none.

- A picture answer with no word gets "say": its name in the item's language (balloons, fish
  and the answer sheet show it until the word clips are recorded).
- A story tile with only a picture and "say" gets "text" = say (story tiles show words today).
- No "hint" or "explain": one is made from the item's kind, never a bare "the answer is".
"""
from words import WORDS

LANG_I = {"en": 0, "fil": 1, "bis": 2}

H = {
    "rhyme_h": {"en": "Say %s slowly. Listen to the end of the word.", "fil": "Sabihin nang dahan-dahan ang %s. Pakinggan ang dulo.",
                "bis": "Isulti hinay-hinay ang %s. Paminawa ang katapusan."},
    "rhyme_e": {"en": "%s and %s end the same way.", "fil": "Magkatugma ang %s at %s.", "bis": "Magkatugma ang %s ug %s."},
    "sound_h": {"en": "Make the sound with me: %s. Which letter makes it?", "fil": "Gawin ang tunog: %s. Anong titik ito?",
                "bis": "Himoa ang tingog: %s. Unsang letra kini?"},
    "sound_e": {"en": "The letter %s says %s.", "fil": "Ang titik na %s ang may tunog na %s.",
                "bis": "Ang letra nga %s mao ang tingog nga %s."},
    "start_e": {"en": "%s starts with %s.", "fil": "Nagsisimula ang %s sa %s.", "bis": "Nagsugod ang %s sa %s."},
    "parts_h": {"en": "Say %s slowly. Which syllable comes first?", "fil": "Sabihin nang dahan-dahan ang %s. Aling pantig ang nauuna?",
                "bis": "Isulti hinay-hinay ang %s. Unsang pantig ang una?"},
    "parts_e": {"en": "%s is %s.", "fil": "Ang %s ay %s.", "bis": "Ang %s mao ang %s."},
    "look_h": {"en": "Look closely at each picture.", "fil": "Tingnang mabuti ang bawat larawan.",
               "bis": "Tan-awa pag-ayo ang matag hulagway."},
    "this_e": {"en": "This is %s.", "fil": "Ito ang %s.", "bis": "Kini ang %s."},
    "read_h": {"en": "Listen again, then read each word.", "fil": "Makinig muli, saka basahin ang bawat salita.",
               "bis": "Paminaw pag-usab, unya basaha ang matag pulong."},
    "heard_e": {"en": "The word you heard is %s.", "fil": "Ang salitang narinig mo ay %s.",
                "bis": "Ang pulong nga imong nadungog mao ang %s."},
    "story_h": {"en": "Read the story again. Look for the answer.", "fil": "Basahin muli ang kuwento. Hanapin ang sagot.",
                "bis": "Basaha pag-usab ang sugilanon. Pangitaa ang tubag."},
    "story_e": {"en": "The story tells us: %s.", "fil": "Sinasabi ng kuwento: %s.", "bis": "Giingon sa sugilanon: %s."},
    "order_h": {"en": "What happened first? Start there.", "fil": "Ano ang unang nangyari? Doon magsimula.",
                "bis": "Unsa ang una nga nahitabo? Didto sugod."},
    "order_e": {"en": "First: %s", "fil": "Una: %s", "bis": "Una: %s"},
    "sent_h": {"en": "A sentence starts with a capital letter and ends with a period.",
               "fil": "Nagsisimula ang pangungusap sa malaking titik at nagtatapos sa tuldok.",
               "bis": "Ang sentence magsugod sa dakong letra ug matapos sa tuldok."},
    "sent_e": {"en": "The sentence is: %s", "fil": "Ang tamang ayos: %s", "bis": "Ang sakto nga hanay: %s"},
    "spin_e": {"en": "%s and %s make %s.", "fil": "Ang %s at %s ay %s.", "bis": "Ang %s ug %s mahimong %s."},
    "word_e": {"en": "The word is %s.", "fil": "Ang salita ay %s.", "bis": "Ang pulong mao ang %s."},
    "cloze_h": {"en": "Read the sentence again. Which word makes sense?", "fil": "Basahin muli ang pangungusap. Aling salita ang bagay?",
                "bis": "Basaha pag-usab ang sentence. Unsang pulong ang haum?"},
    "cloze_e": {"en": "The whole sentence: %s", "fil": "Ang buo: %s", "bis": "Ang tibuok: %s"},
    "count_h": {"en": "Say it slowly and clap for each syllable.", "fil": "Sabihin nang dahan-dahan at pumalakpak sa bawat pantig.",
                "bis": "Isulti hinay-hinay ug pakpak sa matag pantig."},
}


# Story tiles whose v2 stand-in picture doesn't show the event: a better picture, or none.
TILE_PICTURES = {
    "Masaya si Lito!": None, "Ibinigay ni Ben ang itlog kay Lola.": None, "Masaya si Lea pag-uwi.": None,
    "Bumuhos ang malakas na ulan.": "umbrella", "Mia freed the boat with a stick.": None,
    "The boat got stuck between stones.": None,
}
# Answers about time can't be pictured well: they stay words only.
WORDS_ONLY = {"lc3-08"}


def lang_of(it):
    s = str(it.get("language", "en"))
    return "fil" if s.startswith("fil") else ("bis" if s.startswith("bis") else "en")


def name(pic, lang):
    if pic in WORDS:
        return WORDS[pic][LANG_I[lang]].replace("-", "")
    return pic


def t(key, lang, *a):
    s = H[key][lang]
    return s % a if a else s


def up(s, lang):
    """English lines start with the word; Filipino and Bisaya ones start with "Ang", so no capital."""
    return s[:1].upper() + s[1:] if lang == "en" else s


def answer_words(it, lang):
    for c in it.get("choices", []):
        if str(c.get("id")) == str(it.get("answer")):
            return str(c.get("label") or c.get("say") or name(c.get("picture", c["id"]), lang))
    return str(it.get("answer", ""))


def fit(it):
    lang = lang_of(it)
    for c in it.get("choices", []):
        if c.get("picture") and not c.get("label") and not c.get("say"):
            c["say"] = name(c["picture"], lang)
    for tl in it.get("tiles", []):
        if isinstance(tl, dict) and "text" not in tl:
            tl["text"] = tl.get("say", tl.get("id", ""))
        if isinstance(tl, dict) and tl.get("text") in TILE_PICTURES:
            tl.pop("picture", None)
            if TILE_PICTURES[tl["text"]]:
                tl["picture"] = TILE_PICTURES[tl["text"]]
    choices = it.get("choices", [])
    if it.get("id") in WORDS_ONLY:
        for c in choices:
            c.pop("picture", None)
            c.pop("repeat", None)
    elif any(c.get("picture") for c in choices):
        # One answer lost its picture while it wasn't drawn yet: find it by its word.
        for c in choices:
            if not c.get("picture"):
                word = str(c.get("label") or c.get("say") or "").lower()
                pic = next((k for k, v in WORDS.items() if v[LANG_I[lang]].replace("-", "") == word), None)
                if pic:
                    c["picture"] = pic
    sentence = str(it.get("sentence", ""))
    if "___" in sentence and "titik" in str(it.get("prompt", "")):
        # The v2 draft gave 9 missing-word items a "which letter" prompt by mistake.
        it["prompt"] = "Ano ang kulang?"
        it["tts_text"] = sentence.replace("___", "ano").rstrip(".") + "? Piliin ang tamang salita."
    if it.get("hint") and it.get("explain"):
        return it
    task = it.get("task_type")
    variant = it.get("variant", "")
    prompt = str(it.get("prompt", "")).lower()
    audio = it.get("audio") or {}
    target = str(audio.get("value") or it.get("word") or it.get("picture_name") or name(it.get("picture", ""), lang))
    ans = answer_words(it, lang)
    if task == "order_tiles" and variant == "sequence":
        first = it["tiles"][0]
        for tl in it["tiles"]:
            if str(tl.get("id")) == str(it["answer"]).split("|")[0]:
                first = tl
        h, e = t("order_h", lang), t("order_e", lang, first.get("text", ""))
    elif task == "order_tiles" and variant == "syllables":
        parts = [str(x) for x in it["tiles"]]
        word = "".join(str(it["answer"]).split("|"))
        h, e = t("parts_h", lang, word), t("parts_e", lang, word, "-".join(str(it["answer"]).split("|")))
    elif task == "order_tiles":
        sentence = " ".join(str(it["answer"]).split("|"))
        h, e = t("sent_h", lang), t("sent_e", lang, sentence)
    elif task == "spin_words":
        word = str(it["answer"]) + str(it.get("rime", ""))
        onset = answer_words(it, lang)
        h, e = t("parts_h", lang, word), t("spin_e", lang, onset, it.get("rime", ""), word)
    elif task == "drag_letter":
        word = str(it.get("word_after") or str(it["pattern"]).replace("_", str(it["answer"])))
        h, e = t("parts_h", lang, word), t("word_e", lang, word)
    elif "___" in sentence:
        whole = sentence.replace("___", ans)
        h, e = t("cloze_h", lang), t("cloze_e", lang, whole)
    elif task == "combo_lock":
        word = "".join(str(it["answer"]).split("|"))
        h, e = t("parts_h", lang, word), t("parts_e", lang, word, "-".join(str(it["answer"]).split("|")))
    elif it.get("count"):
        h, e = t("count_h", lang), t("parts_e", lang, target, str(it["answer"]))
    elif "katugma" in prompt or "rhyme" in prompt:
        h, e = t("rhyme_h", lang, target), t("rhyme_e", lang, up(target, lang), ans)
    elif audio.get("kind") == "sound":
        if all(len(str(c.get("label", ""))) <= 2 and not c.get("picture") for c in it.get("choices", [])):
            h, e = t("sound_h", lang, target), t("sound_e", lang, ans, target)
        else:
            h, e = t("count_h", lang), t("start_e", lang, up(ans, lang), target)
    elif it.get("passage"):
        h, e = t("story_h", lang), t("story_e", lang, ans)
    elif not any(c.get("picture") for c in it.get("choices", [])):
        # Word cards: listen and read, not "look at the pictures".
        heard = audio.get("kind") == "word" or any(w in prompt for w in ("narinig", "nadungog", "hear"))
        h, e = t("read_h", lang), (t("heard_e", lang, ans) if heard else t("this_e", lang, ans))
    else:
        h, e = t("look_h", lang), t("this_e", lang, ans)
    it.setdefault("hint", h)
    if not it.get("hint"):
        it["hint"] = h
    if not it.get("explain"):
        it["explain"] = e
    return it
