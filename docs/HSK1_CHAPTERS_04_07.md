# HSK 1 curriculum and narrative plan — Chapters 4–7

Status: extended curriculum proposal. The route itself is playable; see [story continuity](STORY_CONTINUITY.md) for the current checkpoint dialogue, progression and campaign boundary. Based on the repository's HSK 1 (2025 syllabus) 300-word list in [curriculum_act1.json](../assets/data/curriculum_act1.json), not a claim about independently verified textbook pages. Read [AGENTS](../AGENTS.md) and [DESIGN_RULES](../DESIGN_RULES.md) before implementing. The four new chapters are the remainder of HSK 1; later HSK levels are intentionally not fully allocated here.

## Scope and canon

- After two years of language exchanges online, the pair meet in person at Pingjiang. Wumen is the sunset reveal. The helicopter is heard before it is seen; hair and robe move in the rotor wash before the painted escape.
- The theft is real in the story. The text arrives after the escape; the player finds the stamp book, reports the theft and calls the consulate. The stamp book is not a travel document. Keep the [Panmen handoff and loan](SUZHOU_AFTERGLOW.md) intact.
- Ultimate destination: Beijing, Forbidden City (故宫, Gùgōng). Tao’s farewell is 北京见！ (Běijīng jiàn!). His message specifies the meeting place, not a road itinerary. The player chooses Hangzhou.
- Chapter 4 Zhejiang → chapter 5 Anhui → chapter 6 Jiangxi → chapter 7 Hubei. Yellow Crane Tower (黄鹤楼, Huánghè Lóu) in Wuhan is the first major boss; the Forbidden City is the eventual finale. All game routes and indoor layouts are fictionalized and must be researched before building; no real fare/safety guidance is implied.
- Proposed awards: regional seals for chapter completion, optional landmark/culture/friendship stamps on discovery, gold seals per HSK boss. Replays should not duplicate rewards or be confused with vocabulary mastery.

## Pedagogy and presentation

Pinyin directly above known Hanzi, English literal and natural glosses on teaching examples only as appropriate; separate short NPC dialogue, flashcard, grammar note and independent recall. Never give automatic English gloss, translation, answer button or revealed destination for a clue. Clue is an explicit exception to normal bilingual dialogue; retain English developer gloss only in design data. A learner can consult their existing word book, ask NPCs in taught Mandarin, or get progressively stronger Mandarin-only hints. Proper place names are introduced with pinyin and a map/sign before a clue (no automatic destination pin). Use visible crest/art to distinguish the person, not unknown descriptions. Unknown-word recovery is a standalone encounter before clue release. Unintroduced compound words count as new even when component characters are known.

At most three genuinely new targets per stop; the groups below are ordered sub-stops, not a single lesson dump. For each group, split by natural NPC actions and at most three targets, move prerequisite components earlier if needed. Use existing word records: a previously introduced word is review, not a new card. For every core target require an introduction, immediate independent recall, a different contextual use later, and at least one delayed opportunity (next district/chapter or scheduled review). First attempt grades once; correction and supported retry continue, with no permanent lockout. Optional blue encounters complement, never monopolize, required vocabulary. Personal choices are ungraded. Pinyin/Hanzi accepted for typed recall except explicitly character-based tasks; optional audio-only challenge supported by replay/accessibility accommodations.

## Chained clues (proposed language exercises, not live dialogue)

Treat the first card as a possible reading exercise only. Do not make Tao issue travel orders or replace the traveller’s decision at the workshop. Existing road checkpoints use short conversations and recall from known words.

| Issuer | Hanzi (player-visible) | Pinyin (player-visible) | Developer-only dependency and solution |
| --- | --- | --- | --- |
| Lin Tao / Suzhou | 去杭州。那儿的茶很好。找他。 | Qù Hángzhōu. Nàr de chá hěn hǎo. Zhǎo tā. | Hangzhou / Tea Master. A small tea-leaf emblem identifies the merchant. Teach 找 during luggage search before the reveal; introduce 杭州 with map signage, no explicit boss reveal. |
| Tea Master / Hangzhou | 去黄山。那儿有一个人。他在等你。 | Qù Huángshān. Nàr yǒu yí ge rén. Tā zài děng nǐ. | Huangshan / Mountain Keeper. The reverse carries the mountain keeper's crest; locals can point to a matching crest. 等 is a story word from the Shanghai dream; ensure its required introduction. |
| Mountain Keeper / Huangshan | 去景德镇。她会做杯子。 | Qù Jǐngdézhèn. Tā huì zuò bēizi. | Jingdezhen / Porcelain Master. Teach 会 and 做 at the lodge, 杯子 in Hangzhou. Match a ceramic cup maker's emblem. |
| Porcelain Master / Jingdezhen | 去武汉。找黄鹤楼。我的老师在那儿等你。 | Qù Wǔhàn. Zhǎo Huánghè Lóu. Wǒ de lǎoshī zài nàr děng nǐ. | Wuhan / Yellow Crane Tower. Teach 老师 with apprentice before this clue; proper names in location atlas. Final boss is not named before arrival. |

