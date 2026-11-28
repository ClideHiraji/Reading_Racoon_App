"""The way-home story "Pauli na ta!" as storybook pages (D-049). Draft lines from the story pack
(docs/review/adventure-story-design.pdf); a teacher must check them.

A page: {scene, weather, pictures, who, text, lang}. `who` is buddy | nanay | guardian (who talks);
`weather` is "" | clouds | storm | morning | night. "{buddy}" becomes the buddy's name in the game.
"""

GUARDIANS = [
    {"world": 1, "name": "Kidlap", "picture": "firefly", "charm": "firefly", "color": "6aab4c"},
    {"world": 2, "name": "Silip", "picture": "tarsier", "charm": "star_purple", "color": "8e6aa0"},
    {"world": 3, "name": "Baw", "picture": "carabao", "charm": "parol", "color": "e9801f"},
    {"world": 4, "name": "Pawi", "picture": "turtle", "charm": "shell", "color": "4a7ea6"},
    {"world": 5, "name": "Haribon", "picture": "eagle", "charm": "feather", "color": "cc8a00"},
]
SCENES = {1: "river", 2: "grove", 3: "village", 4: "bay", 5: "mountain"}

# (finish line, skip line, charm line) per guardian, per language.
LINES = {
    "bis": {
        1: ("Kidlap-kidlap! Nadungog nimo ang tanang tingog sa suba! Ania ang akong suga para nimo!",
            "Kidlap-kidlap! Kabalo na ka sa mga tingog! Kupot sa akong suga, dad-on tika sa sunod nga dapit!",
            "Nakuha nimo ang suga ni Kidlap!"),
        2: ("Silip-silip! Nabasa nimo ang mga letra sa kamanggahan! Ania ang akong bitoon para nimo.",
            "Silip-silip! Kabalo na ka sa mga letra! Kupot sa ako, molukso ta!",
            "Nakuha nimo ang bitoon ni Silip!"),
    },
    "fil": {
        3: ("Mooo-ha! Nabuo mo ang lahat ng pantig sa aming baryo! Dalhin mo ang aking parol.",
            "Mooo-ha! Alam mo na ang mga pantig! Sakay ka sa likod ko!",
            "Nakuha mo ang parol ni Baw!"),
        4: ("Plup-plup! Naintindihan mo ang mga kuwento ng look! Sakay ka sa aking likod.",
            "Plup-plup! Magaling kang umunawa! Lalangoy tayo papunta sa bundok!",
            "Nakuha mo ang kuwintas na kabibe ni Pawi!"),
    },
    "en": {
        1: ("Kidlap-kidlap! You heard every sound of the river! Here's my light for you!",
            "Kidlap-kidlap! You already know the sounds! Hold my light, I'll take you to the next place!",
            "You got Kidlap's firefly light!"),
        2: ("Silip-silip! You read the letters of the mango grove! Here's my star for you.",
            "Silip-silip! You already know the letters! Hold on to me, we're jumping!",
            "You got Silip's purple star!"),
        3: ("Mooo-ha! You built every syllable in our village! Take my lantern.",
            "Mooo-ha! You already know syllables! Ride on my back!",
            "You got Baw's lantern!"),
        4: ("Plup-plup! You understood the stories of the bay! Climb on my back.",
            "Plup-plup! You understand so well! We'll swim to the mountain!",
            "You got Pawi's shell necklace!"),
        5: ("Whoosh! You read like the wind! Climb on, I'll fly you home!",
            "Whoosh! You already read so well! Let's fly home!",
            "You got Haribon's golden feather!"),
    },
}

OPENING = {
    "bis": ["Ako si {buddy}! Ganahan kaayo ko sa among balay.",
            "{buddy}, sulod na! Moabot ang ulan!",
            "Waaah! Nanay!",
            "Asa man ko? Layo na kaayo ang among balay...",
            "Kidlap-kidlap! Ayaw kabalaka. Tabangan ta ka makapauli!",
            "Tabangi ko, ha? Pauli na ta!"],
    "en": ["I'm {buddy}! I love our house.",
           "{buddy}, come inside! The rain is coming!",
           "Waaah! Nanay!",
           "Where am I? Home is so far away...",
           "Kidlap-kidlap! Don't worry. I'll help you get home!",
           "Will you help me? Let's go home!"],
}
HOMECOMING = {
    "bis": ["Ania na ta! Si Nanay!", "{buddy}! Nakauli na ka!", "Salamat sa imong tabang! Nakauli na ko!"],
    "en": ["We're here! There's Nanay!", "{buddy}! You're home!", "Thank you for your help! I'm home!"],
}


def page(scene, text, lang, who="buddy", pictures=(), weather=""):
    return {"scene": scene, "weather": weather, "pictures": list(pictures), "who": who, "text": text, "lang": lang}


def _lang(track, world):
    if track == "english":
        return "en"
    return {1: "bis", 2: "bis", 3: "fil", 4: "fil", 5: "en"}[world]


def build(track):
    first = "en" if track == "english" else "bis"
    o = OPENING[first]
    opening = [
        page("home", o[0], first, "buddy", ["hut", "boat"]),
        page("home", o[1], first, "nanay", ["nanay", "hut"], "clouds"),
        page("river", o[2], first, "buddy", ["boat"], "storm"),
        page("river", o[3], first, "buddy", ["boat"], "morning"),
        page("river", o[4], first, "guardian", ["firefly"]),
        page("mountain", o[5], first, "buddy", ["hut"]),
    ]
    guardians = []
    for g in GUARDIANS:
        lang = _lang(track, g["world"])
        finish, skip, charm = LINES[lang][g["world"]]
        scene = SCENES[g["world"]]
        charm_page = page(scene, charm, lang, "buddy", [g["charm"]])
        guardians.append(dict(g, finish=[page(scene, finish, lang, "guardian", [g["picture"]]), charm_page],
                              skip=[page(scene, skip, lang, "guardian", [g["picture"]]), charm_page]))
    h = HOMECOMING[first]
    homecoming = [
        page("home", h[0], first, "buddy", ["eagle", "hut"]),
        page("home", h[1], first, "nanay", ["nanay"]),
        page("home", h[2], first, "buddy", ["firefly", "star_purple", "parol", "shell", "feather"]),
    ]
    return {"version": 1, "track": track,
            "note": "The way-home story (D-049). Draft lines for teacher review.",
            "opening": opening, "guardians": guardians, "homecoming": homecoming}


def pages(story):
    out = list(story["opening"]) + list(story["homecoming"])
    for g in story["guardians"]:
        out += g["finish"] + g["skip"][:1]
    return out
