# AI Card Art Sample Pack v0.1

Purpose: generate a small visual sample pack for **《三国：逆命》 / 天命劫** before committing to a full card-art pipeline.

This document does not define final commercial assets. It defines prompts, style rules, and review criteria for the first AI card-art test batch.

## Art Direction

Primary direction: **dark-gold mythic warfare**.

Shared style rules:

- Premium hand-painted card art, cinematic Chinese historical fantasy.
- Late Han / Three Kingdoms armor, robes, banners, weapons, campfires, smoke, storm clouds, ritual light.
- Palette: dark iron, antique gold, muted crimson, deep blue, jade green, smoky gray.
- Card use: upper-half card illustration, centered subject, clear silhouette at small size.
- No text, no letters, no UI, no borders, no logos, no watermark.
- Avoid western medieval knights, Japanese samurai styling, modern objects, guns, sci-fi details, distorted hands, warped faces, and random readable marks.

Recommended generation shape:

- Aspect ratio: `4:3` or `3:2`.
- Generate at high resolution, then crop to the card-art window.
- Keep negative prompts active for every image.
- Generate 4 variants per prompt and keep only the strongest 1.

Global negative prompt:

```text
text, letters, Chinese characters, calligraphy, watermark, logo, signature, UI frame, card border, modern objects, guns, sci-fi, western knight, European castle, Japanese samurai, katana, horned helmet, anime, chibi, low detail, blurry, bad anatomy, distorted face, extra fingers, extra limbs, deformed hands
```

## Sample Prompts

### 1. Cao Cao

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Cao Cao as a commanding Wei warlord, mature strategist-general in black iron armor and a deep blue cloak, subtle dragon motif, holding a command tablet, Wei banners behind him, smoky battlefield, cold antique-gold rim light, calculating and authoritative expression. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, late Han dynasty atmosphere, no text, no UI, no border.
```

### 2. Liu Bei

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Liu Bei as a benevolent Shu leader, dignified Han noble-warrior in crimson and jade-green robes with bronze armor, warm antique-gold light, faint qilin motif formed by clouds behind him, loyal banners and refugees suggested in the background, compassionate but resolute expression. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, no text, no UI, no border.
```

### 3. Xiahou Dun

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Xiahou Dun as a fierce one-eyed Wei soul general, scarred veteran in heavy dark iron armor, blade lowered in a defensive stance, storm clouds, black-blue banners, sparks and dust around his feet, heroic and unyielding, no gore. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, no text, no UI, no border.
```

### 4. Guan Yu

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Guan Yu as a legendary Shu soul general, long beard, green robe over bronze armor, massive crescent blade, red-gold war aura, loyal and imposing, battlefield smoke and crimson banners behind him, solemn martial dignity. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, no text, no UI, no border.
```

### 5. Zhuge Liang

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Zhuge Liang as a calm Shu strategist-soul, feather fan, layered scholar robes with subtle armor details, bronze lamps, map table, storm clouds parting behind him, faint star patterns and ritual wind, wise and controlled expression. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, no text, no UI, no border.
```

### 6. Zhang Liao

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Zhang Liao as an elite Wei cavalry soul general, dark armor, blue-black war cloak, spear raised, charging through smoke with cavalry silhouettes behind him, cold gold highlights, disciplined and terrifying momentum. Centered subject, readable silhouette, upper-half trading card composition, premium hand-painted Chinese historical fantasy, no text, no UI, no border.
```

### 7. Qingzhou Soldiers

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Qingzhou soldiers of Wei, disciplined infantry in dark lamellar armor, blue-black banners, shields and spears advancing through dust, war drums and smoky campfires in the background, grounded battlefield realism with mythic lighting. Centered group silhouette, readable at small size, upper-half trading card composition, no text, no UI, no border.
```

### 8. Baier Soldiers

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Baier elite soldiers of Shu, white-feather accents, crimson and jade banners, compact spear formation protecting their lord, bronze armor catching warm gold light, loyal and defensive battlefield energy. Centered group silhouette, readable at small size, upper-half trading card composition, Chinese historical fantasy, no text, no UI, no border.
```

### 9. Yellow Turban Demon Soldiers

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Yellow Turban corrupted soldiers, ragged yellow headscarves, talismans, sickly green and thunder-purple ritual glow, crude spears, smoky battlefield, supernatural pressure without gore, readable enemy swarm silhouette. Centered group composition, upper-half trading card art, Chinese historical fantasy, no text, no UI, no border.
```

### 10. Neutral Crossbowmen

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Neutral strong crossbowmen, Han-era crossbows lined in disciplined ranks, leather and bronze armor, dark battlefield ridge, bolts ready to fire, antique gold sunset through smoke, practical military mood. Centered formation, readable at small size, upper-half trading card composition, Chinese historical fantasy, no text, no UI, no border.
```

### 11. Burning Wuchao

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Burning supply camp at night, grain carts and tents engulfed in controlled flames, soldiers silhouetted in chaos, black smoke, crimson firelight, strategic surprise attack mood, no gore. Dynamic event illustration, readable main fire shape, upper-half trading card composition, Chinese historical fantasy, no text, no UI, no border.
```

### 12. Formations and Stratagems

Use these two prompts to test whether tactics and formations need different visual language.

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Eight Gates Golden Lock Formation, top-down battlefield formation with dark armored troops, bronze banners, ritual dust lines, antique-gold tactical glow, symmetrical but organic military geometry, storm clouds overhead. Readable formation silhouette, upper-half trading card composition, Chinese historical fantasy, no text, no UI, no border.
```

```text
Card-art illustration for a mythic Three Kingdoms roguelike card game, dark-gold mythic warfare style. Peach Garden Unity Formation, Shu soldiers standing in protective oath formation beneath crimson and jade banners, warm gold light, faint peach blossom petals and qilin-shaped clouds, loyal defensive energy, battlefield smoke. Readable formation silhouette, upper-half trading card composition, Chinese historical fantasy, no text, no UI, no border.
```

## Review Checklist

Score each generated image from 1 to 5:

- Style consistency: does it match dark-gold mythic warfare?
- Three Kingdoms fit: does it avoid western or Japanese fantasy drift?
- Card readability: is the subject clear when shrunk into the card-art window?
- AI artifact control: are hands, faces, weapons, banners, and anatomy usable?
- Expansion potential: can this style support original, god, and ghost variants?

Reject any image with:

- Readable text, watermark, logo, or UI-like frame.
- Modern objects, guns, western knights, samurai armor, or katana.
- Severe facial distortion, broken anatomy, or extra limbs.
- Composition that only works as a large wallpaper and fails as card art.

## Style Anchors

After the first batch, select three anchors:

- Best leader/soul portrait.
- Best corps group illustration.
- Best tactic or formation event.

Use those three images as references for any later bulk generation.
