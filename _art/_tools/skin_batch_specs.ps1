# The skins skin_batch.ps1 makes. hero = yml name, key = asset key (display name, lowercased, no spaces).
# armor = chest, legs, boots (r,g,b). rules = recolour rules (see skin_batch.ps1). Optional: headBase (a different
# head model to start from), weapon (Blades of Majestica model + optional recolour rules), stars (starfield density on
# the head), cross (borrowed models), visuals (ability_visuals yml, indented 4).

$CRYO_FROST = @'
    ability_visuals:
      primary:
        aoe:
          center_visual:
            particle: {0}
        visuals:
          projectile_visual:
            particle: {1}
      secondary:
        visuals:
          cone_visual:
            particles:
            - particle: {2}
            - particle: DUST
              color: "{3}"
            - particle: DUST
              color: "{4}"
            - particle: {5}
      smash:
        visuals:
          aura_visual:
            particle: {6}
      passive_sneak:
        anchor_visual:
          particle: {7}
        aura_visual:
          particle: {6}
'@

$SKINS = @(
    # ================================================================ the named ones
    @{ hero = 'cryomancer'; key = 'cryomancer'; id = 'sakuramancer'; name = 'Sakuramancer'; rarity = 'legendary'
       armor = @('245,170,200', '226,120,168', '110,66,58')
       headBase = 'cryomancer/cryomancermshead'
       rules = @(@{ h = @(170, 270); hue = 335; keep = 215; sat = 0.8; light = 0.08 }, @{ h = @(0, 60); hue = 44; keep = 30 })
       weapon = @{ name = 'floral_longsword'; rules = @(@{ h = @(165, 215); hue = 335; keep = 190; sat = 0.85; light = 0.1 }, @{ h = @(330, 20); hue = 330; sat = 0.75; light = 0.2 }) }
       visuals = ($CRYO_FROST -f 'CHERRY_LEAVES', 'CHERRY_LEAVES', 'CHERRY_LEAVES', '#F7B7D2', '#FFE4EF', 'SPORE_BLOSSOM_AIR', 'CHERRY_LEAVES', 'SPORE_BLOSSOM_AIR') }
    @{ hero = 'cryomancer'; key = 'cryomancer'; id = 'stormmancer'; name = 'Stormmancer'; rarity = 'legendary'
       armor = @('48,46,96', '30,30,62', '250,214,40')
       headBase = 'cryomancer/cryomancermshead'
       rules = @(@{ h = @(170, 270); hue = 238; keep = 215; sat = 0.6; light = -0.08 }, @{ h = @(0, 60); hue = 54; keep = 30; setSat = 1.0; light = 0.06 })
       weapon = @{ name = 'stormbringer' }
       visuals = ($CRYO_FROST -f 'ELECTRIC_SPARK', 'ELECTRIC_SPARK', 'ELECTRIC_SPARK', '#FFE14A', '#8FA6FF', 'CLOUD', 'ELECTRIC_SPARK', 'WAX_OFF') }
    @{ hero = 'voidcrawler'; key = 'voidcrawler'; id = 'astral'; name = 'Astral Crawler'; rarity = 'legendary'
       armor = @('70,24,110', '28,10,48', '210,70,210')
       rules = @(@{ h = @(170, 275); hue = 285; keep = 220; sat = 1.1 }, @{ s = @(0, 0.12); l = @(0, 0.5); hue = 270; setSat = 0.35 })
       stars = 0.05
       weapon = @{ name = 'edgeoftheastralplane' }
       visuals = @'
    ability_visuals:
      secondary:
        boom_visual:
          particle: REVERSE_PORTAL
'@ }
    @{ hero = 'greenhood'; key = 'greenhood'; id = 'darkarcher'; name = 'Dark Archer'; rarity = 'legendary'
       armor = @('30,30,32', '18,18,20', '30,30,32')
       rules = @(@{ h = @(55, 205); setSat = 0.05; lmul = 0.42 })   # hood, suit and the eye mask all black
       visuals = @'
    ability_visuals:
      secondary:
        visuals:
          arm_visual:
            particles:
            - particle: LARGE_SMOKE
              count: 1
            - particle: DUST
              color: "#8B1A1A"
              size: 0.9
          armed_visual:
            particles:
            - particle: SMOKE
              count: 2
              spread: 0.25
            - particle: DUST
              color: "#8B1A1A"
              size: 0.6
              spread: 0.15
          trail_visual:
            particles:
            - particle: SMOKE
              count: 1
            - particle: DUST
              color: "#2A2A2E"
              size: 0.8
              spread: 0.05
          hit_visual:
            particles:
            - particle: LARGE_SMOKE
              count: 1
              speed: 0.05
            - particle: DUST
              color: "#8B1A1A"
              size: 1.0
'@ }
    @{ hero = 'bug'; key = 'bug'; id = 'voidknight'; name = 'Void Knight'; rarity = 'legendary'
       armor = @('22,22,26', '14,14,16', '22,22,26')
       rules = @(@{ s = @(0, 0.25); invert = $true })
       visuals = @'
    ability_visuals:
      secondary:
        forms:
          up:
            visuals:
              cone_visual:
                particles:
                - particle: DUST
                  color: "#101014"
                - particle: DUST
                  color: "#2A2A30"
                - particle: SQUID_INK
                - particle: LARGE_SMOKE
          down:
            shockwave:
              visuals:
                wave_visual:
                  particles:
                  - particle: DUST
                    color: "#101014"
                  - particle: DUST
                    color: "#2A2A30"
                  - particle: SQUID_INK
      smash:
        visuals:
          aura_visual:
            particle: SQUID_INK
'@ }

    # ================================================================ a recolour for every other hero
    @{ hero = 'aquaman'; key = 'aquaman'; id = 'oceanmaster'; name = 'Ocean Master'; rarity = 'normal'; armor = @('96,40,130', '40,110,64', '40,110,64')
       rules = @(@{ h = @(18, 48); s = @(0.3, 1); l = @(0, 0.52); setSat = 0.05; lmul = 0.85; light = 0.28 }, @{ h = @(48, 62); s = @(0.3, 1); setSat = 0.06; light = 0.12 }) }   # hair + beard -> silver-white, gold trident -> silver
    @{ hero = 'botmon'; key = 'botmon'; id = 'purpleknight'; name = 'Purple Knight'; rarity = 'normal'; armor = @('58,34,92', '34,20,56', '58,34,92')
       rules = @(@{ h = @(160, 240); hue = 272; keep = 200; light = 0.1 }) }
    @{ hero = 'bulk'; key = 'bulk'; id = 'greybulk'; name = 'Grey Bulk'; rarity = 'normal'; armor = @('112,112,118', '70,64,90', '112,112,118')
       rules = @(@{ h = @(65, 175); setSat = 0.05; light = 0.04 }) }
    @{ hero = 'cakemonster'; key = 'cakemonster'; id = 'matcha'; name = 'Matcha Cake'; rarity = 'normal'; armor = @('150,190,90', '110,150,60', '240,238,222')
       rules = @(@{ h = @(8, 48); hue = 92; keep = 28; sat = 0.75 }) }
    @{ hero = 'crossbone'; key = 'crossbone'; id = 'ghostpirate'; name = 'Ghost Pirate'; rarity = 'normal'; armor = @('60,130,110', '30,70,62', '60,130,110')
       rules = @(@{ h = @(335, 20); hue = 165; sat = 0.8 }, @{ s = @(0, 0.15); l = @(0.55, 1); hue = 150; setSat = 0.35 }) }
    @{ hero = 'flush'; key = 'flush'; id = 'reverse'; name = 'Reverse Flush'; rarity = 'normal'; armor = @('232,200,40', '196,30,30', '196,30,30')
       rules = @(@{ h = @(330, 22); hue = 52; keep = 0 }, @{ h = @(36, 70); hue = 2; keep = 52 }) }
    @{ hero = 'gravyjones'; key = 'gravyjones'; id = 'abyssal'; name = 'Abyssal Jones'; rarity = 'normal'; armor = @('40,44,110', '22,24,64', '40,44,110')
       rules = @(@{ h = @(35, 100); hue = 248; keep = 60; sat = 0.85 }) }
    @{ hero = 'karakot'; key = 'karakot'; id = 'turles'; name = 'Turles'; rarity = 'normal'; armor = @('62,52,48', '26,26,32', '222,222,222')
       rules = @(@{ h = @(5, 38); s = @(0.18, 0.85); l = @(0.3, 0.95); lmul = 0.64; sat = 0.9 }) }   # skin tanned dark
    @{ hero = 'marauder'; key = 'marauder'; id = 'crimsonlord'; name = 'Crimson Lord'; rarity = 'normal'; armor = @('120,16,22', '40,10,12', '120,16,22')
       rules = @(@{ s = @(0, 0.15); l = @(0.04, 0.6); hue = 356; setSat = 0.6 }, @{ h = @(180, 265); hue = 0; keep = 220 }) }
    @{ hero = 'mrmonster'; key = 'mrmonster'; id = 'minty'; name = 'Minty Monster'; rarity = 'normal'; armor = @('90,200,170', '50,140,120', '90,200,170')
       rules = @(@{ h = @(290, 12); hue = 162; keep = 330 }) }
    @{ hero = 'pochita'; key = 'pokita'; id = 'toxic'; name = 'Toxic Pokita'; rarity = 'normal'; armor = @('120,200,40', '25,25,25', '25,25,25')
       rules = @(@{ h = @(8, 45); hue = 96; keep = 26 }) }
    @{ hero = 'pug'; key = 'pug'; id = 'blackpug'; name = 'Black Pug'; rarity = 'normal'; armor = @('34,32,32', '24,22,22', '34,32,32')
       rules = @(@{ h = @(12, 50); s = @(0.12, 1); setSat = 0.05; lmul = 0.38 }) }
    @{ hero = 'punishgers'; key = 'punishgers'; id = 'bloodskull'; name = 'Blood Skull'; rarity = 'normal'; armor = @('22,22,26', '16,16,20', '120,12,12')
       rules = @(@{ s = @(0, 0.15); l = @(0.68, 1); hue = 0; setSat = 0.75; lmul = 0.62 }) }
    @{ hero = 'railgunner'; key = 'railgunner'; id = 'goldengoose'; name = 'Golden Goose'; rarity = 'normal'; armor = @('240,200,60', '200,150,40', '240,200,60')
       rules = @(@{ h = @(335, 22); hue = 46; keep = 0; sat = 0.9; light = 0.08 }) }
    @{ hero = 'redpool'; key = 'redpool'; id = 'xforce'; name = 'X-Force'; rarity = 'normal'; armor = @('62,62,68', '36,36,40', '62,62,68')
       rules = @(@{ h = @(328, 25); setSat = 0.04; lmul = 0.48 })
       cross = @(@{ file = 'stone.json'; from = 'skullfire_grenade_default'; to = 'skullfire_grenade_xforce' }) }
    @{ hero = 'sgt'; key = 'sgt'; id = 'desertops'; name = 'Desert Ops'; rarity = 'normal'; armor = @('190,160,110', '120,110,70', '90,70,50')
       rules = @(@{ h = @(335, 22); hue = 36; sat = 0.5; light = 0.08 }, @{ h = @(190, 255); hue = 84; sat = 0.45 }) }
    @{ hero = 'shoop'; key = 'shoop'; id = 'grape'; name = 'Grape Shoop'; rarity = 'normal'; armor = @('110,50,150', '70,30,100', '110,50,150')
       rules = @(@{ h = @(75, 165); hue = 280; keep = 120 }) }
    @{ hero = 'shorn'; key = 'shorn'; id = 'blacksheep'; name = 'Black Sheep'; rarity = 'normal'; armor = @('36,34,36', '24,22,24', '36,34,36')
       rules = @(@{ s = @(0.18, 1); setSat = 0.06; lmul = 0.4 }) }
    @{ hero = 'skullfire'; key = 'skullfire'; id = 'soulfire'; name = 'Soulfire'; rarity = 'normal'; armor = @('40,150,170', '20,60,80', '40,150,170')
       rules = @(@{ h = @(0, 62); dh = 168 }) }
    @{ hero = 'spooderman'; key = 'spooderman'; id = 'miles'; name = 'Miles'; rarity = 'normal'; armor = @('28,28,32', '28,28,32', '200,24,30')
       rules = @(@{ h = @(330, 22); s = @(0.35, 1); setSat = 0.04; lmul = 0.22 }, @{ h = @(195, 260); s = @(0.25, 1); setSat = 0.04; lmul = 0.22 }, @{ s = @(0, 0.2); l = @(0, 0.3); hue = 358; setSat = 0.85; light = 0.32 }) }
    @{ hero = 'tinman'; key = 'tinman'; id = 'golden'; name = 'Golden Tinman'; rarity = 'normal'; armor = @('230,190,60', '200,160,40', '230,190,60')
       rules = @(@{ s = @(0, 1); l = @(0.06, 0.97); hue = 44; setSat = 0.68; light = 0.04 }) }   # all plated gold
    @{ hero = 'tinmanator'; key = 'tinmanator'; id = 'endoskeleton'; name = 'Endoskeleton'; rarity = 'normal'; armor = @('160,160,170', '90,90,100', '160,160,170')
       rules = @(@{ h = @(4, 42); s = @(0.15, 1); l = @(0.2, 0.95); setSat = 0.04; light = 0.05 }) }
    @{ hero = 'shiv'; key = 'shiv'; id = 'crimson'; name = 'Crimson Shiv'; rarity = 'normal'; armor = @('124,16,26', '30,10,16', '124,16,26')
       rules = @(@{ s = @(0, 0.2); l = @(0.3, 1); hue = 356; setSat = 0.65; lmul = 0.8 }) }
    @{ hero = 'blud'; key = 'blud'; id = 'frostbite'; name = 'Frostbite'; rarity = 'normal'; armor = @('60,140,220', '20,40,80', '60,140,220'); rules = @() }
    @{ hero = 'charkole'; key = 'charkole'; id = 'ashen'; name = 'Ashen'; rarity = 'normal'; armor = @('120,120,126', '70,70,76', '200,200,206'); rules = @() }
    @{ hero = 'sato'; key = 'sato'; id = 'crimson'; name = 'Crimson Sato'; rarity = 'normal'; armor = @('150,20,30', '40,10,16', '150,20,30'); rules = @() }
)
