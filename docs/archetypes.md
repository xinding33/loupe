# Character archetypes

Date: 2026-10-25, four-star sets added 2026-10-26, builds re-checked against KQM and Prydwen
2026-11-28; Anastasya, Danica and the 7.3 sets added 2026-12-16. Dataset
`archetypes-2026-12-16.1`, game version 7.3.

Loupe grades a piece by how rare it is among new drops of its slot and main stat, under a
character's scored stats. That answer is the same for every character with the same scored stats,
so characters are grouped into archetypes instead of reviewed one build at a time. Each character
records only what changes advice: its builds. A build has an archetype, the main stats where they
differ from the archetype's, and its sets, which can be four-piece sets or 2pc + 2pc mixes.

The 15 roles reviewed on 2026-09-27 take precedence; five had their sets revised on 2026-11-28
(Alhaitham, Kuki Shinobu, Neuvillette, Sucrose, Yelan), with stats and conditions as reviewed. Each matches exactly one
archetype and replaces the character's build of that archetype; the character's other builds are
generated beside it, as for Raiden's Burst DPS and Bennett's invested build. A test checks that
adding archetype roles does not change their advice. Every other role is marked in the app as an
archetype role that was not individually reviewed.

Code: `Sources/LoupeCore/Archetypes.swift` (definitions) and `Sources/LoupeCore/Roster.swift`
(characters). The table below is generated from `Roster.swift`.

## Archetypes

Scored stats count toward the grade. A crit roll is one point; a damage dealer's ATK%, EM or ER
roll is 0.75 and HP% or DEF% roll 0.85; a support's scored stats are one point each. Utility
stats count 0.25. See the [grading approach](grading-approach.md).
"DMG" in the goblet column means the character's own DMG Bonus goblet. A build can replace any
slot's list with its own (see the table below). \*Healing Bonus circlets fit only characters
marked as healers in `Roster.swift`; CRIT Rate circlets are for supports on Favonius weapons.

| Archetype | Scored | Utility | Sands | Goblet | Circlet |
| --- | --- | --- | --- | --- | --- |
| ATK crit damage | ATK%, CRIT Rate, CRIT DMG | ER | ATK%, ER | DMG | CRIT Rate, CRIT DMG |
| ATK reaction damage | ATK%, EM, CRIT Rate, CRIT DMG | ER | ATK%, EM, ER | DMG | CRIT Rate, CRIT DMG |
| HP crit damage | HP%, CRIT Rate, CRIT DMG | ER | HP%, ER | DMG, HP% | CRIT Rate, CRIT DMG, HP% |
| HP reaction damage | HP%, EM, CRIT Rate, CRIT DMG | ER | HP%, EM | DMG | CRIT Rate, CRIT DMG |
| DEF crit damage | DEF%, CRIT Rate, CRIT DMG | ER, ATK% | DEF%, ER | DMG | CRIT Rate, CRIT DMG |
| EM crit damage | EM, CRIT Rate, CRIT DMG | ER, ATK% | EM, ATK% | DMG, EM | CRIT Rate, CRIT DMG, EM |
| Energy-scaling Burst damage | ER, ATK%, CRIT Rate, CRIT DMG | none | ER, ATK% | DMG, ATK% | CRIT Rate, CRIT DMG |
| EM reaction support | EM | ER | EM, ER | EM | EM, CRIT Rate |
| HP healer / shield / buffer | HP% | ER, HP | HP%, ER | HP% | HP%, CRIT Rate, Healing* |
| ATK healer / buffer | ATK%, ER | ATK, CRIT Rate | ATK%, ER | ATK% | ATK%, CRIT Rate, Healing* |
| DEF shield / buffer | DEF%, ER | DEF, CRIT Rate | DEF%, ER | DEF% | DEF%, CRIT Rate, Healing* |
| Energy / Burst support | ER, CRIT Rate | ATK%, HP% | ER | DMG, ATK%, HP% | CRIT Rate, ATK%, HP% |

Choices worth knowing:

- **EM for reaction carriers.** Vaporize and Melt carriers such as Diluc, Hu Tao and Yoimiya score
  EM. Some community lists treat EM as secondary for them; guides commonly recommend EM sands, so
  it counts here. Klee is ATK crit damage: current KQM and Prydwen guides give her ATK% sands and
  no EM.
