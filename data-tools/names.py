# Équivalences de noms propres, pour la « recherche par mots » de l'écran Comparer.
#
# Quand l'utilisateur compare une sélection, l'app repère ces noms dans le texte
# (français, anglais ou latin), puis cherche leur forme anglaise dans le Coran
# (traduction Pickthall, colonne "qen") et dans la Torah (JPS 1917, colonne "en").
#
# Chaque forme est un DÉBUT DE MOT, comparé sans tenir compte des accents mais
# avec la majuscule initiale (pour ne pas confondre « Lot » et « un lot »).
# Les formes latines sont des radicaux, car les noms se déclinent (Moyses, Moysi…).

NAMES = {
    #  clé           français                  anglais (WEB / JPS)          latin (Vulgate)          Coran anglais (Pickthall)
    "adam":       (["Adam"],                  ["Adam"],                    ["Adam"],                ["Adam"]),
    "noah":       (["Noé"],                   ["Noah"],                    ["Noe"],                 ["Noah"]),
    "abraham":    (["Abraham", "Abram"],      ["Abraham", "Abram"],        ["Abraham", "Abram"],    ["Abraham"]),
    "lot":        (["Lot"],                   ["Lot"],                     ["Lot"],                 ["Lot"]),
    "isaac":      (["Isaac"],                 ["Isaac"],                   ["Isaac"],               ["Isaac"]),
    "ishmael":    (["Ismaël"],                ["Ishmael"],                 ["Ismael"],              ["Ishmael"]),
    "jacob":      (["Jacob"],                 ["Jacob"],                   ["Iacob"],               ["Jacob"]),
    "joseph":     (["Joseph"],                ["Joseph"],                  ["Ioseph"],              ["Joseph"]),
    "pharaoh":    (["Pharaon"],               ["Pharaoh"],                 ["Pharao"],              ["Pharaoh"]),
    "moses":      (["Moïse"],                 ["Moses"],                   ["Moys"],                ["Moses"]),
    "aaron":      (["Aaron"],                 ["Aaron"],                   ["Aaron"],               ["Aaron"]),
    "korah":      (["Coré"],                  ["Korah"],                   ["Core"],                ["Korah"]),
    "sinai":      (["Sinaï"],                 ["Sinai"],                   ["Sina"],                ["Sinai"]),
    "egypt":      (["Égypte", "Égyptien"],    ["Egypt"],                   ["Aegypt"],              ["Egypt"]),
    "saul":       (["Saül"],                  ["Saul"],                    ["Saul"],                ["Saul"]),
    "goliath":    (["Goliath"],               ["Goliath"],                 ["Goliath"],             ["Goliath"]),
    "david":      (["David"],                 ["David"],                   ["David"],               ["David"]),
    "solomon":    (["Salomon"],               ["Solomon"],                 ["Salomon"],             ["Solomon"]),
    "sheba":      (["Séba"],                  ["Sheba"],                   ["Saba"],                ["Sheba"]),
    "elijah":     (["Élie"],                  ["Elijah"],                  ["Elia"],                ["Elias"]),
    "jonah":      (["Jonas"],                 ["Jonah"],                   ["Iona"],                ["Jonah"]),
    "job":        (["Job"],                   ["Job"],                     ["Iob"],                 ["Job"]),
    "zechariah":  (["Zacharie"],              ["Zacharias", "Zechariah"],  ["Zachari"],             ["Zachariah"]),
    "john":       (["Jean"],                  ["John"],                    ["Ioann"],               ["John"]),
    "mary":       (["Marie"],                 ["Mary"],                    ["Mari"],                ["Mary"]),
    "jesus":      (["Jésus"],                 ["Jesus"],                   ["Iesu"],                ["Jesus"]),
    "gabriel":    (["Gabriel"],               ["Gabriel"],                 ["Gabriel"],             ["Gabriel"]),
    "satan":      (["Satan"],                 ["Satan"],                   ["Satan"],               ["Satan"]),
}

NAME_LANGS = ("fr", "en", "la", "qen")