All clue tokens are explicit authored boundaries (punctuation handled separately). Before release test every token has a learned record or is an introduced proper name. Story vocabulary like 等 is supplemental and does not count towards 300. Never translate clue in the active card; word-book lookup remains allowed. If the current required route lacks a prerequisite, teach in context before the clue. First clue's 茶, 去, 那儿, 的, 很, 好, 他 must be recovered if missing. Clue 2 uses prior 等, clue 3 requires 杯子/会/做, clue 4 requires 老师. Crest is a clue, not a destination marker.

## Coverage method

Static scan of 12 existing data files (curriculum scenes, arrival cards, word beats, word fields and optional object lists). These are **evidence of possible existing introductions**, not proof of mandatory runtime exposure or mastery. 215 unique core words explicitly assigned to chapter 4–7 encounters below, 85 remaining core words carry early-source evidence and require a chapter 4 entry audit and distributed recovery if absent. Total: 300 distinct source-list words, zero unmapped and zero off-list core targets. Optional/conditional/legacy evidence is deliberately not counted as guaranteed. [Full word ledger](../assets/data/hsk1_chapters_04_07_plan.json) includes pinyin, source evidence and destination for all 300. Preserve exact syllabus orthography (面条儿 vs existing 面条; 星期日 and 星期天 separate). Do not count proper names or supplemental words towards HSK 1. The ledger is planning data, not runtime loaded.

### Core grammar progression and character teaching

| Chapter | Grammar and pragmatic targets | Character formation in context |
| --- | --- | --- |
| 4 | Time before action; dates and clock times; 的 possession; 哪/哪个/哪些; 都/也/和; 有/没有; 多少 and price; 呢 and 吧; quantities 一点儿/一些 | 女 as semantic component in 妈/姐/妹; 子 and 孩子; 他/她/它 and 们 recall, 家/家人; 茶 and 艹 as a common plant-related component, not universal rule. |
| 5 | Place/location with 在 and spatial words; time/duration; 第; 能/会/可以; 不 vs 没; 听 vs 听见 and 看 vs 看见; 有点儿/太; polite apologies | 雨 as character and component in 雪; 衣/衤 in clothing characters; 口 in 吃/喝/听 (not a universal meaning); compare 上/下 visually. |
| 6 | Verb-object phrases 做饭/打电话; directional 到/来/回; 给 recipient; quantity + classifier; completed 了 vs negated 没; work schedules; 只 | 工/工作, 电/电话/电脑/电视; 木 in 桌 and 椅; 讠 in 说/话; avoid false etymologies and introduce components only when useful. |
| 7 | 学/学习 and 学校/学生; 读书/写字; 会/能/可以 transfer; question words and social invitations; short connected discourse | 学 in 学校、学生、大学、学习; 书 and 读; 日 in time words; combine known components without assuming whole-word meaning. |

Explicitly distinguish 呢, 吧, 的, 了 and 们 by sentence role rather than misleading literal translations. Maintain authored token boundaries, tone marks and two glosses during teaching. Use speech at natural but beginner-friendly pace. Revisit all prior chapter skills: names/countries, greetings, numbers and measure words, travel tickets, food, directions, 想/要, ongoing actions, pronouns and counting. Examples are original authored teaching proposals, not textbook extracts.

## Chapter 4 — A Journey of Your Own (Hangzhou, Zhejiang)

**Story:** The player discovers the stamp book and travels without Tao. An elderly guesthouse host welcomes them; her family knows the tea merchant. The player must read the clue and ask around, not follow a magical waypoint.