- **Lunar reactions** (Nod-Krai) scale on EM and can crit, with a smaller bonus from the enabler's
  ATK or DEF. Flins and Ineffa are ATK reaction damage, Nefer is EM crit damage, and Zibai and
  Linnea are DEF crit damage.
- **Stellar reactions** (Snezhnaya) carriers Vesna, Odette, Sandrone, Anastasya and a DPS Danica
  use ATK% goblets, per the guides below: Stellar damage scales on ATK and EM and can crit, but
  ignores DMG Bonus. Wriothesley and Cyno now play Stellar-Conduct builds with ATK% or EM goblets, and
  Yae Miko has one beside her Aggravate build.
- **A build's own main stats.** Where a guide gives a build other mains than its archetype's, the
  build lists the whole slot: ATK% and the element for Klee, Xiao and Durin, DEF% and Geo for
  Albedo, Chiori and Noelle, or an EM-only sands and goblet for Nefer. The list replaces the
  archetype's for that slot, DMG goblet included.
- **Supports score a second stat.** ATK and DEF supports also score ER, and Energy supports score
  CRIT Rate for the Favonius weapons guides pair them with. With one scored stat, a piece whose
  main stat is that stat has nothing left to grade, and Loupe keeps such pieces while fewer than
  three are saved: on an empty inventory every sands would be leveled. HP and EM supports keep one
  scored stat because the reviewed Kokomi, Bennett, Kuki, Kazuha and Sucrose roles define them.
- **Several builds for one character** when guides give each its own stats; see below. 14
  characters have two: Bennett, Danica, Freminet, Ganyu, Ifa, Keqing, Lan Yan, Lisa, Mitya, Raiden, Razor,
  Thoma, Venti and Yae Miko. Each build of such a character is named, and the app shows the name
  wherever it shows that character's grade or verdict. The table lists a character's builds in
  the roster's order, and Farming plans the first until another is picked.
- **2pc + 2pc.** A set option can be two pieces each of two two-piece bonuses, such as
  "2pc ATK% + 2pc ER". A five-star piece of any set granting either bonus is on-set for it, and it
  competes with saved pieces of every such set; four-star pieces only count toward a named
  four-piece set. The five-star sets behind each bonus are listed in
  `Sources/LoupeCore/SetChoice.swift`.

## Characters

One row per build. "Build" is the build's name, given where a character has several. "Goblet" is
the build's goblets where it takes its own DMG Bonus or lists its own; "—" means the archetype's.
"Other mains" are slots where the build replaces the archetype's list.

