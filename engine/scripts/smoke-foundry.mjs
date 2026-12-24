// Raw Art, Creature and VFX golden smoke checks.
import { nativeSurfacePixels } from './raw-test-utils.mjs';
import { createRawArtApi, createRawCreatureApi, createRawVfxApi } from './raw-foundry-api.mjs';
import { hashBytes } from './smoke-utils.mjs';

export function runFoundrySmoke(instance) {
  const { raw, memory } = instance;
  const art = createRawArtApi(instance);
  const creatureApi = createRawCreatureApi(instance);
  const vfx = createRawVfxApi(instance);
  const artGolden = [
    ['d95837a7', '008618b0'],
    ['59f92452', '383f0f7b'],
    ['d0dd53e0', '68271d56'],
  ];
  for (let profile = 0; profile < artGolden.length; profile++) {
    art.render(profile, 6, 0);
    const size = art.size();
    const indices = art.indices();
    const pixels = art.pixels();
    const palette = art.palette();
    if (size.width !== 256 || size.height !== 224) throw new Error(`art p${[16, 32, 64][profile]}: wrong size`);
    if (indices.length !== 256 * 224 || pixels.length !== 256 * 224 * 4) throw new Error('art buffer length failed');
    if (palette.length !== [16, 32, 64][profile]) throw new Error('art palette length failed');
    const indexHash = hashBytes(indices);
    const rgbaHash = hashBytes(pixels);
    if (indexHash !== artGolden[profile][0] || rgbaHash !== artGolden[profile][1]) {
      throw new Error(`art p${[16, 32, 64][profile]} golden: ${indexHash}/${rgbaHash} != ${artGolden[profile].join('/')}`);
    }
    const colors = new Set();
    for (let i = 0; i < pixels.length; i += 4) colors.add((pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2]);
    if (colors.size > palette.length) throw new Error('art color budget failed');
    art.render(profile, 6, 98765);
    if (hashBytes(art.indices()) !== indexHash || hashBytes(art.pixels()) !== rgbaHash) {
      throw new Error('art static tick/cache determinism failed');
    }
  }
  console.log('INDEXED ART OK: 16/32/64 hero goldens, palette budgets and static cache');

  const animatedArtGolden = [
    ['a23b37b5', 'c6fec03c', 'e3eb26d6', '7efadba6'],
    ['554f3845', 'feebd1d2', 'e24974bb', '60fc6dda'],
    ['476a723f', '35677497', '4ce1cfae', '82d73eb7'],
  ];
  for (let profile = 0; profile < animatedArtGolden.length; profile++) {
    const expected = animatedArtGolden[profile];
    for (const [timeMs, offset] of [[0, 0], [1000, 2]]) {
      art.render(profile, 14, timeMs);
      const indexHash = hashBytes(art.indices());
      const rgbaHash = hashBytes(art.pixels());
      if (indexHash !== expected[offset] || rgbaHash !== expected[offset + 1]) {
        throw new Error(`animated art p${[16, 32, 64][profile]}@${timeMs}: ${indexHash}/${rgbaHash} != ${expected[offset]}/${expected[offset + 1]}`);
      }
      const colors = new Set();
      const pixels = art.pixels();
      for (let i = 0; i < pixels.length; i += 4) colors.add((pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2]);
      if (colors.size > [16, 32, 64][profile]) throw new Error('animated art color budget failed');
    }
    art.render(profile, 14, 0);
    if (hashBytes(art.indices()) !== expected[0] || hashBytes(art.pixels()) !== expected[1]) {
      throw new Error('animated art backward seek failed');
    }
  }
  console.log('ANIMATED ART OK: 12fps tick0/tick12 goldens, palette budgets and backward seek');

  // Creature Foundry: native index/RGBA of every roster creature at its motion
  // clip, the HD quarter-turn re-render, and the four lab cards of the traveler.
  const creatureGolden = [
    ['c7ae6cba', '44cf41c3', '4b460d9e', '8351704d'],
    ['5cf10f20', 'c4358901', 'a9b1b101', '6bc28214'],
    ['7ceeaec5', '82b675e0', 'bdc68b7a', 'b93905eb'],
    ['f4f46af4', '3e68cce7', 'f916b908', '96084a77'],
    ['641a8f31', '7be0b429', '0ef7bdb3', '36c7c010'],
    ['41717e6b', 'e4b05ad6', 'b7c09f8b', 'b6081f13'],
    ['68148752', '7f1d4c91', 'be1fd7bf', 'f678810e'],
    ['7438cc5b', 'a7ee2b1e', 'e360cfe2', 'b338d714'],
    ['b64a85e7', 'a6b48483', '96cf5b13', 'af0c8542'],
    ['47321c60', 'c145979b', 'f1aa7632', '6df43513'],
  ];
  if (creatureApi.count() !== creatureGolden.length) throw new Error('creature roster size changed');
  for (let creature = 0; creature < creatureGolden.length; creature++) {
    const expected = creatureGolden[creature];
    const name = creatureApi.name(creature);
    creatureApi.frame({ creature, clip: 1, phase: 0, yaw: 0, scale: 1, style: 5, tones: 5 });
    const native = [hashBytes(creatureApi.indices()), hashBytes(creatureApi.pixels())];
    creatureApi.frame({ creature, clip: 1, phase: 0, yaw: 90, scale: 3, style: 7, tones: 5 });
    const hd = [hashBytes(creatureApi.indices()), hashBytes(creatureApi.pixels())];
    if (native[0] !== expected[0] || native[1] !== expected[1] || hd[0] !== expected[2] || hd[1] !== expected[3]) {
      throw new Error(`creature golden ${name}: ${native.join('/')} ${hd.join('/')} != ${expected.join('/')}`);
    }
    const indices = creatureApi.indices();
    const pixels = creatureApi.pixels();
    const palette = creatureApi.palette();
    for (let i = 0; i < indices.length; i++) {
      if (indices[i] !== 255 && indices[i] >= palette.length) throw new Error(`creature golden ${name}: index out of palette`);
      if (pixels[i * 4 + 3] === 255 && ((pixels[i * 4 + 3] << 24 | pixels[i * 4 + 2] << 16 | pixels[i * 4 + 1] << 8 | pixels[i * 4]) >>> 0) !== palette[indices[i]]) {
        throw new Error(`creature golden ${name}: opaque pixel off palette`);
      }
    }
  }
  const creatureLabGolden = {
    creatureStage: '8fdc797e', creaturePipeline: 'c43e8c1e', creatureMotion: '57301b59', creaturePalette: '3d69bac6',
  };
  creatureApi.renderSheets({ creature: 0, clip: 1, style: 5, tones: 5 });
  creatureApi.renderLab({ creature: 0, clip: 1, style: 5, tones: 5, yaw: 45, timeMs: 350 });
  for (const [name, expected] of Object.entries(creatureLabGolden)) {
    const actual = hashBytes(nativeSurfacePixels(raw, memory, name));
    if (actual !== expected) throw new Error(`creature lab golden ${name}: ${actual} != ${expected}`);
  }
  const creatureActionGolden = [
    ['57bda46a', '578f3b9a', 'ad94ad9e', 'e6ed3567', 'b1aea9f6'],
    ['d55e9489', '192143b9', '6ebf7525', 'e6ed3567', '68eaa8f0'],
    ['44df3863', '4a3352cd', 'd7598bf5', 'e6ed3567', '1fceaf4e'],
    ['5b018c25', 'c02e8550', '70f206b1', 'e6ed3567', '8636f24d'],
    ['8234f6f6', '2bd83afa', '3c91eb69', 'e6ed3567', '9479023f'],
    ['b4b1fbe6', '06cd67a3', '400f139d', 'e6ed3567', 'ae04a41b'],
    ['7d416265', 'f8ed234e', '3943f7c9', 'e6ed3567', '047c4e96'],
    ['f79f0540', '6df49922', 'e52ace55', 'e6ed3567', '43636133'],
    ['ce813079', '46a06850', '9ba455ec', 'e6ed3567', 'd9ccd0c2'],
    ['41525495', 'ee9cfb78', 'df94dcf0', 'e6ed3567', 'd8c5da4f'],
  ];
  if (creatureApi.actionCount() !== creatureActionGolden.length) throw new Error('creature action count changed');
  const actionContacts = [10, 14, 16, 12, 16, 12, 14, 10, 12, 16];
  for (let action = 0; action < creatureActionGolden.length; action++) {
    const expected = creatureActionGolden[action];
    const timeMs = actionContacts[action] * 1000 / 12;
    creatureApi.actionFrame({ creature: action, action, timeMs, yaw: 0, scale: 1, style: 5, tones: 5 });
    const actual = [hashBytes(creatureApi.actionIndices()), hashBytes(creatureApi.actionPixels()), hashBytes(creatureApi.actionLight()), hashBytes(creatureApi.actionTargetPixels())];
    creatureApi.renderActionLab({ creature: action, action, style: 5, tones: 5, yaw: 0, timeMs });
    actual.push(hashBytes(nativeSurfacePixels(raw, memory, 'creatureAction')));
    if (actual.some((value, index) => value !== expected[index])) {
      throw new Error(`creature action golden ${creatureApi.actionName(action)}: ${actual.join('/')} != ${expected.join('/')}`);
    }
    const debug = creatureApi.actionDebug();
    if (debug[5] <= 0 || debug[6] <= 0 || debug[3] <= 0 || debug[10] !== 0 || debug[13] !== 1000 || debug[16] <= 80) throw new Error(`creature action ${action} did not emit contact VFX and target reaction`);
  }
  const creatureStatusGolden = [
    ['dcac6753', 'df90fcff', '359c1143', 'bc766b19'],
    ['df4a04f5', 'd6e889fd', 'bd0ad5a5', '14a4d5f5'],
    ['eaf7ade9', '24d3a6e4', '5d696496', 'd650cd9f'],
    ['80a0e44a', 'd4690d90', 'a2ff6277', 'e1fea0b3'],
  ];
  for (let status = 1; status <= 4; status++) {
    const expected = creatureStatusGolden[status - 1];
    const timeMs = actionContacts[0] * 1000 / 12;
    creatureApi.actionFrame({ creature: 0, action: 0, timeMs, yaw: 0, scale: 1, style: 5, tones: 5, status, statusIntensity: 1 });
    const actual = [hashBytes(creatureApi.actionIndices()), hashBytes(creatureApi.actionPixels()), hashBytes(creatureApi.actionLight())];
    creatureApi.renderActionLab({ creature: 0, action: 0, style: 5, tones: 5, yaw: 0, timeMs, status, statusIntensity: 1 });
    actual.push(hashBytes(nativeSurfacePixels(raw, memory, 'creatureAction')));
    if (actual.some((value, index) => value !== expected[index])) throw new Error(`creature status ${status}: ${actual.join('/')} != ${expected.join('/')}`);
  }
  const creatureEffectGolden = [
    ['6f266372', '6ae845e5', '44ed95cc', '923d5e2d'],
    ['0ef9a174', '36db000d', '421fe72c', '64f96ab9'],
    ['b5e502a4', 'd4d808f1', 'e60b032d', '1c28a27b'],
    ['cf9c8fcf', 'd36f5256', '05766df3', '9ab0135b'],
    ['7f0f559a', 'e4db74f4', 'ab1638ee', 'fb2396d5'],
    ['33472499', 'bd4677c4', '5b4d5090', '4566e088'],
  ];
  if (creatureApi.effectCount() !== creatureEffectGolden.length) throw new Error('creature effect count changed');
  const effectHeroes = [1000 / 30, 2000 / 30, 0, 900, 2100, 600];
  for (let effect = 0; effect < creatureEffectGolden.length; effect++) {
    const expected = creatureEffectGolden[effect];
    const timeMs = effectHeroes[effect];
    creatureApi.effectFrame({ effect, timeMs, seed: 17 });
    const actual = [hashBytes(creatureApi.effectIndices()), hashBytes(creatureApi.effectPixels()), hashBytes(creatureApi.effectLight())];
    creatureApi.renderEffectLab({ effect, timeMs, seed: 17 });
    actual.push(hashBytes(nativeSurfacePixels(raw, memory, 'creatureEffect')));
    if (actual.some((value, index) => value !== expected[index])) {
      throw new Error(`creature effect golden ${creatureApi.effectName(effect)}: ${actual.join('/')} != ${expected.join('/')}`);
    }
    if (creatureApi.effectFps(effect) !== 30 || creatureApi.effectEventCount(effect) < 3) throw new Error(`creature effect ${effect}: timeline facts changed`);
  }
  if (creatureApi.clipMs(0, 0) !== 2400 || creatureApi.clipMs(0, 1) !== 700 || creatureApi.name(3) !== 'KOI') throw new Error('creature roster facts changed');
  console.log('CREATURE FOUNDRY OK: 10 creatures x native/HD goldens, palette-exact indices, 4 loop lab cards, 10 action/target goldens, 4 body-status goldens, 6 pure-effect goldens');

  // ===== VFX Foundry: one golden from every procedural family =====
  const vfxGolden = [
    [0, 'moves', '39f1c214', 'e469be49', 'ea29049c', 'c1ec772c', 'd004a633'],
    [12, 'fire', '5c44583a', '7f06c972', 'cdf0c9f5', '28ba3206', '332bf7be'],
    [24, 'explosions', 'cb50fc4c', '544ad3df', '63ee3527', '7373ad0a', 'eeed588c'],
    [36, 'water', '757ce352', '32ecf869', 'b5349657', '1e211a73', '03a59a79'],
    [48, 'ice', 'c8fe45cd', 'e719f629', '21c3a36f', 'cd5efada', '11914428'],
    [58, 'lightning', '39d488d6', '050be1b2', '936f477a', 'f4d1a3a7', '007851f9'],
    [69, 'scifi', 'ddaec1bd', 'e0ae51a5', '97e95613', '307446db', 'bdb58b18'],
    [81, 'melee', 'd7f91bbf', 'a40f27d5', 'b71c1972', 'c4544962', '5b3c7aa1'],
    [93, 'impacts', 'aacbd492', 'a1ede518', 'b952d9c5', 'c9a41dea', 'fc0af0d7'],
    [104, 'projectiles', 'f1526bad', 'e08fe359', '4a169e47', '231ac172', '51e4b6a8'],
    [117, 'spawn', '34ed9bdd', 'cd338d57', '36ba38d8', '68843660', '223c899a'],
    [127, 'arcane', '6f130331', '448f985d', 'b6c40092', 'fa8dd7ea', '85190b14'],
    [139, 'holy', '47f780f3', '8d009e83', 'b952d9c5', 'a9ffc3bc', '438c76bf'],
    [149, 'shadow', '35b98c25', '544217b9', '48c6c8de', 'e61e837b', 'f5d87650'],
    [161, 'status', '1bd8e21c', '360dfa86', 'e6a0a5e6', '9465fe0d', '7ec353c0'],
    [174, 'nature', '1be9c981', '1e6ad30b', 'ac0df270', '35363d86', 'd58c8093'],
    [187, 'weather', 'e96b67e9', 'a8c22af6', '6625e757', '4099ca4d', '09e823f3'],
    [199, 'ui', '7aaa6f8b', '50bc80a2', '1bb1bd28', 'ac51c008', '7f8a7a9f'],
    [211, 'pickups', '902e7065', 'b754b3dc', 'ce15bb53', 'f47e2b6b', '8ac19122'],
    [222, 'transitions', 'fedd6642', '4f534fcb', '005ba2c5', 'b1cd068a', '853a4f12'],
    [232, 'critters', 'fc254d32', 'b71e83c1', 'deb2a4f9', '36461af5', '7dd2a0bd'],
    [233, 'critters', 'fb117333', '0a0a7fe0', '1652a1df', '561d0eb8', 'e8f3c414'],
    [234, 'critters', '1284d3b6', 'd62307aa', '67c2ef08', 'e9652694', 'bebd82d5'],
    [235, 'critters', '5d229888', '101b54d3', 'b3a768cb', '07875440', 'd23ed822'],
    [236, 'critters', '48b211e1', '9727a996', '7cedbb18', '9ad9175a', '0aca8b9a'],
    [237, 'critters', '47384a6d', 'a0b8a298', 'ca7a4285', '619d062f', 'f65222ad'],
    [238, 'critters', '2d705d1d', '1978b8cf', '66eeb3ac', '9e8f65e0', '8fea3550'],
    [239, 'critters', 'e618d9ba', 'df858592', 'a9b4532e', '2cc90396', 'b23ef14f'],
    [240, 'critters', '60fd03f7', '4b5aa0d1', '40cb6a46', 'f2c001bc', '254fe153'],
    [241, 'critters', 'd412f737', '94292a3b', '36d4801e', 'a13405dd', 'c96d0ea5'],
    [242, 'critters', 'a3e92e10', 'e2f51b9d', '30157763', 'b2a943bd', '91ea085e'],
    [243, 'critters', '6899350f', '263b1599', '7c8c9c07', 'd54ce303', '68915f63'],
  ];
  if (vfx.count() !== 244) throw new Error('VFX registry count changed');
  for (const [id, category, ...expected] of vfxGolden) {
    if (vfx.category(id) !== category) throw new Error(`VFX category ${id} changed`);
    const peak = vfx.eventTimeMs(id, 1);
    const tick = Math.ceil(peak * vfx.fps(id) / 1000 - 0.0000001);
    const timeMs = tick * 1000 / vfx.fps(id);
    vfx.frame({ effect: id, timeMs, seed: 17 });
    const actual = [hashBytes(vfx.indices()), hashBytes(vfx.pixels()), hashBytes(vfx.light()), hashBytes(vfx.displayPixels())];
    vfx.renderLab({ effect: id, timeMs, seed: 17 });
    actual.push(hashBytes(nativeSurfacePixels(raw, memory, 'vfxStage')));
    if (actual.some((value, index) => value !== expected[index])) {
      throw new Error(`VFX golden ${vfx.name(id)}: ${actual.join('/')} != ${expected.join('/')}`);
    }
  }
  console.log('VFX FOUNDRY OK: 244-effect registry, 21 category + 12 critter goldens, palette-exact indexed colour/emission, final display composite');
}
