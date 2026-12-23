///|
/// Exact authored critter ramps for materials whose six-stop palette bank had
/// lost distinction when sampled into five generic neutral steps.
fn vfx_critter_hex5(a : String, b : String, c : String, d : String, e : String) -> FixedArray[Int32] {
  FixedArray::from_array([
    dsl_parse_hex_string(a), dsl_parse_hex_string(b), dsl_parse_hex_string(c),
    dsl_parse_hex_string(d), dsl_parse_hex_string(e),
  ])
}

///|
fn vfx_apply_critter_exact_palettes(palettes : Array[FixedArray[FixedArray[Int32]]]) -> Unit {
  // Bat: C[0..6] plus eye E[1] at material5 stop1 and E[0] at stop0.
  let bat = palettes[0]
  let c0 = dsl_parse_hex_string("#0c0912")
  bat[0][0] = c0
  bat[1] = vfx_critter_hex5("#1f1629", "#1f1629", "#382645", "#5b3f66", "#866089")
  bat[2] = vfx_critter_hex5("#382645", "#382645", "#382645", "#5b3f66", "#5b3f66")
  bat[3] = vfx_critter_hex5("#5b3f66", "#5b3f66", "#5b3f66", "#866089", "#866089")
  bat[4] = vfx_critter_hex5("#866089", "#866089", "#866089", "#866089", "#e8cfe0")
  bat[5] = vfx_critter_hex5("#8a1020", "#ff3b30", "#b88fb0", "#b88fb0", "#b88fb0")

  // Bird: C blue ramp, Br breast ramp, beak tones and white/C6 eye glint.
  let bird = palettes[1]
  bird[0][0] = dsl_parse_hex_string("#0a0e1e")
  bird[1] = vfx_critter_hex5("#18244a", "#18244a", "#18244a", "#18244a", "#18244a")
  bird[2] = vfx_critter_hex5("#24407a", "#24407a", "#24407a", "#3466aa", "#3466aa")
  bird[3] = vfx_critter_hex5("#f0b030", "#a86a18", "#f0b030", "#a86a18", "#f0b030")
  bird[4] = vfx_critter_hex5("#3466aa", "#5a94d4", "#5a94d4", "#5a94d4", "#9cc8f0")
  bird[5] = vfx_critter_hex5("#4a1a0e", "#a8441c", "#e8783a", "#ffb070", "#eaf6ff")

  // Butterfly: C wing ramp, white C6, spotted gold ramp and pale highlight.
  let butterfly = palettes[2]
  butterfly[1] = vfx_critter_hex5("#0b0f24", "#16224f", "#16224f", "#16224f", "#16224f")
  butterfly[2] = vfx_critter_hex5("#1f3f8a", "#1f3f8a", "#1f3f8a", "#1f3f8a", "#1f3f8a")
  butterfly[3] = vfx_critter_hex5("#2f74c8", "#2f74c8", "#2f74c8", "#2f74c8", "#2f74c8")
  butterfly[4] = vfx_critter_hex5("#4fb4f0", "#4fb4f0", "#4fb4f0", "#a0e6ff", "#ffffff")
  butterfly[5] = vfx_critter_hex5("#3a1a08", "#c8641a", "#ffb43c", "#fff0b0", "#fff0b0")

  // Eyeball: C sclera, Fl flesh lids, I green iris, VEIN red threads.
  let eye = palettes[3]
  eye[1] = vfx_critter_hex5("#2a1420", "#4a1a2c", "#7c2c40", "#b04a58", "#e07a80")
  eye[2] = vfx_critter_hex5("#e07a80", "#b07078", "#b07078", "#b07078", "#b07078")
  eye[3] = vfx_critter_hex5("#c42a3a", "#ce6b70", "#dcbcb4", "#f4e9de", "#ffffff")
  eye[4] = vfx_critter_hex5("#f4e9de", "#f4e9de", "#f4e9de", "#ffffff", "#ffffff")
  eye[5] = vfx_critter_hex5("#0c2a14", "#1f6a2a", "#3fae3a", "#9be05a", "#e8ffb0")

  // Fish school: C[0..6] ocean ramp, stripe Sp[0..2] on material5, bubble
  // highlight C6 and shade C3 on material4/3.
  let fish = palettes[4]
  fish[0] = vfx_critter_hex5("#0a1a2a", "#123552", "#1d5a7e", "#2f8aa8", "#62bccc")
  fish[1] = vfx_critter_hex5("#123552", "#123552", "#123552", "#123552", "#123552")
  fish[2] = vfx_critter_hex5("#1d5a7e", "#1d5a7e", "#2f8aa8", "#bfe8e6", "#62bccc")
  fish[3] = vfx_critter_hex5("#62bccc", "#2f8aa8", "#62bccc", "#2f8aa8", "#2f8aa8")
  fish[4] = vfx_critter_hex5("#bfe8e6", "#bfe8e6", "#bfe8e6", "#62bccc", "#f4fff8")
  fish[5] = vfx_critter_hex5("#5a1e14", "#d8582a", "#ffa04a", "#ffa04a", "#d8582a")

  // Flying skull: nine-step fire ramp (materials 4/5), seven-step bone ramp
  // (materials 2/3), warm/rim crown mixes (material1) and socket/outline tones.
  let skull = palettes[5]
  let sk_b0 = dsl_parse_hex_string("#1a1114")
  let sk_b1 = dsl_parse_hex_string("#3e2b2a")
  let sk_b2 = dsl_parse_hex_string("#6b5144")
  let sk_b5 = dsl_parse_hex_string("#efe2bf")
  let sk_b6 = dsl_parse_hex_string("#fffaea")
  let sk_f1 = dsl_parse_hex_string("#8a1f17")
  let sk_f2 = dsl_parse_hex_string("#c9281f")
  let sk_f3 = dsl_parse_hex_string("#f2561d")
  let sk_f4 = dsl_parse_hex_string("#ff8a2a")
  let sk_f5 = dsl_parse_hex_string("#ffc23d")
  let sk_f6 = dsl_parse_hex_string("#ffe26b")
  let sk_f7 = dsl_parse_hex_string("#fff3a6")
  let sk_f8 = dsl_parse_hex_string("#ffffff")
  let sk_socket = dsl_parse_hex_string("#120a0c")
  skull[0] = FixedArray::from_array([sk_socket, mix(sk_socket, sk_f3, 0.5), mix(sk_b0, sk_f1, 0.75), sk_b0, sk_b0])
  skull[1] = FixedArray::from_array([sk_b1, sk_b2, sk_b1, mix(sk_b6, sk_f6, 0.45), mix(sk_b5, sk_f5, 0.3)])
  skull[2] = vfx_critter_hex5("#3e2b2a", "#6b5144", "#9e8467", "#9e8467", "#cdb892")
  skull[3] = vfx_critter_hex5("#3e2b2a", "#6b5144", "#9e8467", "#efe2bf", "#cdb892")
  skull[4] = vfx_critter_hex5("#8a1f17", "#c9281f", "#ff8a2a", "#f2561d", "#ffc23d")
  skull[5] = FixedArray::from_array([
    mix(dsl_parse_hex_string("#5b5566"), sk_f2, 0.3), mix(sk_b2, sk_f4, 0.55), sk_f6, sk_f7, sk_f8,
  ])

  // Frog: C body ramp, Bl belly ramp, eye tones, tongue, fly, wings and grit.
  let frog = palettes[6]
  frog[0] = vfx_critter_hex5("#0a160c", "#ffd860", "#141018", "#0a160c", "#0a160c")
  frog[1] = vfx_critter_hex5("#3a2a08", "#8a7f92", "#256024", "#256024", "#256024")
  frog[2] = vfx_critter_hex5("#256024", "#256024", "#c89420", "#3a8a2e", "#62b440")
  frog[3] = vfx_critter_hex5("#3a8a2e", "#3a8a2e", "#5e5a24", "#bdb45a", "#62b440")
  frog[4] = vfx_critter_hex5("#62b440", "#c8d0e0", "#e8ffc0", "#efe9a8", "#a8e070")
  frog[5] = vfx_critter_hex5("#e8607a", "#8f424e", "#6a6074", "#9a90a4", "#e8607a")

  // Ghost: each material bank holds one authored C ramp step. The sheet and
  // face address C0..C6 through material1 stop0..2, material2..5 stops.
  let ghost = palettes[7]
  ghost[1] = vfx_critter_hex5("#10142a", "#232c52", "#3e4f86", "#3e4f86", "#3e4f86")
  ghost[2] = vfx_critter_hex5("#6b84bb", "#6b84bb", "#6b84bb", "#6b84bb", "#6b84bb")
  ghost[3] = vfx_critter_hex5("#a3b8e2", "#a3b8e2", "#a3b8e2", "#a3b8e2", "#a3b8e2")
  ghost[4] = vfx_critter_hex5("#d8e4ff", "#d8e4ff", "#d8e4ff", "#d8e4ff", "#d8e4ff")
  ghost[5] = vfx_critter_hex5("#ffffff", "#ffffff", "#ffffff", "#ffffff", "#ffffff")

  // Slime: C[0..6] where body uses material2 stop2=C3, material3 stop2=C4,
  // material3 stop4=C5, material4 stop4=C6 and shadow material2 stop0=C2.
  let slime = palettes[9]
  slime[1] = vfx_critter_hex5("#061412", "#0b2f2b", "#0b2f2b", "#0b2f2b", "#0b2f2b")
  slime[2] = vfx_critter_hex5("#12594a", "#12594a", "#1f8f4f", "#1f8f4f", "#1f8f4f")
  slime[3] = vfx_critter_hex5("#1f8f4f", "#47c752", "#47c752", "#47c752", "#a6f06a")
  slime[4] = vfx_critter_hex5("#a6f06a", "#a6f06a", "#a6f06a", "#a6f06a", "#f0ffd2")
  slime[5] = vfx_critter_hex5("#a6f06a", "#a6f06a", "#a6f06a", "#f0ffd2", "#f0ffd2")

  // Jellyfish: C[0..7] violet ramp plus G[0..3] cyan glow ramp. Material5 is
  // the dedicated glow/white bank (gloss, bubbles, stinging cells, lamps).
  let jelly = palettes[8]
  jelly[1] = vfx_critter_hex5("#140b2b", "#1f7fa8", "#1f7fa8", "#1f7fa8", "#1f7fa8")
  jelly[2] = vfx_critter_hex5("#4b2386", "#2a1650", "#7a3cb8", "#7a3cb8", "#b066e0")
  jelly[3] = vfx_critter_hex5("#b066e0", "#b066e0", "#b066e0", "#b066e0", "#e09cf5")
  jelly[4] = vfx_critter_hex5("#ffd6ff", "#ffd6ff", "#ffd6ff", "#ffd6ff", "#ffd6ff")
  jelly[5] = vfx_critter_hex5("#ffffff", "#ffffff", "#4fd2e8", "#ffffff", "#b8fbff")

  // Wisp: C[0..6] cold-fire ramp. Heat slots map index -> material4 stop4=C6,
  // material4 stop2=C5, material3 stop2=C4, material2 stop2=C3.
  let wisp = palettes[11]
  wisp[1] = vfx_critter_hex5("#0f3d52", "#0f3d52", "#0f3d52", "#0f3d52", "#0f3d52")
  wisp[2] = vfx_critter_hex5("#14707e", "#14707e", "#1fa8a8", "#1fa8a8", "#1fa8a8")
  wisp[3] = vfx_critter_hex5("#1fa8a8", "#1fa8a8", "#4fe0c8", "#4fe0c8", "#4fe0c8")
  wisp[4] = vfx_critter_hex5("#4fe0c8", "#4fe0c8", "#a8fff0", "#a8fff0", "#ffffff")

  // Snake: C body ramp, Bl belly ramp, tongue and dust.
  let snake = palettes[10]
  snake[1] = vfx_critter_hex5("#081410", "#123a1e", "#123a1e", "#123a1e", "#123a1e")
  snake[2] = vfx_critter_hex5("#1d5e2a", "#1d5e2a", "#2f8a36", "#2f8a36", "#2f8a36")
  snake[3] = vfx_critter_hex5("#2f8a36", "#2f8a36", "#2f8a36", "#2f8a36", "#5cb848")
  snake[4] = vfx_critter_hex5("#4a3a14", "#b08a34", "#f0d878", "#f0d878", "#e8ffc0")
  snake[5] = vfx_critter_hex5("#8a7f92", "#8a7f92", "#e8304a", "#8a7f92", "#e8304a")
}