| Character | Build | Archetype | Goblet | Other mains | Sets, preferred first |
| --- | --- | --- | --- | --- | --- |
| Aino | — | Energy support | EM, Hydro DMG | Circlet CRIT Rate, EM | Silken Moon's Serenade; Instructor; Noblesse Oblige |
| Albedo | — | DEF crit | Geo DMG, DEF% | — | Husk of Opulent Dreams; Golden Troupe |
| Alhaitham | — | EM crit; reviewed role | Dendro DMG, EM | — | Gilded Dreams; 2pc EM + 2pc EM; Deepwood Memories |
| Aloy | — | ATK crit | Cryo DMG | — | Noblesse Oblige; Blizzard Strayer |
| Alyosha | — | ATK support; heals | — | — | Noblesse Oblige; Heart of the Furnace |
| Amber | — | ATK reaction | Pyro DMG | — | Wanderer's Troupe; Shimenawa's Reminiscence; Crimson Witch of Flames |
| Anastasya | — | ATK reaction | ATK% | Sands ATK% | Epochal Advent; Disenchantment in Deep Shadow; Heart of the Furnace; Tenacity of the Millelith |
| Arataki Itto | — | DEF crit; reviewed role | Geo DMG | — | Husk of Opulent Dreams |
| Arlecchino | — | ATK reaction | Pyro DMG | — | Fragment of Harmonic Whimsy; Gladiator's Finale; Night of the Sky's Unveiling |
| Baizhu | — | HP support; heals | — | — | Deepwood Memories; Scroll of the Hero of Cinder City; Noblesse Oblige; Ocean-Hued Clam |
| Barbara | — | HP support; heals | — | — | Maiden Beloved; Ocean-Hued Clam |
| Beidou | — | ATK crit | Electro DMG | — | Emblem of Severed Fate; Noblesse Oblige; Heart of the Furnace |
| Bennett | Healing support | HP support; reviewed role | — | — | Noblesse Oblige; Scroll of the Hero of Cinder City; Instructor; The Exile |
| Bennett | Invested support / DPS | ATK reaction | Pyro DMG | — | Noblesse Oblige |
| Candace | — | HP support | — | — | Scroll of the Hero of Cinder City; Noblesse Oblige; Silken Moon's Serenade |
| Charlotte | — | ATK support; heals | — | — | Noblesse Oblige; 2pc ATK% + 2pc ER; Tenacity of the Millelith |
| Chasca | — | ATK crit | ATK% | — | Obsidian Codex; Viridescent Venerer |
| Chevreuse | — | HP support; heals | — | — | Noblesse Oblige; Song of Days Past |
| Chiori | — | DEF crit | Geo DMG, DEF% | — | Golden Troupe; Husk of Opulent Dreams; Night of the Sky's Unveiling |
| Chongyun | — | ATK crit | Cryo DMG | — | Noblesse Oblige; Blizzard Strayer |
| Citlali | — | EM reaction support | — | — | Scroll of the Hero of Cinder City; Tenacity of the Millelith; Noblesse Oblige; Instructor |
| Clorinde | — | ATK crit | Electro DMG | — | Fragment of Harmonic Whimsy; Echoes of an Offering |
| Collei | — | ATK reaction | Dendro DMG | — | Deepwood Memories; Scroll of the Hero of Cinder City; Noblesse Oblige |
| Columbina | — | HP crit | HP%, Hydro DMG | — | Silken Moon's Serenade; Aubade of Morningstar and Moon; Night of the Sky's Unveiling |
| Cyno | — | ATK reaction | ATK%, EM | — | Disenchantment in Deep Shadow |
| Danica | Support | ATK support | — | — | Tenacity of the Millelith; Heart of the Furnace |
| Danica | Main DPS | ATK reaction | ATK% | Sands ATK% | Disenchantment in Deep Shadow |
| Dahlia | — | HP support | — | — | Noblesse Oblige; Scroll of the Hero of Cinder City |
| Dehya | — | HP support | — | — | Tenacity of the Millelith; Scroll of the Hero of Cinder City; Silken Moon's Serenade |
| Diluc | — | ATK reaction | Pyro DMG | — | Crimson Witch of Flames; Gilded Dreams |
| Diona | — | HP support; heals | — | — | Noblesse Oblige; Tenacity of the Millelith; Scroll of the Hero of Cinder City; Heart of the Furnace |
| Dori | — | HP support; heals | — | — | Noblesse Oblige; Tenacity of the Millelith |
| Durin | — | ATK crit | Pyro DMG, ATK% | — | A Day Carved From Rising Winds; Celestial Gift; Noblesse Oblige; Emblem of Severed Fate |
| Emilie | — | ATK crit | Dendro DMG | — | Unfinished Reverie; Deepwood Memories |
| Escoffier | — | ATK crit | Cryo DMG, ATK% | — | Golden Troupe; Scroll of the Hero of Cinder City; Tenacity of the Millelith; Noblesse Oblige |
| Eula | — | ATK crit | Physical DMG | — | Pale Flame; 2pc Physical + 2pc Physical; 2pc ATK% + 2pc Physical |
| Faruzan | — | Energy support | Anemo DMG, ATK%, HP% | — | Tenacity of the Millelith; Viridescent Venerer; Noblesse Oblige |
| Fischl | — | ATK reaction; reviewed role | Electro DMG | — | Golden Troupe; Gilded Dreams |
| Flins | — | ATK reaction | ATK%, EM | Sands ATK%, EM | Night of the Sky's Unveiling; Marechaussee Hunter |
| Freminet | Physical | ATK crit | Physical DMG | — | Pale Flame; Marechaussee Hunter; Blizzard Strayer |
| Freminet | Cryo | ATK crit | Cryo DMG, ATK% | — | Blizzard Strayer; Golden Troupe; Marechaussee Hunter |
| Furina | — | HP crit; reviewed role | Hydro DMG, HP% | — | Golden Troupe; Tenacity of the Millelith |
| Gaming | — | ATK reaction | Pyro DMG | — | Crimson Witch of Flames; Long Night's Oath; Gilded Dreams |
| Ganyu | Melt | ATK reaction | Cryo DMG | — | Wanderer's Troupe; Unfinished Reverie; Marechaussee Hunter |
| Ganyu | Freeze | ATK crit | Cryo DMG | — | Blizzard Strayer; Marechaussee Hunter; Noblesse Oblige |
| Gorou | — | Energy support | DEF%, Geo DMG | Circlet CRIT Rate | Scroll of the Hero of Cinder City; Instructor; Noblesse Oblige; The Exile |
| Hu Tao | — | HP reaction | Pyro DMG | — | Crimson Witch of Flames; Shimenawa's Reminiscence |
| Iansan | — | ATK support; heals | — | — | Scroll of the Hero of Cinder City; Noblesse Oblige |
| Ifa | Swirl driver / healer | EM reaction support | — | Circlet EM, CRIT Rate, Healing | Viridescent Venerer; Scroll of the Hero of Cinder City |
| Ifa | Anemo DPS | ATK crit | Anemo DMG | — | Obsidian Codex; Viridescent Venerer |
| Illuga | — | EM reaction support | — | — | Silken Moon's Serenade; Scroll of the Hero of Cinder City; Noblesse Oblige |
| Ineffa | — | ATK reaction | ATK%, EM | — | Aubade of Morningstar and Moon; Silken Moon's Serenade; Night of the Sky's Unveiling |
| Jahoda | — | ATK support; heals | — | — | Viridescent Venerer; Silken Moon's Serenade; Tenacity of the Millelith |
| Jean | — | ATK support; heals | — | — | Viridescent Venerer; Noblesse Oblige; Scroll of the Hero of Cinder City |
| Kachina | — | DEF crit | Geo DMG | — | Scroll of the Hero of Cinder City |
| Kaedehara Kazuha | — | EM reaction support; reviewed role | — | — | Viridescent Venerer |
| Kaeya | — | ATK crit | Cryo DMG | — | Blizzard Strayer; Emblem of Severed Fate; Noblesse Oblige; Scroll of the Hero of Cinder City |
| Kamisato Ayaka | — | ATK crit | Cryo DMG, ATK% | — | Blizzard Strayer; Marechaussee Hunter |
| Kamisato Ayato | — | ATK crit | Hydro DMG | — | Heart of Depth; Echoes of an Offering; Gladiator's Finale; Nymph's Dream |
| Kaveh | — | EM reaction support | — | Circlet EM, CRIT Rate, Healing | Flower of Paradise Lost; Deepwood Memories; Gilded Dreams |
| Keqing | Aggravate | ATK reaction | Electro DMG | — | Thundering Fury; Gilded Dreams; Thundersoother; 2pc ATK% + 2pc Electro |
| Keqing | Lunar-Charged / Overload | ATK crit | Electro DMG | — | Thundersoother; Night of the Sky's Unveiling; Marechaussee Hunter; 2pc ATK% + 2pc Electro |
| Kinich | — | ATK crit | Dendro DMG, ATK% | — | Obsidian Codex; Unfinished Reverie |
| Kirara | — | HP support | — | — | 2pc HP% + 2pc HP%; Deepwood Memories; Tenacity of the Millelith |
| Klee | — | ATK crit | Pyro DMG, ATK% | — | A Day Carved From Rising Winds; Lavawalker; Crimson Witch of Flames |
| Kujou Sara | — | Energy support | Electro DMG, ATK%, HP% | — | Emblem of Severed Fate; Noblesse Oblige |
| Kuki Shinobu | — | EM reaction support; reviewed role | — | — | Flower of Paradise Lost; Gilded Dreams; 2pc EM + 2pc EM; Instructor |
| Lan Yan | Shield support | ATK support | — | — | Viridescent Venerer; Scroll of the Hero of Cinder City |
| Lan Yan | On-field driver | EM reaction support | — | — | Viridescent Venerer |
| Lauma | — | EM reaction support | — | — | Silken Moon's Serenade; Deepwood Memories |
| Layla | — | HP support | — | — | Tenacity of the Millelith |
| Linnea | — | DEF crit | DEF% | Circlet CRIT Rate, CRIT DMG, DEF% | Aubade of Morningstar and Moon; Husk of Opulent Dreams; Silken Moon's Serenade |
| Lisa | On-field DPS | ATK reaction | Electro DMG | — | Thundering Fury; Thundersoother; Marechaussee Hunter |
| Lisa | Off-field support | ATK crit | Electro DMG | — | Emblem of Severed Fate; Noblesse Oblige; Scroll of the Hero of Cinder City |
| Lohen | — | ATK crit | Cryo DMG, ATK% | — | A Day Carved From Rising Winds; Shimenawa's Reminiscence; Unfinished Reverie; Marechaussee Hunter |
| Lynette | — | ATK crit | Anemo DMG, ATK% | — | Viridescent Venerer; Emblem of Severed Fate |
| Lyney | — | ATK crit | Pyro DMG | — | Marechaussee Hunter; Lavawalker |
| Mavuika | — | ATK reaction | Pyro DMG | — | Obsidian Codex; Scroll of the Hero of Cinder City |
| Mika | — | HP support; heals | — | — | Noblesse Oblige; Ocean-Hued Clam |
| Mitya | On-field | EM crit | EM | Sands EM | 2pc EM + 2pc EM; Disenchantment in Deep Shadow |
| Mitya | Off-field | EM reaction support | — | Circlet EM | Gilded Dreams; Heart of the Furnace; 2pc EM + 2pc EM |
| Mona | — | Energy support | Hydro DMG, ATK%, HP% | — | Celestial Gift; Noblesse Oblige; Tenacity of the Millelith |
| Mualani | — | HP reaction | Hydro DMG, HP% | Circlet CRIT Rate, CRIT DMG, HP% | Obsidian Codex |
| Nahida | — | EM crit; reviewed role | Dendro DMG, EM | — | Deepwood Memories; Gilded Dreams; Instructor |
| Navia | — | ATK crit | Geo DMG | — | Nighttime Whispers in the Echoing Woods; Golden Troupe; Marechaussee Hunter |
| Nefer | — | EM crit | EM | Sands EM | Night of the Sky's Unveiling |
| Neuvillette | — | HP crit; reviewed role | Hydro DMG, HP% | — | Marechaussee Hunter |
| Nicole | — | ATK support | — | — | Celestial Gift; Scroll of the Hero of Cinder City; Noblesse Oblige |
| Nilou | — | HP support | — | — | 2pc HP% + 2pc HP%; Silken Moon's Serenade; Instructor |
| Ningguang | — | ATK crit | Geo DMG | — | Nighttime Whispers in the Echoing Woods; 2pc ATK% + 2pc Geo; Marechaussee Hunter; Archaic Petra |
| Noelle | — | DEF crit | Geo DMG, DEF% | — | Husk of Opulent Dreams; Night of the Sky's Unveiling; Marechaussee Hunter |
| Odette | — | ATK crit | ATK% | — | Heart of the Furnace; Disenchantment in Deep Shadow; Tenacity of the Millelith |
| Ororon | — | ATK crit | Electro DMG, ATK% | — | Scroll of the Hero of Cinder City; Noblesse Oblige |
| Prune | — | ATK support | — | — | Viridescent Venerer; Celestial Gift; Scroll of the Hero of Cinder City |
| Qiqi | — | ATK support; heals | — | — | Tenacity of the Millelith; Scroll of the Hero of Cinder City; Heart of the Furnace; Ocean-Hued Clam |
| Raiden Shogun | Hyperbloom | EM reaction support; reviewed role | — | — | Flower of Paradise Lost; Gilded Dreams |
| Raiden Shogun | Burst DPS | Energy-scaling Burst | Electro DMG, ATK% | — | Emblem of Severed Fate; Night of the Sky's Unveiling |
| Razor | Physical | ATK crit | Physical DMG, ATK% | — | Pale Flame; Gladiator's Finale |
| Razor | Aggravate | ATK reaction | Electro DMG, ATK% | — | Thundering Fury |
| Rosaria | — | ATK crit | Cryo DMG | — | Noblesse Oblige; Blizzard Strayer; Emblem of Severed Fate; Scroll of the Hero of Cinder City |
| Sandrone | — | ATK reaction | ATK% | Sands ATK% | Disenchantment in Deep Shadow |
| Sangonomiya Kokomi | — | HP support; reviewed role | — | — | Ocean-Hued Clam; Tenacity of the Millelith |
| Sayu | — | EM reaction support | — | Circlet EM, CRIT Rate, Healing | Viridescent Venerer |
| Sethos | — | EM crit | Electro DMG | Sands EM, ER | Wanderer's Troupe; Gilded Dreams |
| Shenhe | — | ATK support | — | — | Noblesse Oblige; 2pc ATK% + 2pc ATK%; Scroll of the Hero of Cinder City |
| Shikanoin Heizou | — | ATK crit | Anemo DMG | — | Viridescent Venerer |
| Sigewinne | — | HP support; heals | — | — | Song of Days Past; Ocean-Hued Clam; 2pc HP% + 2pc HP% |
| Skirk | — | ATK crit | Cryo DMG, ATK% | — | Finale of the Deep Galleries; Marechaussee Hunter |
| Sucrose | — | EM reaction support; reviewed role | — | — | Viridescent Venerer; Deepwood Memories; Instructor |
| Tartaglia | — | ATK crit | Hydro DMG | — | Nymph's Dream; Heart of Depth; 2pc ATK% + 2pc Hydro |
| Thoma | Shield support | HP support | — | — | Noblesse Oblige; 2pc HP% + 2pc ER |
| Thoma | Burgeon | EM reaction support | — | — | Flower of Paradise Lost; Gilded Dreams |
| Tighnari | — | ATK reaction | Dendro DMG | — | Wanderer's Troupe; Gilded Dreams; Deepwood Memories |
| Traveler (Anemo) | — | EM reaction support | — | — | Viridescent Venerer |
| Traveler (Cryo) | — | ATK crit | ATK% | — | Disenchantment in Deep Shadow; Heart of the Furnace; Tenacity of the Millelith |
| Traveler (Dendro) | — | ATK reaction | Dendro DMG | — | Deepwood Memories |
| Traveler (Electro) | — | Energy support | Electro DMG, ATK%, HP% | — | Emblem of Severed Fate; Noblesse Oblige |
| Traveler (Geo) | — | ATK crit | Geo DMG | — | Nighttime Whispers in the Echoing Woods |
| Traveler (Hydro) | — | ATK crit | Hydro DMG | — | Marechaussee Hunter; Golden Troupe; Nymph's Dream |
| Traveler (Pyro) | — | ATK crit | Pyro DMG | — | Scroll of the Hero of Cinder City; Tenacity of the Millelith; Noblesse Oblige |
| Valeriy | — | ATK support | — | — | Noblesse Oblige; 2pc ATK% + 2pc ATK%; A Day Carved From Rising Winds; Instructor |
| Varesa | — | ATK crit | Electro DMG, ATK% | — | Long Night's Oath; Obsidian Codex |
| Varka | — | ATK crit | ATK%, Pyro DMG, Cryo DMG | — | A Day Carved From Rising Winds; Shimenawa's Reminiscence; Desert Pavilion Chronicle |
| Venti | Support | EM reaction support | — | — | Viridescent Venerer |
| Venti | On-field DPS | ATK crit | Anemo DMG, ATK% | — | A Day Carved From Rising Winds; Echoes of an Offering; Viridescent Venerer |
| Vesna | — | ATK crit | ATK% | — | Scarlet Proof |
| Vodyanitsa | — | HP support; heals | — | — | Tenacity of the Millelith; 2pc HP% + 2pc HP%; Scroll of the Hero of Cinder City |
| Wanderer | — | ATK crit | Anemo DMG, ATK% | — | Desert Pavilion Chronicle; Shimenawa's Reminiscence; Marechaussee Hunter |
| Wriothesley | — | ATK reaction | ATK%, EM | Sands ATK%, EM | Disenchantment in Deep Shadow; Marechaussee Hunter |
| Xiangling | — | ATK reaction; reviewed role | Pyro DMG | — | Emblem of Severed Fate; Crimson Witch of Flames |
| Xianyun | — | ATK support; heals | — | — | Viridescent Venerer; Song of Days Past; Noblesse Oblige; 2pc ATK% + 2pc ATK% |
| Xiao | — | ATK crit | Anemo DMG, ATK% | — | Vermillion Hereafter; Marechaussee Hunter |
| Xilonen | — | DEF support; heals | — | — | Scroll of the Hero of Cinder City; Archaic Petra; Instructor |
| Xingqiu | — | ATK crit; reviewed role | Hydro DMG | — | Emblem of Severed Fate; Noblesse Oblige |
| Xinyan | — | ATK crit | Physical DMG | — | Pale Flame; Noblesse Oblige |
| Yae Miko | Stellar-Conduct | ATK reaction | ATK%, EM | Sands ATK%, EM | Disenchantment in Deep Shadow; Heart of the Furnace |
| Yae Miko | Aggravate / Lunar-Charged | ATK reaction | Electro DMG, EM | — | Golden Troupe; Gilded Dreams; Night of the Sky's Unveiling |
| Yanfei | — | ATK reaction | Pyro DMG | — | Crimson Witch of Flames; Wanderer's Troupe |
| Yaoyao | — | HP support; heals | — | — | Deepwood Memories; Tenacity of the Millelith |
| Yelan | — | HP crit; reviewed role | Hydro DMG, HP% | — | Emblem of Severed Fate |
| Yoimiya | — | ATK reaction | Pyro DMG | — | Shimenawa's Reminiscence; Echoes of an Offering; Marechaussee Hunter |
| Yumemizuki Mizuki | — | EM crit | EM | Sands EM | Gilded Dreams; Scarlet Proof; 2pc EM + 2pc EM; Viridescent Venerer |
| Yun Jin | — | DEF support | — | — | Husk of Opulent Dreams; 2pc DEF% + 2pc ER; Noblesse Oblige; Scroll of the Hero of Cinder City |
| Zhongli | — | HP support | — | — | 2pc HP% + 2pc HP%; Tenacity of the Millelith; Instructor |
| Zibai | — | DEF crit | DEF% | — | Night of the Sky's Unveiling; Husk of Opulent Dreams |

