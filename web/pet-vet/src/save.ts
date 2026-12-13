export type Visit = {
  version: 1; visit: number; step: 0 | 1 | 2; coins: number; receipt: number;
};
export const initial: Visit = { version: 1, visit: 1, step: 0, coins: 0, receipt: 0 };
export function valid(s: Visit): boolean {
  return !!s && s.version === 1 && [0,1,2].includes(s.step) &&
    Number.isSafeInteger(s.visit) && s.visit > 0 && Number.isSafeInteger(s.coins) &&
    s.receipt === s.visit - (s.step === 2 ? 0 : 1) && s.coins === s.receipt * 5;
}

export function advance(s: Visit): Visit {
  if (s.step === 0) return { ...s, step: 1 };
  if (s.step === 1) return { ...s, step: 2, coins: s.coins + 5, receipt: s.visit };
  return { ...s, step: 0, visit: s.visit + 1 };
}

export function openSave(): Promise<IDBDatabase> {
  return new Promise((resolve,reject) => {
    const r = indexedDB.open('glimmie-pet-vet',1);
    r.onupgradeneeded = () => r.result.createObjectStore('visit');
    r.onerror = r.onblocked = () => reject(new Error('Cannot open storage'));
    r.onsuccess = () => {
      r.result.onversionchange = () => r.result.close();
      resolve(r.result);
    };
  });
}

// Read, compare and write under one exclusive transaction, even across tabs.
// Commit is the only boundary at which the caller may show or announce a reward.
export function checkpoint(db: IDBDatabase, expected?: Visit, restore?: Visit):
  Promise<{ state: Visit; changed: boolean }> {
  return new Promise((resolve,reject) => {
    let tx: IDBTransaction;
    try { tx = db.transaction('visit','readwrite',{ durability:'strict' }); }
    catch { tx = db.transaction('visit','readwrite'); }
    const store = tx.objectStore('visit');
    const current = store.get('current'), previous = store.get('previous');
    let state: Visit, changed = false;
    tx.onabort = () => reject(new Error('Visit could not be saved'));
    tx.oncomplete = () => resolve({state,changed});
    previous.onsuccess = () => {
      const empty = current.result === undefined && previous.result === undefined;
      state = empty ? initial : current.result;
      if (!valid(state)) {
        // Keep malformed bytes intact unless an adult explicitly restores a valid file.
        if (!restore || !valid(restore)) { tx.abort(); return; }
        store.put(current.result, 'damaged');
        store.put(restore,'current');
        state = restore;
        changed = true;
        return;
      }
      if (expected && expected.visit === state.visit && expected.step === state.step) {
        const next = restore ?? advance(state);
        if (!valid(next)) { tx.abort(); return; }
        store.put(state,'previous');
        store.put(next,'current');
        state = next;
        changed = true;
      } else if (empty) store.put(state,'current');
    };
  });
}
