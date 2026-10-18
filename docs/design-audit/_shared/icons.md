# Icons — Lucide (the only glyph source)

Oil draws every icon from the vendored **Lucide** font (`assets/fonts/Lucide.ttf`, `lucide_icons_flutter` 3.1.20) through `AppIcons` (`lib/app/theme/app_icons.dart`). In a variant, use `<i class="i">&#xHEX;</i>`. **Size icons in px** (not rem) and give tap targets ≥ 48×48px.

## In `AppIcons` today — prefer these, map by meaning

| meaning | glyph | hex | HTML | notes |
|---|---|---|---|---|
| home | &#xe0f5; | `e0f5` | `<i class="i">&#xe0f5;</i>` |  |
| sales | &#xe3d3; | `e3d3` | `<i class="i">&#xe3d3;</i>` |  |
| products | &#xe129; | `e129` | `<i class="i">&#xe129;</i>` |  |
| debts | &#xe204; | `e204` | `<i class="i">&#xe204;</i>` |  |
| settings | &#xe29a; | `e29a` | `<i class="i">&#xe29a;</i>` |  |
| customers | &#xe1a4; | `e1a4` | `<i class="i">&#xe1a4;</i>` |  |
| backup | &#xe088; | `e088` | `<i class="i">&#xe088;</i>` |  |
| spreadsheet | &#xe326; | `e326` | `<i class="i">&#xe326;</i>` |  |
| warning | &#xe193; | `e193` | `<i class="i">&#xe193;</i>` |  |
| restore | &#xe148; | `e148` | `<i class="i">&#xe148;</i>` |  |
| share | &#xe156; | `e156` | `<i class="i">&#xe156;</i>` |  |
| print | &#xe141; | `e141` | `<i class="i">&#xe141;</i>` |  |
| phone | &#xe133; | `e133` | `<i class="i">&#xe133;</i>` |  |
| back | &#xe06e; | `e06e` | `<i class="i">&#xe06e;</i>` | mirror |
| forward | &#xe06f; | `e06f` | `<i class="i">&#xe06f;</i>` | mirror |
| add | &#xe13d; | `e13d` | `<i class="i">&#xe13d;</i>` |  |
| remove | &#xe11c; | `e11c` | `<i class="i">&#xe11c;</i>` |  |
| close | &#xe1b2; | `e1b2` | `<i class="i">&#xe1b2;</i>` |  |
| search | &#xe151; | `e151` | `<i class="i">&#xe151;</i>` |  |
| success | &#xe226; | `e226` | `<i class="i">&#xe226;</i>` |  |
| error | &#xe077; | `e077` | `<i class="i">&#xe077;</i>` |  |
| empty | &#xe0f7; | `e0f7` | `<i class="i">&#xe0f7;</i>` |  |
| edit | &#xe1f9; | `e1f9` | `<i class="i">&#xe1f9;</i>` |  |
| collapse | &#xe070; | `e070` | `<i class="i">&#xe070;</i>` |  |
| expand | &#xe06d; | `e06d` | `<i class="i">&#xe06d;</i>` |  |

`back`/`forward` set `matchTextDirection:true` in Flutter (they mirror under RTL). In HTML, a chevron that points "back" must point **right** in this RTL UI — use `chevron-right` for back, `chevron-left` for forward.

## Also available in Lucide (add to `AppIcons` if a winner uses one)