**Playable route:** Suzhou passport incident → canal-road moped ride → park at Donghe → guesthouse lane and guesthouse → West Lake → Longjing village and tea shop. Hangzhou station was an early design study, not a campaign stop; its six NPC exchanges have playable homes (see [the Hangzhou chapter notes](HANGZHOU_TERRAIN.md#lessons)). Separate transition locations as saved native scenes; contiguous streets and rooms remain walkable within one location.

| Encounter | Ordered core target batches (≤3 per sub-stop; known = review) | Play and immediate assessment |
| --- | --- | --- |
| Directions & clue recovery (station draft adapted across the route) | 找、知道、那 / 那边、那里、这里 / 这儿、这边、哪个 / 哪里、谁、怎么 | Ask a clerk where to go, identify a person and match directions. Teach 找 in Suzhou before clue 1; Hangzhou revisits it. |
| Guesthouse check-in | 住、房间、天 / 时间、号、今天 / 明天、昨天、日 / 月、年、今年 / 去年、明年 | Confirm length of stay, read calendar and room number, talk to guests arriving on different days. |
| Breakfast & household routine | 起床、早、早上 / 早饭、上午、中午 / 午饭、下午、晚 / 晚饭、睡、睡觉 / 白天、休息 | Observe daily routine; arrange breakfast and evening return; use time before verb. |
| Family table | 家、家人、爸爸 / 妈妈、哥哥、姐姐 / 弟弟、妹妹、儿子 / 女儿、孩子、小朋友 / 男、女 | Match family photos, introduce household members, ask who lives here. Demonstrate both 我的爸爸 and 我爸爸; accept both in open recall. Contrast with 我的包. Revisit shorter forms with mother and siblings, then classmates in Wuhan. |
| Lakeside & neighbours | 狗、猫、它 / 它们、漂亮、好看 / 好玩儿、觉得、高兴 / 爱、也、都 / 和 | Identify pets, discuss preferences and describe the lake; contrast 他/她/它 and plural 们. |
| Tea village & shops | 店、商店、超市 / 卖、贵、便宜 / 元、少、多 / 千 | Compare tea prices, ask for quantities and read receipts; revisit 块 and 百. |
| Tea serving and orders | 杯子、牛奶、包子 / 鸡蛋、苹果、水果 / 一点儿、一些、有些 / 有的 | Help serve tea and breakfast; distinguish quantities. |
| Shop conversation | 哪些、那些、这些 / 呢、吧、还 / 再、一下 | Identify items, ask follow-up questions and make suggestions. |
| Tea Master | Review only | Cumulative challenge: fulfil three variable orders, confirm prices and time, identify the merchant using the clue, earn Zhejiang seal and clue 2. |

**Delayed recall:** Shanghai/Suzhou greetings, transport, numbers, food, pronouns, 想/要. Select missed and due words in new contexts at arrival, mid-chapter and boss. Each new batch needs one immediately graded production task and another meaningfully different encounter. Exit check offers recovery, never recharges or removes exploration. Preserve earlier saved words and flags.

## Chapter 5 — Above the Clouds (Huangshan, Anhui)

**Story:** The clue leads to a mountain keeper. A friendly hiking group is separated by fog; lodge staff coordinate a safe search. The keeper watches how the traveller helps others rather than testing them out of nowhere.

**Playable route:** Rail arrival → fictional foothill village → lodge → trailhead → linked mountain paths → shelter → summit terrace. Separate transition locations as saved native scenes; contiguous streets and rooms remain walkable within one location.

| Encounter | Ordered core target batches (≤3 per sub-stop; known = review) | Play and immediate assessment |
| --- | --- | --- |
| Trailhead & forecast | 天气、冷、热 / 雨、下雨、雪 | Read forecast icons, choose an appropriate fictional route; do not present simulated navigation as safety advice. |
| Packing for the mountain | 穿、衣服、件 / 东西、新 | Match clothing to weather; use 件 and earlier numbers. |
| Trail signs and paths | 上、下、前 / 后、里、外 / 外边、边 | Navigate a fictional signed trail, locate lodge and companions. |
| Lodge schedule | 半、一半、小时 / 分、时候、现在 / 第、零 | Arrange departure times, durations, sequence and room codes. |
| Fog and shelter | 听、听见、问 / 问题、说、说话 | Listen to lodge staff and locate group members through descriptions. |
| Clinic and reassurance | 病、生病、看病 / 医生、医院、对不起 / 没关系、没事 | Help an unwell NPC seek lodge staff/clinic; keep the plot low-stakes. |
| Ability and permission | 能、可以、会 / 不要、没有、有点儿 / 太 | Ask permission, describe ability and conditions, distinguish negation and degree. |
| Lodge chores | 做 | Help the lodge host make something; required dependency for clue 3. |
| Mountain Keeper | Review only | Recover three missing trail tokens by reading directions and listening to staff. Earn Anhui seal and clue 3. |

**Delayed recall:** Hangzhou family, time, price, quantities and descriptions. Select missed and due words in new contexts at arrival, mid-chapter and boss. Each new batch needs one immediately graded production task and another meaningfully different encounter. Exit check offers recovery, never recharges or removes exploration. Preserve earlier saved words and flags.

## Chapter 6 — The Porcelain Letter (Jingdezhen, Jiangxi)

**Story:** The player needs money for the journey. A ceramic artist offers optional paid work; she recognizes the seal, and the main quest remains possible even if the player has no funds.

**Playable route:** Station → ceramics district → workshop → showroom → lunch shop → delivery street → kiln courtyard. Separate transition locations as saved native scenes; contiguous streets and rooms remain walkable within one location.

| Encounter | Ordered core target batches (≤3 per sub-stop; known = review) | Play and immediate assessment |
| --- | --- | --- |
| Workshop introduction | 工作、公司、上班 / 下班、忙、事 | Accept a fictional paid shift; read schedule and select work tasks. |
| Workshop tools | 开、桌子、椅子 / 电脑、电话、手机 | Find equipment and identify where things are; optional early objects get recovery if not introduced. |
| Customer orders | 非常、些、只 / 口、本 | Select inventory based on size, count and descriptions; use 口 for family members at a customer conversation and 本 for a sample book. |
| Lunch break | 菜、饭、米饭 / 饺子、面条儿、好吃 / 做饭 | Order lunch and compare dishes; bridge 面条 and 面条儿 explicitly. |
| Delivery & phone | 到、来、回 / 打电话、喂 | Deliver the right order, call a customer and confirm arrival. |
| Street and transport | 开车、先生、女士 / 怎么样 | Speak to customers and drivers, request feedback and revisit taxi/train language. |
| Apprentice conversation | 老师 | An apprentice calls the ceramic artist 老师 and introduces the Wuhan teacher before clue 4. |
| Porcelain Master | Review only | Fulfil variable customer orders, read invoice and deliver the correct item. Award Jiangxi seal and clue 4. An optional Tao photograph is a hint about his past, not an early destination reveal. |

**Delayed recall:** Huangshan weather, spatial directions, permissions and listening. Select missed and due words in new contexts at arrival, mid-chapter and boss. Each new batch needs one immediately graded production task and another meaningfully different encounter. Exit check offers recovery, never recharges or removes exploration. Preserve earlier saved words and flags.

## Chapter 7 — The Yellow Crane (Wuhan, Hubei)

**Story:** Students and locals help identify the teacher; the player earns a genuine friendship independent of Tao. The teacher in white and gold awaits at the tower. His connection to Tao is revealed only after the final conversation.

**Playable route:** Optics Valley → Dream Plaza → river approach → Yellow Crane Tower entrance → five playable floors. Separate transition locations as saved native scenes; contiguous streets and rooms remain walkable within one location.

| Encounter | Ordered core target batches (≤3 per sub-stop; known = review) | Play and immediate assessment |
| --- | --- | --- |
| University visitors | 认识、大学、大学生 / 学生、同学 | Meet student volunteers, ask who knows the teacher. |
| School visit | 学校、小学、中学 / 小学生、中学生、上学 | Read fictional school-event signs and match visitors to roles. |
| Language exchange | 汉语、中文、汉字 / 字、学、学习 | Introduce the language, discuss characters and distinguish learning a subject from studying. |
| Classroom | 课、上课、下课 / 读、读书、写 | Follow instructions, read a short message and write a response. |
| Library and bookstore | 书、书店 | Borrow or buy a book; review 本. |
| Social invitations | 星期、星期日、星期天 / 玩、男朋友、女朋友 | Arrange an outing; personal responses ungraded. |
| Mall cinema & street music | 电影、电影院、电视 / 唱、歌、好听 | Choose entertainment, listen to a short performance and describe preferences. |
| Tower preparation | Review only | Close all remaining required vocabulary gaps with in-world errands; review all 300 via the tracker, not one quiz. |
| Tower floors and final boss | Review only | Five cumulative tasks: recall, reading, listening, sentence construction, independent conversation. No new core targets inside boss. Gold seal and sealed HSK 2 clue. |

**Delayed recall:** Jingdezhen work, orders, descriptions, phone and all earlier topics. Select missed and due words in new contexts at arrival, mid-chapter and boss. Each new batch needs one immediately graded production task and another meaningfully different encounter. Exit check offers recovery, never recharges or removes exploration. Preserve earlier saved words and flags.

## Wuhan final boss — tower ascent

A sunset establishing shot from below the stairs: five sweeping golden roof tiers, vermilion timber, lanterns, purple-orange sky, Yangtze/bridge and distant Wuhan skyline. Pixel-art cinematic, widescreen, no HUD, no player hand. Proposed asset path: assets/art/cinematics/wuhan/yellow_crane_tower_sunset.png (not assumed committed). Verify sign 黄鹤楼 and actual architecture before shipping; the playable five-floor interior is fictional.

1. Ground-floor ticket/gallery: use known vocabulary to find a person and object, read number/time.
2. Second-floor exhibits: read signs and messages, match objects and word order, pinyin by default.
3. Third-floor listening: hear teacher/student requests; select location or answer in pinyin/Hanzi, repeat allowed.
4. Fourth-floor character and sentence construction: build original sentences, recognize 他/她/它 and other learned characters, distinguish 看/看见 and 听/听见. Optional Hanzi-only prompts, not the default HSK 1 display.
5. Fifth-floor teacher: white-and-gold outfit, facing the Yangtze. Opens with 你来了。林涛说，你会来。 (known tokens only; introduce 林涛 as proper name and verify all required tokens). Independent multi-turn conversation, alternate equivalent answers accepted, no automatic English. Reveals connection to Tao, stamps gold seal I, hands sealed HSK 2 clue. The final destination remains the Forbidden City.

Recommended completion rubric: all 300 core introductions available on the required journey, at least one independent attempt each and a distinct delayed opportunity; boss uses representative stratified samples of previously taught vocabulary and grammar, not 300 questions. Each floor passes with 3/5 independent correct or supported completion/retry; record first attempts separately. Never claim a game completion is official HSK certification. Completion screen shows learned count, independent accuracy and review opportunities separately. No mandatory Hanzi-only accessibility barrier.

## Earlier-source recovery ledger

These 85 source-list words are not allocated a new lesson because the static audit found earlier potential introductions: 八、百、不、不客气、茶、车、吃、出租车、大、大家、的、点、对、多少、二、饭店、飞机、分钟、个、给、国、好、喝、很、火车、几、见、叫、九、看、看见、块、了、两、六、吗、买、们、面包、名字、哪、那个、哪儿、那儿、你、你好、你们、您、朋友、七、钱、请、请问、去、人、三、什么、十、是、水、四、岁、他、她、他们、她们、晚上、我、我们、五、喜欢、想、小、谢谢、要、一、有、在、再见、这、这个、真、正在、中国、坐.

On a fresh required route audit, test actual introductions before Suzhou finale and before relevant clues. If missing, chapter 4's arrival/guesthouse/market covers transport, food and social language; distribute other missing words by semantic context to chapters 5–7 before the relevant assessment. Never show a 85-word catch-up modal. Optional object vocabulary 水、杯子、桌子、椅子、电脑、电话 can use physical fixtures; 水 and all clue prerequisites must be recovered before use. Each word retains an explicit fallback review context in the JSON. Introduce at most three per stop even during recovery.

## Implementation milestones and tests

- Extend stamp and clue data without resetting the existing souvenir book, saved Panmen stops, mechanic loan or remembered city vocabulary. Do not introduce a replica-passport workaround.
- Build on the native scenes in chapters 4–7. Keep chapter data under assets/data/chapter_NN_name, with editor-only generators, committed tscn files and no runtime layout recreation. Follow the 32px tile and 640×360 rules; keep high-resolution cinematics separate.
- Author per-stop tokens, pinyin, glosses, target IDs, speech manifest, recall prompts, accepted variants, prerequisites and delayed recall IDs. Validate against the exact 300-source list; run native-speaker review, including tones, erhua, grammar and word boundaries. No generated textbook claims.
- Fresh save and migrated save: verify all 300 have an introduction and independent recall opportunity on required route, no required stop introduces >3, no clue unlocks prematurely, no automatic English in clues, all four clue recipients can be identified through NPCs/signs and crest, no missing vocabulary blocks exploration permanently. Test optional encounter skips, retry, interrupted boss, return travel, repeated stamp, duplicate purchase, insufficient balance, lost connection and controller/touch input. Run Godot headless and visually inspect 640×360 and 1920×1080.
- HSK 2+ remains a separate future design: chained clue network continues through remaining provincial-level regions; a major gold seal at each level, final Lin Tao confrontation at Beijing Forbidden City. Locations and higher-level word counts remain uncommitted until their respective source syllabus and route are audited.

### Wuhan geographical anchors (greybox revision)

Chapter 7 uses World City Optics Valley Pedestrian Street and Wushang Dream Plaza near Baotong Temple before the Yellow Crane Tower finale. The approach is grounded in Snake Hill and the Yangtze bridge area. See [Wuhan geography sources](WUHAN_GEOGRAPHY.md). Relocated city exchanges are playable and optional.
