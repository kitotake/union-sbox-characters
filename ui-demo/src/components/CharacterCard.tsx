import { useState } from "react";
import type { Character } from "../types/character";

interface Props {
  character: Character;
  active: boolean;
  onToggle: () => void;
  onDelete: () => void;
  onEdit: () => void;
}

export function CharacterCard({ character, active, onToggle, onDelete, onEdit }: Props) {
  const [confirming, setConfirming] = useState(false);

  return (
    <li className={active ? "card card--active" : "card"}>
      <h2 className="card__name">
        {character.firstName} <strong>{character.lastName}</strong>
      </h2>
      <p>{[character.birthDate, character.description].filter(Boolean).join(", ")}</p>
      {active && <p className="card__stamp">Actif</p>}
      <div className="card__actions">
        {confirming ? (
          <>
            <button className="button button--danger" onClick={onDelete}>Confirmer la suppression</button>
            <button className="button" onClick={() => setConfirming(false)}>Annuler</button>
          </>
        ) : (
          <>
            <button className="button button--primary" aria-pressed={active} onClick={onToggle}>
              {active ? "Désélectionner" : "Sélectionner"}
            </button>
            <button className="button" onClick={onEdit}>Modifier</button>
            <button className="button" onClick={() => setConfirming(true)}>Supprimer</button>
          </>
        )}
      </div>
    </li>
  );
}
