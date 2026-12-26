import type { Character } from "../types/character";
import { CharacterCard } from "./CharacterCard";

interface Props {
  characters: Character[];
  activeId: string | null;
  onSelect: (id: string | null) => void;
  onDelete: (id: string) => void;
  onEdit: (id: string) => void;
}

export function CharacterSelection({ characters, activeId, onSelect, onDelete, onEdit }: Props) {
  if (characters.length === 0) return <p>Aucun personnage. Créez le premier ci-dessous.</p>;

  return (
    <ul className="selection">
      {characters.map((character) => (
        <CharacterCard
          key={character.id}
          character={character}
          active={character.id === activeId}
          onToggle={() => onSelect(character.id === activeId ? null : character.id)}
          onDelete={() => onDelete(character.id)}
          onEdit={() => onEdit(character.id)}
        />
      ))}
    </ul>
  );
}
