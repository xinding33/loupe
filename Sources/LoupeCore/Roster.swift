/// Every playable character's builds, as listed in docs/archetypes.md: each build's archetype,
/// main stats where they differ from the archetype's, and sets. Reviewed characters keep their
/// reviewed role for the build whose archetype it matches.
public enum Roster {
  public static let version = "archetypes-2026-12-16.1"
  static let assignedOn = "2026-11-28"

  public static let characters: [RosterCharacter] = [
    // Reviewed characters: each reviewed role covers the character's build of its archetype.
    RosterCharacter(
      "alhaitham", "Alhaitham", .dendroDamage,
      [Build(.emCrit, sets: ["Gilded Dreams", "Deepwood Memories"])]),
    RosterCharacter(
      "bennett", "Bennett", .pyroDamage,
      [
        Build(
          .hpSupport, nil, "Healing support",
          sets: ["Noblesse Oblige", "Scroll of the Hero of Cinder City", "Instructor", "The Exile"]),
        Build(.atkEMCrit, nil, "Invested support / DPS", sets: ["Noblesse Oblige"]),
      ]),
    RosterCharacter(
      "fischl", "Fischl", .electroDamage,
      [Build(.atkEMCrit, sets: ["Golden Troupe", "Gilded Dreams"])]),
    RosterCharacter(
      "furina", "Furina", .hydroDamage,
      [Build(.hpCrit, sets: ["Golden Troupe", "Tenacity of the Millelith"])]),
    RosterCharacter(
      "itto", "Arataki Itto", .geoDamage, [Build(.defCrit, sets: ["Husk of Opulent Dreams"])]),
    RosterCharacter(
      "kazuha", "Kaedehara Kazuha", .anemoDamage, [Build(.em, sets: ["Viridescent Venerer"])]),
    RosterCharacter(
      "kokomi", "Sangonomiya Kokomi", .hydroDamage,
      [Build(.hpSupport, sets: ["Ocean-Hued Clam", "Tenacity of the Millelith"])]),
    RosterCharacter(
      "kuki-shinobu", "Kuki Shinobu", .electroDamage,
      [Build(.em, sets: ["Flower of Paradise Lost", "Gilded Dreams", "Instructor"])]),
    RosterCharacter(
      "nahida", "Nahida", .dendroDamage,
      [Build(.emCrit, sets: ["Deepwood Memories", "Gilded Dreams", "Instructor"])]),
    RosterCharacter(
      "neuvillette", "Neuvillette", .hydroDamage,
      [Build(.hpCrit, sets: ["Marechaussee Hunter", "Heart of Depth"])]),
    RosterCharacter(
      "raiden-shogun", "Raiden Shogun", .electroDamage,
      [
        Build(.em, nil, "Hyperbloom", sets: ["Flower of Paradise Lost", "Gilded Dreams"]),
        Build(
          .erCrit, nil, "Burst DPS",
          sets: ["Emblem of Severed Fate", "Night of the Sky's Unveiling"]),
      ]),
    RosterCharacter(
      "sucrose", "Sucrose", .anemoDamage,
      [Build(.em, sets: ["Viridescent Venerer", "Deepwood Memories"])]),
    RosterCharacter(
      "xiangling", "Xiangling", .pyroDamage,
      [Build(.atkEMCrit, sets: ["Emblem of Severed Fate", "Crimson Witch of Flames"])]),
    RosterCharacter(
      "xingqiu", "Xingqiu", .hydroDamage,
      [Build(.atkCrit, sets: ["Emblem of Severed Fate", "Noblesse Oblige"])]),
    RosterCharacter(
      "yelan", "Yelan", .hydroDamage,
      [Build(.hpCrit, sets: ["Emblem of Severed Fate", "Nymph's Dream"])]),

    // Anemo
    RosterCharacter(
      "chasca", "Chasca", .atkPercent,
      [Build(.atkCrit, sets: ["Obsidian Codex", "Viridescent Venerer"])]),
    RosterCharacter(
      "ifa", "Ifa", .anemoDamage,
      [
        Build(
          .em, nil, "Swirl driver / healer", circlet: [.elementalMastery, .critRate, .healing],
          sets: ["Viridescent Venerer", "Scroll of the Hero of Cinder City"]),
        Build(.atkCrit, nil, "Anemo DPS", sets: ["Obsidian Codex", "Viridescent Venerer"]),
      ]),
    RosterCharacter(
      "jahoda", "Jahoda", .anemoDamage,
      [
        Build(
          .atkSupport,
          sets: ["Viridescent Venerer", "Silken Moon's Serenade", "Tenacity of the Millelith"])
      ], heals: true),
    RosterCharacter(
      "lan-yan", "Lan Yan", .anemoDamage,
      [
        Build(
          .atkSupport, nil, "Shield support",
          sets: ["Viridescent Venerer", "Scroll of the Hero of Cinder City"]),
        Build(.em, nil, "On-field driver", sets: ["Viridescent Venerer"]),
      ]),
    RosterCharacter(
      "varka", "Varka", .atkPercent,
      [
        Build(
          .atkCrit, goblets: [.atkPercent, .pyroDamage, .cryoDamage],
          sets: [
            "A Day Carved From Rising Winds", "Shimenawa's Reminiscence",
            "Desert Pavilion Chronicle",
          ])
      ]),
    RosterCharacter(
      "yumemizuki-mizuki", "Yumemizuki Mizuki", .anemoDamage,
      [
        Build(
          .emCrit, sands: [.elementalMastery], goblets: [.elementalMastery],
          sets: ["Gilded Dreams", "Scarlet Proof", .two(.em, .em), "Viridescent Venerer"])
      ]),
    RosterCharacter(
      "traveler-anemo", "Traveler (Anemo)", .anemoDamage,
      [Build(.em, sets: ["Viridescent Venerer"])]),
    RosterCharacter(
      "faruzan", "Faruzan", .anemoDamage,
      [
        Build(
          .erSupport, sets: ["Tenacity of the Millelith", "Viridescent Venerer", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "jean", "Jean", .anemoDamage,
      [
        Build(
          .atkSupport,
          sets: ["Viridescent Venerer", "Noblesse Oblige", "Scroll of the Hero of Cinder City"])
      ], heals: true),
    RosterCharacter(
      "lynette", "Lynette", .anemoDamage,
      [
        Build(
          .atkCrit, goblets: [.anemoDamage, .atkPercent],
          sets: ["Viridescent Venerer", "Emblem of Severed Fate"])
      ]),
    RosterCharacter(
      "prune", "Prune", .anemoDamage,
      [
        Build(
          .atkSupport,
          sets: ["Viridescent Venerer", "Celestial Gift", "Scroll of the Hero of Cinder City"])
      ]),
    RosterCharacter(
      "sayu", "Sayu", .anemoDamage,
      [
        Build(
          .em, circlet: [.elementalMastery, .critRate, .healing], sets: ["Viridescent Venerer"])
      ]),
    RosterCharacter(
      "shikanoin-heizou", "Shikanoin Heizou", .anemoDamage,
      [Build(.atkCrit, sets: ["Viridescent Venerer"])]),
    RosterCharacter(
      "venti", "Venti", .anemoDamage,
      [
        Build(.em, nil, "Support", sets: ["Viridescent Venerer"]),
        Build(
          .atkCrit, nil, "On-field DPS", goblets: [.anemoDamage, .atkPercent],
          sets: ["A Day Carved From Rising Winds", "Echoes of an Offering", "Viridescent Venerer"]),
      ]),
    RosterCharacter(
      "vesna", "Vesna", .atkPercent, [Build(.atkCrit, sets: ["Scarlet Proof"])]),
    RosterCharacter(
      "wanderer", "Wanderer", .anemoDamage,
      [
        Build(
          .atkCrit, goblets: [.anemoDamage, .atkPercent],
          sets: ["Desert Pavilion Chronicle", "Shimenawa's Reminiscence", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "xianyun", "Xianyun", .anemoDamage,
      [
        Build(
          .atkSupport,
          sets: ["Viridescent Venerer", "Song of Days Past", "Noblesse Oblige", .two(.atk, .atk)])
      ], heals: true),
    RosterCharacter(
      "xiao", "Xiao", .anemoDamage,
      [
        Build(
          .atkCrit, goblets: [.anemoDamage, .atkPercent],
          sets: ["Vermillion Hereafter", "Marechaussee Hunter"])
      ]),

    // Cryo
    RosterCharacter(
      "citlali", "Citlali", .cryoDamage,
      [
        Build(
          .em,
          sets: [
            "Scroll of the Hero of Cinder City", "Tenacity of the Millelith", "Noblesse Oblige",
            "Instructor",
          ])
      ]),
    RosterCharacter(
      "escoffier", "Escoffier", .cryoDamage,
      [
        Build(
          .atkCrit, goblets: [.cryoDamage, .atkPercent],
          sets: [
            "Golden Troupe", "Scroll of the Hero of Cinder City", "Tenacity of the Millelith",
            "Noblesse Oblige",
          ])
      ]),
    RosterCharacter(
      "lohen", "Lohen", .cryoDamage,
      [
        Build(
          .atkCrit, goblets: [.cryoDamage, .atkPercent],
          sets: [
            "A Day Carved From Rising Winds", "Shimenawa's Reminiscence", "Unfinished Reverie",
            "Marechaussee Hunter",
          ])
      ]),
    RosterCharacter(
      "skirk", "Skirk", .cryoDamage,
      [
        Build(
          .atkCrit, goblets: [.cryoDamage, .atkPercent],
          sets: ["Finale of the Deep Galleries", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "traveler-cryo", "Traveler (Cryo)", .atkPercent,
      [
        Build(
          .atkCrit,
          sets: [
            "Disenchantment in Deep Shadow", "Heart of the Furnace", "Tenacity of the Millelith",
          ])
      ]),
    RosterCharacter(
      "aloy", "Aloy", .cryoDamage, [Build(.atkCrit, sets: ["Noblesse Oblige", "Blizzard Strayer"])]),
    RosterCharacter(
      "anastasya", "Anastasya", .atkPercent,
      [
        Build(
          .atkEMCrit, sands: [.atkPercent], goblets: [.atkPercent],
          sets: [
            "Epochal Advent", "Disenchantment in Deep Shadow", "Heart of the Furnace",
            "Tenacity of the Millelith",
          ])
      ]),
    RosterCharacter(
      "charlotte", "Charlotte", .cryoDamage,
      [
        Build(.atkSupport, sets: ["Noblesse Oblige", .two(.atk, .er), "Tenacity of the Millelith"])
      ], heals: true),
    RosterCharacter(
      "chongyun", "Chongyun", .cryoDamage,
      [Build(.atkCrit, sets: ["Noblesse Oblige", "Blizzard Strayer"])]),
    RosterCharacter(
      "diona", "Diona", .cryoDamage,
      [
        Build(
          .hpSupport,
          sets: [
            "Noblesse Oblige", "Tenacity of the Millelith", "Scroll of the Hero of Cinder City",
            "Heart of the Furnace",
          ])
      ], heals: true),
    RosterCharacter(
      "eula", "Eula", .physicalDamage,
      [Build(.atkCrit, sets: ["Pale Flame", .two(.physical, .physical), .two(.atk, .physical)])]),
    RosterCharacter(
      "freminet", "Freminet", .physicalDamage,
      [
        Build(
          .atkCrit, "physical", "Physical", goblets: [.physicalDamage],
          sets: ["Pale Flame", "Marechaussee Hunter", "Blizzard Strayer"]),
        Build(
          .atkCrit, "cryo", "Cryo", goblets: [.cryoDamage, .atkPercent],
          sets: ["Blizzard Strayer", "Golden Troupe", "Marechaussee Hunter"]),
      ]),
    RosterCharacter(
      "ganyu", "Ganyu", .cryoDamage,
      [
        Build(
          .atkEMCrit, nil, "Melt",
          sets: ["Wanderer's Troupe", "Unfinished Reverie", "Marechaussee Hunter"]),
        Build(
          .atkCrit, nil, "Freeze",
          sets: ["Blizzard Strayer", "Marechaussee Hunter", "Noblesse Oblige"]),
      ]),
    RosterCharacter(
      "kaeya", "Kaeya", .cryoDamage,
      [
        Build(
          .atkCrit,
          sets: [
            "Blizzard Strayer", "Emblem of Severed Fate", "Noblesse Oblige",
            "Scroll of the Hero of Cinder City",
          ])
      ]),
    RosterCharacter(
      "kamisato-ayaka", "Kamisato Ayaka", .cryoDamage,
      [
        Build(
          .atkCrit, goblets: [.cryoDamage, .atkPercent],
          sets: ["Blizzard Strayer", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "layla", "Layla", .cryoDamage, [Build(.hpSupport, sets: ["Tenacity of the Millelith"])]),
    RosterCharacter(
      "mika", "Mika", .cryoDamage,
      [Build(.hpSupport, sets: ["Noblesse Oblige", "Ocean-Hued Clam"])], heals: true),
    RosterCharacter(
      "odette", "Odette", .atkPercent,
      [
        Build(
          .atkCrit,
          sets: [
            "Heart of the Furnace", "Disenchantment in Deep Shadow", "Tenacity of the Millelith",
          ])
      ]),
    RosterCharacter(
      "qiqi", "Qiqi", .cryoDamage,
      [
        Build(
          .atkSupport,
          sets: [
            "Tenacity of the Millelith", "Scroll of the Hero of Cinder City",
            "Heart of the Furnace", "Ocean-Hued Clam",
          ])
      ], heals: true),
    RosterCharacter(
      "rosaria", "Rosaria", .cryoDamage,
      [
        Build(
          .atkCrit,
          sets: [
            "Noblesse Oblige", "Blizzard Strayer", "Emblem of Severed Fate",
            "Scroll of the Hero of Cinder City",
          ])
      ]),
    RosterCharacter(
      "sandrone", "Sandrone", .atkPercent,
      [
        Build(
          .atkEMCrit, sands: [.atkPercent], goblets: [.atkPercent],
          sets: ["Disenchantment in Deep Shadow"])
      ]),
    RosterCharacter(
      "shenhe", "Shenhe", .cryoDamage,
      [
        Build(
          .atkSupport,
          sets: ["Noblesse Oblige", .two(.atk, .atk), "Scroll of the Hero of Cinder City"])
      ]),
    RosterCharacter(
      "wriothesley", "Wriothesley", .atkPercent,
      [
        Build(
          .atkEMCrit, sands: [.atkPercent, .elementalMastery],
          goblets: [.atkPercent, .elementalMastery],
          sets: ["Disenchantment in Deep Shadow", "Marechaussee Hunter"])
      ]),

    // Dendro
    RosterCharacter(
      "kinich", "Kinich", .dendroDamage,
      [
        Build(
          .atkCrit, goblets: [.dendroDamage, .atkPercent],
          sets: ["Obsidian Codex", "Unfinished Reverie"])
      ]),
    RosterCharacter(
      "lauma", "Lauma", .dendroDamage,
      [Build(.em, sets: ["Silken Moon's Serenade", "Deepwood Memories"])]),
    RosterCharacter(
      "nefer", "Nefer", .dendroDamage,
      [
        Build(
          .emCrit, sands: [.elementalMastery], goblets: [.elementalMastery],
          sets: ["Night of the Sky's Unveiling"])
      ]),
    RosterCharacter(
      "traveler-dendro", "Traveler (Dendro)", .dendroDamage,
      [Build(.atkEMCrit, sets: ["Deepwood Memories"])]),
    RosterCharacter(
      "baizhu", "Baizhu", .dendroDamage,
      [
        Build(
          .hpSupport,
          sets: [
            "Deepwood Memories", "Scroll of the Hero of Cinder City", "Noblesse Oblige",
            "Ocean-Hued Clam",
          ])
      ], heals: true),
    RosterCharacter(
      "collei", "Collei", .dendroDamage,
      [
        Build(
          .atkEMCrit,
          sets: ["Deepwood Memories", "Scroll of the Hero of Cinder City", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "emilie", "Emilie", .dendroDamage,
      [Build(.atkCrit, sets: ["Unfinished Reverie", "Deepwood Memories"])]),
    RosterCharacter(
      "kaveh", "Kaveh", .dendroDamage,
      [
        Build(
          .em, circlet: [.elementalMastery, .critRate, .healing],
          sets: ["Flower of Paradise Lost", "Deepwood Memories", "Gilded Dreams"])
      ]),
    RosterCharacter(
      "kirara", "Kirara", .dendroDamage,
      [Build(.hpSupport, sets: [.two(.hp, .hp), "Deepwood Memories", "Tenacity of the Millelith"])]),
    RosterCharacter(
      "tighnari", "Tighnari", .dendroDamage,
      [Build(.atkEMCrit, sets: ["Wanderer's Troupe", "Gilded Dreams", "Deepwood Memories"])]),
    RosterCharacter(
      "yaoyao", "Yaoyao", .dendroDamage,
      [Build(.hpSupport, sets: ["Deepwood Memories", "Tenacity of the Millelith"])], heals: true),

    // Electro
    RosterCharacter(
      "flins", "Flins", .atkPercent,
      [
        Build(
          .atkEMCrit, sands: [.atkPercent, .elementalMastery],
          goblets: [.atkPercent, .elementalMastery],
          sets: ["Night of the Sky's Unveiling", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "iansan", "Iansan", .electroDamage,
      [Build(.atkSupport, sets: ["Scroll of the Hero of Cinder City", "Noblesse Oblige"])],
      heals: true),
    RosterCharacter(
      "ineffa", "Ineffa", .atkPercent,
      [
        Build(
          .atkEMCrit, goblets: [.atkPercent, .elementalMastery],
          sets: [
            "Aubade of Morningstar and Moon", "Silken Moon's Serenade",
            "Night of the Sky's Unveiling",
          ])
      ]),
    RosterCharacter(
      "ororon", "Ororon", .electroDamage,
      [
        Build(
          .atkCrit, goblets: [.electroDamage, .atkPercent],
          sets: ["Scroll of the Hero of Cinder City", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "varesa", "Varesa", .electroDamage,
      [
        Build(
          .atkCrit, goblets: [.electroDamage, .atkPercent],
          sets: ["Long Night's Oath", "Obsidian Codex"])
      ]),
    RosterCharacter(
      "traveler-electro", "Traveler (Electro)", .electroDamage,
      [Build(.erSupport, sets: ["Emblem of Severed Fate", "Noblesse Oblige"])]),
    RosterCharacter(
      "alyosha", "Alyosha", .electroDamage,
      [Build(.atkSupport, sets: ["Noblesse Oblige", "Heart of the Furnace"])], heals: true),
    RosterCharacter(
      "beidou", "Beidou", .electroDamage,
      [
        Build(
          .atkCrit, sets: ["Emblem of Severed Fate", "Noblesse Oblige", "Heart of the Furnace"])
      ]),
    RosterCharacter(
      "clorinde", "Clorinde", .electroDamage,
      [Build(.atkCrit, sets: ["Fragment of Harmonic Whimsy", "Echoes of an Offering"])]),
    RosterCharacter(
      "cyno", "Cyno", .electroDamage,
      [
        Build(
          .atkEMCrit, goblets: [.atkPercent, .elementalMastery],
          sets: ["Disenchantment in Deep Shadow"])
      ]),
    RosterCharacter(
      "danica", "Danica", .atkPercent,
      [
        Build(
          .atkSupport, nil, "Support", sets: ["Tenacity of the Millelith", "Heart of the Furnace"]),
        Build(
          .atkEMCrit, nil, "Main DPS", sands: [.atkPercent], goblets: [.atkPercent],
          sets: ["Disenchantment in Deep Shadow"]),
      ]),
    RosterCharacter(
      "dori", "Dori", .electroDamage,
      [Build(.hpSupport, sets: ["Noblesse Oblige", "Tenacity of the Millelith"])], heals: true),
    RosterCharacter(
      "keqing", "Keqing", .electroDamage,
      [
        Build(
          .atkEMCrit, nil, "Aggravate",
          sets: ["Thundering Fury", "Gilded Dreams", "Thundersoother", .two(.atk, .electro)]),
        Build(
          .atkCrit, nil, "Lunar-Charged / Overload",
          sets: [
            "Thundersoother", "Night of the Sky's Unveiling", "Marechaussee Hunter",
            .two(.atk, .electro),
          ]),
      ]),
    RosterCharacter(
      "kujou-sara", "Kujou Sara", .electroDamage,
      [Build(.erSupport, sets: ["Emblem of Severed Fate", "Noblesse Oblige"])]),
    RosterCharacter(
      "lisa", "Lisa", .electroDamage,
      [
        Build(
          .atkEMCrit, nil, "On-field DPS",
          sets: ["Thundering Fury", "Thundersoother", "Marechaussee Hunter"]),
        Build(
          .atkCrit, nil, "Off-field support",
          sets: ["Emblem of Severed Fate", "Noblesse Oblige", "Scroll of the Hero of Cinder City"]),
      ]),
    RosterCharacter(
      "mitya", "Mitya", .electroDamage,
      [
        Build(
          .emCrit, nil, "On-field", sands: [.elementalMastery], goblets: [.elementalMastery],
          sets: [.two(.em, .em), "Disenchantment in Deep Shadow"]),
        Build(
          .em, nil, "Off-field", circlet: [.elementalMastery],
          sets: ["Gilded Dreams", "Heart of the Furnace", .two(.em, .em)]),
      ]),
    RosterCharacter(
      "razor", "Razor", .physicalDamage,
      [
        Build(
          .atkCrit, nil, "Physical", goblets: [.physicalDamage, .atkPercent],
          sets: ["Pale Flame", "Gladiator's Finale"]),
        Build(
          .atkEMCrit, nil, "Aggravate", goblets: [.electroDamage, .atkPercent],
          sets: ["Thundering Fury"]),
      ]),
    RosterCharacter(
      "sethos", "Sethos", .electroDamage,
      [
        Build(
          .emCrit, sands: [.elementalMastery, .energyRecharge], goblets: [.electroDamage],
          sets: ["Wanderer's Troupe", "Gilded Dreams"])
      ]),
    RosterCharacter(
      "valeriy", "Valeriy", .electroDamage,
      [
        Build(
          .atkSupport,
          sets: [
            "Noblesse Oblige", .two(.atk, .atk), "A Day Carved From Rising Winds", "Instructor",
          ])
      ]),
    RosterCharacter(
      "yae-miko", "Yae Miko", .atkPercent,
      [
        Build(
          .atkEMCrit, "stellar-conduct", "Stellar-Conduct",
          sands: [.atkPercent, .elementalMastery], goblets: [.atkPercent, .elementalMastery],
          sets: ["Disenchantment in Deep Shadow", "Heart of the Furnace"]),
        Build(
          .atkEMCrit, "aggravate", "Aggravate / Lunar-Charged",
          goblets: [.electroDamage, .elementalMastery],
          sets: ["Golden Troupe", "Gilded Dreams", "Night of the Sky's Unveiling"]),
      ]),

    // Geo
    RosterCharacter(
      "illuga", "Illuga", .geoDamage,
      [
        Build(
          .em,
          sets: ["Silken Moon's Serenade", "Scroll of the Hero of Cinder City", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "kachina", "Kachina", .geoDamage,
      [Build(.defCrit, sets: ["Scroll of the Hero of Cinder City"])]),
    RosterCharacter(
      "linnea", "Linnea", .defPercent,
      [
        Build(
          .defCrit, circlet: [.critRate, .critDamage, .defPercent],
          sets: [
            "Aubade of Morningstar and Moon", "Husk of Opulent Dreams", "Silken Moon's Serenade",
          ])
      ]),
    RosterCharacter(
      "xilonen", "Xilonen", .geoDamage,
      [
        Build(
          .defSupport, sets: ["Scroll of the Hero of Cinder City", "Archaic Petra", "Instructor"])
      ], heals: true),
    RosterCharacter(
      "zibai", "Zibai", .defPercent,
      [Build(.defCrit, sets: ["Night of the Sky's Unveiling", "Husk of Opulent Dreams"])]),
    RosterCharacter(
      "traveler-geo", "Traveler (Geo)", .geoDamage,
      [Build(.atkCrit, sets: ["Nighttime Whispers in the Echoing Woods"])]),
    RosterCharacter(
      "albedo", "Albedo", .geoDamage,
      [
        Build(
          .defCrit, goblets: [.geoDamage, .defPercent],
          sets: ["Husk of Opulent Dreams", "Golden Troupe"])
      ]),
    RosterCharacter(
      "chiori", "Chiori", .geoDamage,
      [
        Build(
          .defCrit, goblets: [.geoDamage, .defPercent],
          sets: ["Golden Troupe", "Husk of Opulent Dreams", "Night of the Sky's Unveiling"])
      ]),
    RosterCharacter(
      "gorou", "Gorou", .geoDamage,
      [
        Build(
          .erSupport, goblets: [.defPercent, .geoDamage], circlet: [.critRate],
          sets: ["Scroll of the Hero of Cinder City", "Instructor", "Noblesse Oblige", "The Exile"])
      ]),
    RosterCharacter(
      "navia", "Navia", .geoDamage,
      [
        Build(
          .atkCrit,
          sets: ["Nighttime Whispers in the Echoing Woods", "Golden Troupe", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "ningguang", "Ningguang", .geoDamage,
      [
        Build(
          .atkCrit,
          sets: [
            "Nighttime Whispers in the Echoing Woods", .two(.atk, .geo), "Marechaussee Hunter",
            "Archaic Petra",
          ])
      ]),
    RosterCharacter(
      "noelle", "Noelle", .geoDamage,
      [
        Build(
          .defCrit, goblets: [.geoDamage, .defPercent],
          sets: ["Husk of Opulent Dreams", "Night of the Sky's Unveiling", "Marechaussee Hunter"])
      ]),
    RosterCharacter(
      "yun-jin", "Yun Jin", .geoDamage,
      [
        Build(
          .defSupport,
          sets: [
            "Husk of Opulent Dreams", .two(.def, .er), "Noblesse Oblige",
            "Scroll of the Hero of Cinder City",
          ])
      ]),
    RosterCharacter(
      "zhongli", "Zhongli", .geoDamage,
      [Build(.hpSupport, sets: [.two(.hp, .hp), "Tenacity of the Millelith", "Instructor"])]),

    // Hydro
    RosterCharacter(
      "aino", "Aino", .hydroDamage,
      [
        Build(
          .erSupport, goblets: [.elementalMastery, .hydroDamage],
          circlet: [.critRate, .elementalMastery],
          sets: ["Silken Moon's Serenade", "Instructor", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "columbina", "Columbina", .hydroDamage,
      [
        Build(
          .hpCrit, goblets: [.hpPercent, .hydroDamage],
          sets: [
            "Silken Moon's Serenade", "Aubade of Morningstar and Moon",
            "Night of the Sky's Unveiling",
          ])
      ]),
    RosterCharacter(
      "dahlia", "Dahlia", .hydroDamage,
      [Build(.hpSupport, sets: ["Noblesse Oblige", "Scroll of the Hero of Cinder City"])]),
    RosterCharacter(
      "mualani", "Mualani", .hydroDamage,
      [
        Build(
          .hpEMCrit, goblets: [.hydroDamage, .hpPercent],
          circlet: [.critRate, .critDamage, .hpPercent], sets: ["Obsidian Codex"])
      ]),
    RosterCharacter(
      "traveler-hydro", "Traveler (Hydro)", .hydroDamage,
      [Build(.atkCrit, sets: ["Marechaussee Hunter", "Golden Troupe", "Nymph's Dream"])]),
    RosterCharacter(
      "barbara", "Barbara", .hydroDamage,
      [Build(.hpSupport, sets: ["Maiden Beloved", "Ocean-Hued Clam"])], heals: true),
    RosterCharacter(
      "candace", "Candace", .hydroDamage,
      [
        Build(
          .hpSupport,
          sets: ["Scroll of the Hero of Cinder City", "Noblesse Oblige", "Silken Moon's Serenade"])
      ]),
    RosterCharacter(
      "kamisato-ayato", "Kamisato Ayato", .hydroDamage,
      [
        Build(
          .atkCrit,
          sets: ["Heart of Depth", "Echoes of an Offering", "Gladiator's Finale", "Nymph's Dream"])
      ]),
    RosterCharacter(
      "mona", "Mona", .hydroDamage,
      [Build(.erSupport, sets: ["Celestial Gift", "Noblesse Oblige", "Tenacity of the Millelith"])]),
    RosterCharacter(
      "nilou", "Nilou", .hydroDamage,
      [Build(.hpSupport, sets: [.two(.hp, .hp), "Silken Moon's Serenade", "Instructor"])]),
    RosterCharacter(
      "sigewinne", "Sigewinne", .hydroDamage,
      [Build(.hpSupport, sets: ["Song of Days Past", "Ocean-Hued Clam", .two(.hp, .hp)])],
      heals: true),
    RosterCharacter(
      "tartaglia", "Tartaglia", .hydroDamage,
      [Build(.atkCrit, sets: ["Nymph's Dream", "Heart of Depth", .two(.atk, .hydro)])]),
    RosterCharacter(
      "vodyanitsa", "Vodyanitsa", .hydroDamage,
      [
        Build(
          .hpSupport,
          sets: ["Tenacity of the Millelith", .two(.hp, .hp), "Scroll of the Hero of Cinder City"])
      ], heals: true),

    // Pyro
    RosterCharacter(
      "durin", "Durin", .pyroDamage,
      [
        Build(
          .atkCrit, goblets: [.pyroDamage, .atkPercent],
          sets: [
            "A Day Carved From Rising Winds", "Celestial Gift", "Noblesse Oblige",
            "Emblem of Severed Fate",
          ])
      ]),
    RosterCharacter(
      "mavuika", "Mavuika", .pyroDamage,
      [Build(.atkEMCrit, sets: ["Obsidian Codex", "Scroll of the Hero of Cinder City"])]),
    RosterCharacter(
      "traveler-pyro", "Traveler (Pyro)", .pyroDamage,
      [
        Build(
          .atkCrit,
          sets: [
            "Scroll of the Hero of Cinder City", "Tenacity of the Millelith", "Noblesse Oblige",
          ])
      ]),
    RosterCharacter(
      "amber", "Amber", .pyroDamage,
      [
        Build(
          .atkEMCrit,
          sets: ["Wanderer's Troupe", "Shimenawa's Reminiscence", "Crimson Witch of Flames"])
      ]),
    RosterCharacter(
      "arlecchino", "Arlecchino", .pyroDamage,
      [
        Build(
          .atkEMCrit,
          sets: [
            "Fragment of Harmonic Whimsy", "Gladiator's Finale", "Night of the Sky's Unveiling",
          ])
      ]),
    RosterCharacter(
      "chevreuse", "Chevreuse", .pyroDamage,
      [Build(.hpSupport, sets: ["Noblesse Oblige", "Song of Days Past"])], heals: true),
    RosterCharacter(
      "dehya", "Dehya", .pyroDamage,
      [
        Build(
          .hpSupport,
          sets: [
            "Tenacity of the Millelith", "Scroll of the Hero of Cinder City",
            "Silken Moon's Serenade",
          ])
      ]),
    RosterCharacter(
      "diluc", "Diluc", .pyroDamage,
      [Build(.atkEMCrit, sets: ["Crimson Witch of Flames", "Gilded Dreams"])]),
    RosterCharacter(
      "gaming", "Gaming", .pyroDamage,
      [Build(.atkEMCrit, sets: ["Crimson Witch of Flames", "Long Night's Oath", "Gilded Dreams"])]),
    RosterCharacter(
      "hu-tao", "Hu Tao", .pyroDamage,
      [Build(.hpEMCrit, sets: ["Crimson Witch of Flames", "Shimenawa's Reminiscence"])]),
    RosterCharacter(
      "klee", "Klee", .pyroDamage,
      [
        Build(
          .atkCrit, goblets: [.pyroDamage, .atkPercent],
          sets: ["A Day Carved From Rising Winds", "Lavawalker", "Crimson Witch of Flames"])
      ]),
    RosterCharacter(
      "lyney", "Lyney", .pyroDamage, [Build(.atkCrit, sets: ["Marechaussee Hunter", "Lavawalker"])]),
    RosterCharacter(
      "nicole", "Nicole", .pyroDamage,
      [
        Build(
          .atkSupport,
          sets: ["Celestial Gift", "Scroll of the Hero of Cinder City", "Noblesse Oblige"])
      ]),
    RosterCharacter(
      "thoma", "Thoma", .pyroDamage,
      [
        Build(.hpSupport, nil, "Shield support", sets: ["Noblesse Oblige", .two(.hp, .er)]),
        Build(.em, nil, "Burgeon", sets: ["Flower of Paradise Lost", "Gilded Dreams"]),
      ]),
    RosterCharacter(
      "xinyan", "Xinyan", .physicalDamage,
      [Build(.atkCrit, sets: ["Pale Flame", "Noblesse Oblige"])]),
    RosterCharacter(
      "yanfei", "Yanfei", .pyroDamage,
      [Build(.atkEMCrit, sets: ["Crimson Witch of Flames", "Wanderer's Troupe"])]),
    RosterCharacter(
      "yoimiya", "Yoimiya", .pyroDamage,
      [
        Build(
          .atkEMCrit,
          sets: ["Shimenawa's Reminiscence", "Echoes of an Offering", "Marechaussee Hunter"])
      ]),
  ]
}
