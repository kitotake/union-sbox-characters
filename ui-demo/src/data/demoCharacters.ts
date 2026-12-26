import type { Character } from "../types/character";

/** Fictional demo data. Nothing here comes from the game. */
export const demoCharacters: Character[] = [
  { id: "demo-1", firstName: "Camille", lastName: "Exemple", birthDate: "1992-03-14", description: "Personnage fictif." },
  { id: "demo-2", firstName: "Noé", lastName: "Démo", birthDate: "", description: "" },
];

export const MAX_CHARACTERS = 3;