A reviewed role keeps its own reviewed main stats and sets; the row shows the build it replaces.

### How builds were chosen

- A build is a distinct stat profile or set of main stats, not a distinct artifact set. Sets that
  share stats are alternatives inside one build.
- A build is listed when a current KQM or Prydwen guide gives it its own stats and does not call it
  niche, a fallback, or constellation-gated (C0 five-stars and C6 four-stars assumed), and Prydwen's
  usage data or its written guide shows it is actually played. Where a current guide contradicts an
  older one, the older build is dropped, such as Cyno's and Wriothesley's Elemental-goblet builds
  and Jean's crit build.
- Sets inside a build: the guide's best set or sets, plus sets a guide puts within about 10% (by
  its number where it gives one, by its wording otherwise), plus team-buff sets a guide recommends
  for supports. Placeholders, budget sets and sets 10% or more behind are left out. At most four.

Not assigned: "Somnia", which Genshin Optimizer lists but neither KQM nor Prydwen has. The Cryo
Traveler is assigned as of 2026-11-28. Four-star sets are listed only where a guide gives one to a
support (see Sources). A four-star piece counts toward a four-piece set a build names, never
toward a 2pc + 2pc mix, and is judged without a grade.

## Sources

Characters released before 5.0 were assigned from general knowledge of their standard builds. For
characters from 5.0 onward, builds were checked on 2026-10-25 against KQM quick guides
(`keqingmains.com/q/<name>-quickguide/`), with genshin.gg, genshin-builds.com, Pocket Tactics and
Icy Veins as second sources. Confidence was lower where sources disagree or there was only one:
Lan Yan, Yumemizuki Mizuki, Iansan, Ifa, Escoffier, Ineffa, Aino, Durin, Jahoda, Columbina, Lohen,
Linnea, Vesna, Odette, Alyosha and Prune.

