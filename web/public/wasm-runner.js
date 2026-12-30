self.onmessage = async (event) => {
  try {
    const { operation, bytes, exportName, args } = event.data || {};
    if (!(bytes instanceof ArrayBuffer) || bytes.byteLength > 1024 * 1024) {
      throw new Error('Invalid or oversized WebAssembly module.');
    }
    const module = await WebAssembly.compile(bytes);
    const imports = WebAssembly.Module.imports(module);
    if (imports.length) throw new Error('Modules requiring host imports are not supported.');
    const exports = WebAssembly.Module.exports(module).filter((item) => item.kind === 'function').map((item) => item.name);
    if (operation === 'inspect') {
      self.postMessage({ ok: true, exports });
      return;
    }
    if (operation !== 'call') throw new Error('Unsupported operation.');
    if (!exports.includes(exportName)) throw new Error('Requested function is not an exported function.');
    if (!Array.isArray(args) || args.length > 16 || args.some((value) => !Number.isFinite(value))) {
      throw new Error('Arguments must be at most 16 finite numbers.');
    }
    const instance = await WebAssembly.instantiate(module, {});
    const fn = instance.exports[exportName];
    if (typeof fn !== 'function') throw new Error('Export is not callable.');
    const result = fn(...args);
    const memory = instance.exports.memory;
    if (memory instanceof WebAssembly.Memory && memory.buffer.byteLength > 16 * 1024 * 1024) {
      throw new Error('Exported memory exceeded the lab post-execution limit.');
    }
    self.postMessage({ ok: true, result: typeof result === 'bigint' ? result.toString() : result });
  } catch (error) {
    self.postMessage({ ok: false, error: error?.message || 'WebAssembly operation failed.' });
  }
};
