export interface CharacterFields {
  firstName: string;
  lastName: string;
  birthDate: string; // "YYYY-MM-DD" or ""
  description: string;
}

export interface Character extends CharacterFields {
  id: string;
}

/** No owner field on purpose: only the server decides who owns a character. */
export type CreateCharacterRequest = CharacterFields;

/** Mirrors Characters.HandleRequest in sv_commands.lua. */
export type CharacterRequest =
  | { action: "list" | "getActive" | "deselect" }
  | { action: "select" | "delete"; characterId: string }
  | { action: "create"; data: CreateCharacterRequest }
  | { action: "update"; characterId: string; data: Partial<CharacterFields> };

export type CharacterResponse<T> = { ok: true; data: T } | { ok: false; error: string };