These are NOT in `AppIcons` yet but exist in the vendored font, so they render. If a winning variant relies on one, note it in the decision as a new `AppIcons` entry (codepoint from `lucide_icons_flutter`'s `codepoints.json`).

| name | glyph | hex | HTML |
|---|---|---|---|
| droplet | &#xe0b4; | `e0b4` | `<i class="i">&#xe0b4;</i>` |
| droplets | &#xe0b5; | `e0b5` | `<i class="i">&#xe0b5;</i>` |
| fuel | &#xe2af; | `e2af` | `<i class="i">&#xe2af;</i>` |
| package | &#xe129; | `e129` | `<i class="i">&#xe129;</i>` |
| boxes | &#xe2d0; | `e2d0` | `<i class="i">&#xe2d0;</i>` |
| wallet | &#xe204; | `e204` | `<i class="i">&#xe204;</i>` |
| banknote | &#xe052; | `e052` | `<i class="i">&#xe052;</i>` |
| coins | &#xe097; | `e097` | `<i class="i">&#xe097;</i>` |
| hand-coins | &#xe5b8; | `e5b8` | `<i class="i">&#xe5b8;</i>` |
| receipt | &#xe3d3; | `e3d3` | `<i class="i">&#xe3d3;</i>` |
| calendar | &#xe063; | `e063` | `<i class="i">&#xe063;</i>` |
| calendar-days | &#xe2b9; | `e2b9` | `<i class="i">&#xe2b9;</i>` |
| clock | &#xe087; | `e087` | `<i class="i">&#xe087;</i>` |
| trending-up | &#xe191; | `e191` | `<i class="i">&#xe191;</i>` |
| trending-down | &#xe190; | `e190` | `<i class="i">&#xe190;</i>` |
| arrow-up | &#xe04a; | `e04a` | `<i class="i">&#xe04a;</i>` |
| arrow-down | &#xe042; | `e042` | `<i class="i">&#xe042;</i>` |
| chevron-down | &#xe06d; | `e06d` | `<i class="i">&#xe06d;</i>` |
| chevron-up | &#xe070; | `e070` | `<i class="i">&#xe070;</i>` |
| chevron-left | &#xe06e; | `e06e` | `<i class="i">&#xe06e;</i>` |
| chevron-right | &#xe06f; | `e06f` | `<i class="i">&#xe06f;</i>` |
| trash-2 | &#xe18e; | `e18e` | `<i class="i">&#xe18e;</i>` |
| pencil | &#xe1f9; | `e1f9` | `<i class="i">&#xe1f9;</i>` |
| plus | &#xe13d; | `e13d` | `<i class="i">&#xe13d;</i>` |
| minus | &#xe11c; | `e11c` | `<i class="i">&#xe11c;</i>` |
| check | &#xe06c; | `e06c` | `<i class="i">&#xe06c;</i>` |
| check-check | &#xe38e; | `e38e` | `<i class="i">&#xe38e;</i>` |
| circle-check | &#xe226; | `e226` | `<i class="i">&#xe226;</i>` |
| circle-alert | &#xe077; | `e077` | `<i class="i">&#xe077;</i>` |
| triangle-alert | &#xe193; | `e193` | `<i class="i">&#xe193;</i>` |
| info | &#xe0f9; | `e0f9` | `<i class="i">&#xe0f9;</i>` |
| x | &#xe1b2; | `e1b2` | `<i class="i">&#xe1b2;</i>` |
| filter | &#xe0dc; | `e0dc` | `<i class="i">&#xe0dc;</i>` |
| sliders-horizontal | &#xe29a; | `e29a` | `<i class="i">&#xe29a;</i>` |
| list | &#xe106; | `e106` | `<i class="i">&#xe106;</i>` |
| layout-grid | &#xe0ff; | `e0ff` | `<i class="i">&#xe0ff;</i>` |
| store | &#xe3e4; | `e3e4` | `<i class="i">&#xe3e4;</i>` |
| user | &#xe19f; | `e19f` | `<i class="i">&#xe19f;</i>` |
| users | &#xe1a4; | `e1a4` | `<i class="i">&#xe1a4;</i>` |
| phone-call | &#xe134; | `e134` | `<i class="i">&#xe134;</i>` |
| message-circle | &#xe116; | `e116` | `<i class="i">&#xe116;</i>` |
| send | &#xe152; | `e152` | `<i class="i">&#xe152;</i>` |
| share-2 | &#xe156; | `e156` | `<i class="i">&#xe156;</i>` |
| printer | &#xe141; | `e141` | `<i class="i">&#xe141;</i>` |
| file-spreadsheet | &#xe326; | `e326` | `<i class="i">&#xe326;</i>` |
| file-text | &#xe0cc; | `e0cc` | `<i class="i">&#xe0cc;</i>` |
| cloud-upload | &#xe091; | `e091` | `<i class="i">&#xe091;</i>` |
| cloud-download | &#xe089; | `e089` | `<i class="i">&#xe089;</i>` |
| database | &#xe0ad; | `e0ad` | `<i class="i">&#xe0ad;</i>` |
| refresh-cw | &#xe145; | `e145` | `<i class="i">&#xe145;</i>` |
| rotate-ccw | &#xe148; | `e148` | `<i class="i">&#xe148;</i>` |
| shopping-cart | &#xe15c; | `e15c` | `<i class="i">&#xe15c;</i>` |
| shopping-bag | &#xe15b; | `e15b` | `<i class="i">&#xe15b;</i>` |
| tag | &#xe17f; | `e17f` | `<i class="i">&#xe17f;</i>` |
| tags | &#xe35c; | `e35c` | `<i class="i">&#xe35c;</i>` |
| percent | &#xe132; | `e132` | `<i class="i">&#xe132;</i>` |
| scale | &#xe212; | `e212` | `<i class="i">&#xe212;</i>` |
| gauge | &#xe1bf; | `e1bf` | `<i class="i">&#xe1bf;</i>` |
| bell | &#xe059; | `e059` | `<i class="i">&#xe059;</i>` |
| ellipsis | &#xe0b6; | `e0b6` | `<i class="i">&#xe0b6;</i>` |
| ellipsis-vertical | &#xe0b7; | `e0b7` | `<i class="i">&#xe0b7;</i>` |
| circle-plus | &#xe081; | `e081` | `<i class="i">&#xe081;</i>` |
| square-pen | &#xe172; | `e172` | `<i class="i">&#xe172;</i>` |
| piggy-bank | &#xe13a; | `e13a` | `<i class="i">&#xe13a;</i>` |
| calculator | &#xe1bc; | `e1bc` | `<i class="i">&#xe1bc;</i>` |

**Do not invent codepoints.** Only glyphs from this file render; anything else shows as a tofu box. If you need a glyph not listed, check `codepoints.json` in `lucide_icons_flutter-3.1.20` and verify it in a render before relying on it.
