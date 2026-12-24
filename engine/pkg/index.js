// Pixel Foundry public JS package: the .pxs DSL is the only rendering API.
const isLocalPath = (source) => {
  if (source instanceof URL) return source.protocol === 'file:';
  if (typeof source !== 'string') return false;
  if (/^file:/i.test(source)) return true;
  if (/^[A-Za-z]:[\\/]/.test(source)) return true;
  return !/^[A-Za-z][A-Za-z0-9+.-]*:/.test(source);
};

const readLocalBytes = async (source) => {
  const { readFile } = await import('node:fs/promises');
  const { fileURLToPath } = await import('node:url');
  let path = source;
  if (source instanceof URL || /^file:/i.test(source)) path = fileURLToPath(source instanceof URL ? source : new URL(source));
  const bytes = await readFile(path);
  return bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
};

const fetchBytes = async (source) => {
  if (source instanceof ArrayBuffer) return source;
  if (ArrayBuffer.isView(source)) return source.buffer.slice(source.byteOffset, source.byteOffset + source.byteLength);
  if (isLocalPath(source)) return readLocalBytes(source);
  if (typeof fetch === 'function') {
    const response = await fetch(source);
    if (!response.ok) throw new Error(`WASM HTTP ${response.status}`);
    return response.arrayBuffer();
  }
  throw new Error('pass an ArrayBuffer to loadPixelFoundry in this environment');
};

const REQUIRED_RAW_FUNCTIONS = [
  'pf_dsl_buffer', 'pf_dsl_buffer_cap', 'pf_dsl_scene_count', 'pf_dsl_load',
  'pf_dsl_load_at', 'pf_dsl_load_with_library', 'pf_dsl_load_at_with_library',
  'pf_dsl_load_with_libraries', 'pf_dsl_library_load',
  'pf_dsl_library_load_with_libraries', 'pf_dsl_library_scratch',
  'pf_dsl_library_destroy', 'pf_dsl_render', 'pf_dsl_destroy', 'pf_dsl_pixels',
  'pf_dsl_indices', 'pf_dsl_palette', 'pf_dsl_palette_count',
  'pf_dsl_unique_colors', 'pf_dsl_size', 'pf_dsl_height', 'pf_dsl_error_ptr',
  'pf_dsl_error_len', 'pf_dsl_name_ptr', 'pf_dsl_name_len',
  'pf_dsl_param_count', 'pf_dsl_param_name_ptr',
  'pf_dsl_param_name_len', 'pf_dsl_param_type', 'pf_dsl_param_default',
  'pf_dsl_param_min', 'pf_dsl_param_max', 'pf_dsl_param_step',
  'pf_dsl_param_value', 'pf_dsl_param_enum_count',
  'pf_dsl_param_enum_name_ptr', 'pf_dsl_param_enum_name_len',
  'pf_dsl_set_param_number', 'pf_dsl_set_param_bool', 'pf_dsl_set_param_enum',
];

const validateInstance = (raw) => {
  if (!(raw.memory instanceof WebAssembly.Memory)) {
    throw new Error('incompatible wasm: missing WebAssembly.Memory export "memory"');
  }
  for (const name of REQUIRED_RAW_FUNCTIONS) {
    if (typeof raw[name] !== 'function') throw new Error(`incompatible wasm: missing function export "${name}"`);
  }
  return raw.memory;
};

const decoder = new TextDecoder();

