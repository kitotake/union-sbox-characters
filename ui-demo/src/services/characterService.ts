import { demoCharacters, MAX_CHARACTERS } from "../data/demoCharacters";
import type { Character, CharacterFields } from "../types/character";

export interface Snapshot {
  characters: Character[];
  activeId: string | null;
}

/** A future React↔Lua bridge implements this interface. None exists yet. */
export interface CharacterService {
  load(): Promise<Snapshot>;
  create(data: CharacterFields): Promise<Snapshot>;
  update(id: string, data: CharacterFields): Promise<Snapshot>;
  remove(id: string): Promise<Snapshot>;
  select(id: string | null): Promise<Snapshot>;
}

export function createDemoService(): CharacterService {
  let state: Snapshot = { characters: demoCharacters, activeId: null };
  let lastId = demoCharacters.length;
  const set = async (next: Partial<Snapshot>) => (state = { ...state, ...next });

  return {
    load: async () => state,
    create: async (data) => {
      if (state.characters.length >= MAX_CHARACTERS) throw new Error("Limite atteinte.");
      return set({ characters: [...state.characters, { id: `demo-${++lastId}`, ...data }] });
    },
    update: (id, data) => set({ characters: state.characters.map((c) => (c.id === id ? { id, ...data } : c)) }),
    remove: (id) =>
      set({
        characters: state.characters.filter((c) => c.id !== id),
        activeId: state.activeId === id ? null : state.activeId,
      }),
    select: (activeId) => set({ activeId }),
  };
}