Four-star sets were checked on 2026-10-26. Instructor (4pc: +120 EM to the team after a reaction)
is listed as an alternative where a current KQM guide names it: Bennett in EM reaction teams or
when another character holds Noblesse Oblige ([Bennett](https://keqingmains.com/q/bennett-quickguide/),
5.7; [Kazuha](https://keqingmains.com/q/kazuha-quickguide/), 7.1), Kuki Shinobu in Quicken
([Shinobu](https://keqingmains.com/q/shinobu-quickguide/), 5.4), Nahida, Xilonen and Zhongli.
The Exile is listed for Gorou and Bennett, as an Energy option KQM calls useful for newer players.
The 2026-11-28 builds also list Instructor for Citlali, Aino, Nilou, Valeriy and Gorou, and drop
it for Kirara, Baizhu, Yaoyao and the Dendro Traveler, and The Exile for Faruzan and Yaoyao, where
current guides treat them as budget sets. Guides rank both below the characters' five-star sets,
and give Viridescent Venerer, not Instructor, to Kazuha. Sucrose takes Instructor in Dendro teams
only, where Viridescent Venerer has nothing to Swirl. Other four-star sets (Scholar, Berserker, Gambler, Martial
Artist, Defender's Will, Brave Heart, Resolution of Sojourner, Tiny Miracle) are early-game only.

On 2026-11-28 every character was compared against 121 KQM quick guides and Prydwen's 57 written
guides (`prydwen.gg/genshin-impact/characters/<name>`), plus Prydwen's usage statistics for 129
characters (updated 2026-11-07). KQM has no quick guide for Vesna, Xinyan, the Anemo, Geo, Electro
and Cryo Travelers, Mitya or Valeriy, so Mitya, Valeriy, Vesna and the Cryo Traveler rest on
Prydwen alone. Many KQM guides are old (17 were written for 4.x or earlier), so where the two
disagreed the newer guide and the usage data decided.

Anastasya and Danica (7.3) rest on Prydwen alone, from its written guides updated 2026-12-16; KQM
had no 7.3 guide yet. Anastasya's main DPS and sub-DPS sets share one build, since Prydwen gives
both the same main stats: Epochal Advent and Disenchantment in Deep Shadow as a DPS, Heart of the
Furnace, Epochal Advent and Tenacity of the Millelith as a sub-DPS. Noblesse Oblige, its fourth
sub-DPS set, is left out at four sets. Danica's main DPS build is provisional: Prydwen gives it its
own sets and circlet but calls the role much weaker, and there is no usage data yet. Re-check
both against KQM and Prydwen's usage statistics when they cover 7.3. Neither guide uses
Empyrean Sojourn.

Character names, elements and set names come from Genshin Optimizer (MIT) at commit `7d1fcb7`,
except the 7.3 characters, the Epochal Advent and Empyrean Sojourn sets and their domain,
Shadow-Tarnished Scars, which come from HoYoverse's 7.3 announcements.
No data from unlicensed community drafts is used; one was compared locally only to flag
disagreements.

## What archetypes do not model

- A character's own ER requirement, weapon, constellations and team.
- Differences within an archetype, such as one HP crit character valuing ER more than another.
  Scores use one point per scored roll, as for the reviewed roles. A build can change its main
  stats, not its scored stats.
- Which of a character's builds you actually play, unless you enter your characters under
  My characters: then only their chosen builds count. Otherwise every listed build counts, so
  verdicts are more generous than with the 15 reviewed roles alone. Check verdict defaults on a scanned
  inventory before relying on Fodder.

Verdicts on 1,500 random domain drops per row, with no saved inventory:

| Roles | +0 leveled: flower / sands / goblet / circlet | +20 Keep / Review / Fodder: flower; goblet |
| --- | --- | --- |
| 15 reviewed | 12% / 52% / 30% / 40% | 3 / 90 / 5%; 25 / 9 / 65% |
| All archetype roles | 28% / 59% / 59% / 58% | 5 / 94 / 0%; 32 / 43 / 23% |

This was measured before the 2026-11-28 revision.

Goblets level more because elemental goblets now have users; before, most had none. A finished
flower is no longer in the bottom half of new drops for every role, so without saved pieces to
compare it ends as Review; Fodder for finished pieces now comes from the saved inventory.

Disputed cases can be settled with damage-derived weights from Genshin Optimizer's formulas, as
the grading approach describes.

## Changing an assignment

Edit the character's line in `Roster.swift`, regenerate the table above, and run `make check`.
Tests check that set names exist, IDs are unique, every archetype is used, and the reviewed roles
are unchanged.