export async function loadPixelFoundry(source = new URL('./pixel_foundry.wasm', import.meta.url)) {
  const bytes = await fetchBytes(source);
  const { instance } = await WebAssembly.instantiate(bytes, {});
  const raw = instance.exports;
  const memory = validateInstance(raw);

  const dslBytes = (value) => {
    if (typeof value === 'string') return new TextEncoder().encode(value);
    if (value instanceof ArrayBuffer) return new Uint8Array(value);
    if (ArrayBuffer.isView(value)) return new Uint8Array(value.buffer, value.byteOffset, value.byteLength);
    throw new TypeError('dsl source must be a string, ArrayBuffer, or ArrayBufferView');
  };
  const writeDslSource = (value) => {
    const bytes = dslBytes(value);
    const capacity = raw.pf_dsl_buffer_cap() | 0;
    if (bytes.length > capacity) throw new Error(`.pxs source too large: ${bytes.length} > ${capacity}`);
    new Uint8Array(memory.buffer, raw.pf_dsl_buffer(), bytes.length).set(bytes);
    return bytes.length;
  };
  const dslSize = (handle) => {
    const width = raw.pf_dsl_size(handle | 0) | 0;
    const height = raw.pf_dsl_height(handle | 0) | 0;
    if (width <= 0 || height <= 0) throw new Error('invalid dsl scene');
    return { width, height };
  };
  const writeDslLibraryHandles = (libraries) => {
    if (libraries.length > 32) throw new RangeError('dsl library list supports at most 32 handles');
    const count = libraries.length | 0;
    const view = new Int32Array(memory.buffer, raw.pf_dsl_library_scratch(), 32);
    for (let i = 0; i < count; i++) view[i] = libraries[i] | 0;
    return count;
  };
  const readString = (pointer, length) => decoder.decode(new Uint8Array(memory.buffer, pointer, length));

  const dsl = {
    loadLibrary(source, options = {}) {
      const length = writeDslSource(source);
      if (options.libraries !== undefined) {
        return raw.pf_dsl_library_load_with_libraries(length, writeDslLibraryHandles(options.libraries)) | 0;
      }
      return raw.pf_dsl_library_load(length) | 0;
    },
    destroyLibrary(handle) {
      return raw.pf_dsl_library_destroy(handle | 0) | 0;
    },
    load(source, options = {}) {
      const length = writeDslSource(source);
      const width = options.width | 0;
      const height = options.height | 0;
      const library = options.library;
      const libraries = options.libraries;
      const sceneIndex = options.sceneIndex;
      let handle;
      if (libraries !== undefined) {
        handle = raw.pf_dsl_load_with_libraries(length, writeDslLibraryHandles(libraries), sceneIndex ?? 0, width, height);
      } else if (library !== undefined) {
        handle = sceneIndex === undefined
          ? raw.pf_dsl_load_with_library(length, library | 0, width, height)
          : raw.pf_dsl_load_at_with_library(length, library | 0, sceneIndex | 0, width, height);
      } else {
        handle = sceneIndex === undefined
          ? raw.pf_dsl_load(length, width, height)
          : raw.pf_dsl_load_at(length, sceneIndex | 0, width, height);
      }
      return handle | 0;
    },
    sceneCount(source) {
      return raw.pf_dsl_scene_count(writeDslSource(source)) | 0;
    },
    describe(handle) {
      const count = raw.pf_dsl_param_count(handle | 0) | 0;
      const params = [];
      for (let index = 0; index < count; index++) {
        const name = readString(raw.pf_dsl_param_name_ptr(handle | 0, index), raw.pf_dsl_param_name_len(handle | 0, index));
        const typeCode = raw.pf_dsl_param_type(handle | 0, index) | 0;
        const type = ['number', 'enum', 'boolean', 'string'][typeCode];
        if (!type) throw new Error(`invalid dsl parameter type for ${name}`);
        const rawDefault = raw.pf_dsl_param_default(handle | 0, index);
        let defaultValue = rawDefault;
        let values;
        if (type === 'boolean') defaultValue = rawDefault !== 0;
        if (type === 'enum') {
          const enumCount = raw.pf_dsl_param_enum_count(handle | 0, index) | 0;
          values = [];
          for (let valueIndex = 0; valueIndex < enumCount; valueIndex++) {
            values.push(readString(
              raw.pf_dsl_param_enum_name_ptr(handle | 0, index, valueIndex),
              raw.pf_dsl_param_enum_name_len(handle | 0, index, valueIndex),
            ));
          }
          defaultValue = values[rawDefault] ?? '';
        }
        params.push({
          name,
          type,
          defaultValue,
          ...(type === 'number' ? {
            min: raw.pf_dsl_param_min(handle | 0, index),
            max: raw.pf_dsl_param_max(handle | 0, index),
            step: raw.pf_dsl_param_step(handle | 0, index),
          } : {}),
          ...(type === 'enum' ? { values } : {}),
        });
      }
      const name = readString(raw.pf_dsl_name_ptr(handle | 0), raw.pf_dsl_name_len(handle | 0));
      return { name, size: dslSize(handle), params };
    },
    setParams(handle, values) {
      const count = raw.pf_dsl_param_count(handle | 0) | 0;
      const descriptors = [];
      for (let index = 0; index < count; index++) {
        const name = readString(raw.pf_dsl_param_name_ptr(handle | 0, index), raw.pf_dsl_param_name_len(handle | 0, index));
        const type = raw.pf_dsl_param_type(handle | 0, index) | 0;
        const descriptor = {
          name,
          index,
          type,
          current: raw.pf_dsl_param_value(handle | 0, index),
          min: raw.pf_dsl_param_min(handle | 0, index),
          max: raw.pf_dsl_param_max(handle | 0, index),
          enumNames: [],
        };
        if (type === 1) {
          const enumCount = raw.pf_dsl_param_enum_count(handle | 0, index) | 0;
          for (let candidate = 0; candidate < enumCount; candidate++) {
            descriptor.enumNames.push(readString(
              raw.pf_dsl_param_enum_name_ptr(handle | 0, index, candidate),
              raw.pf_dsl_param_enum_name_len(handle | 0, index, candidate),
            ));
          }
        }
        descriptors.push(descriptor);
      }
      const byName = new Map(descriptors.map(function (descriptor) { return [descriptor.name, descriptor]; }));
      const updates = [];
      for (const [name, value] of Object.entries(values)) {
        const descriptor = byName.get(name);
        if (!descriptor) throw new Error(`unknown dsl parameter: ${name}`);
        if (descriptor.type === 0) {
          if (typeof value !== 'number' || !Number.isFinite(value)) throw new TypeError(`${name} must be a finite number`);
          if (Number.isFinite(descriptor.min) && value < descriptor.min) throw new RangeError(`${name} is below min`);
          if (Number.isFinite(descriptor.max) && value > descriptor.max) throw new RangeError(`${name} is above max`);
          updates.push({ descriptor, kind: 'number', value });
        } else if (descriptor.type === 2) {
          if (typeof value !== 'boolean') throw new TypeError(`${name} must be a boolean`);
          updates.push({ descriptor, kind: 'bool', value: value ? 1 : 0 });
        } else if (descriptor.type === 1) {
          if (typeof value !== 'string') throw new TypeError(`${name} must be an enum string`);
          const valueIndex = descriptor.enumNames.indexOf(value);
          if (valueIndex < 0) throw new Error(`invalid value for ${name}: ${value}`);
          updates.push({ descriptor, kind: 'enum', value: valueIndex });
        } else {
          throw new Error(`dsl parameter ${name} is not writable`);
        }
      }
      for (const update of updates) {
        const { descriptor } = update;
        const applied = update.kind === 'number'
          ? raw.pf_dsl_set_param_number(handle | 0, descriptor.index, update.value)
          : update.kind === 'bool'
            ? raw.pf_dsl_set_param_bool(handle | 0, descriptor.index, update.value)
            : raw.pf_dsl_set_param_enum(handle | 0, descriptor.index, update.value);
        if (!applied) {
          const message = dsl.error() || `failed to set dsl parameter: ${descriptor.name}`;
          for (const previous of updates) {
            const item = previous.descriptor;
            if (item.type === 0) raw.pf_dsl_set_param_number(handle | 0, item.index, item.current);
            else if (item.type === 2) raw.pf_dsl_set_param_bool(handle | 0, item.index, item.current ? 1 : 0);
            else if (item.type === 1) raw.pf_dsl_set_param_enum(handle | 0, item.index, item.current | 0);
          }
          throw new Error(message);
        }
      }
    },
    render(handle, timeMs) {
      return Boolean(raw.pf_dsl_render(handle | 0, timeMs));
    },
    pixels(handle) {
      const { width, height } = dslSize(handle);
      return new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(handle | 0), width * height * 4);
    },
    indices(handle) {
      const { width, height } = dslSize(handle);
      const paletteCount = raw.pf_dsl_palette_count(handle | 0) | 0;
      const bitsPerPixel = paletteCount > 0 && paletteCount <= 16 ? 4 : 8;
      return new Uint8Array(memory.buffer, raw.pf_dsl_indices(handle | 0), Math.ceil(width * height * bitsPerPixel / 8));
    },
    palette(handle) {
      const count = raw.pf_dsl_palette_count(handle | 0) | 0;
      return new Uint32Array(memory.buffer, raw.pf_dsl_palette(handle | 0), count);
    },
    paletteCount(handle) {
      return raw.pf_dsl_palette_count(handle | 0) | 0;
    },
    uniqueColors(handle) {
      return raw.pf_dsl_unique_colors(handle | 0) | 0;
    },
    size: dslSize,
    imageData(handle) {
      const { width, height } = dslSize(handle);
      return new ImageData(dsl.pixels(handle), width, height);
    },
    destroy(handle) {
      return raw.pf_dsl_destroy(handle | 0) | 0;
    },
    error() {
      return readString(raw.pf_dsl_error_ptr(), raw.pf_dsl_error_len() | 0);
    },
  };

  return { version: '0.2.0', dsl };
}

export default loadPixelFoundry;
