import { useEffect, useState } from "react";
import { CharacterForm } from "./components/CharacterForm";
import { CharacterSelection } from "./components/CharacterSelection";
import { MAX_CHARACTERS } from "./data/demoCharacters";
import { createDemoService, type Snapshot } from "./services/characterService";

const service = createDemoService();

export function App() {
  const [state, setState] = useState<Snapshot | null>(null);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [error, setError] = useState("");

  const run = (action: Promise<Snapshot>) =>
    action.then((next) => { setState(next); setError(""); }, (e: Error) => setError(e.message));

  useEffect(() => { run(service.load()); }, []);

  if (!state) return <p>{error || "Chargement…"}</p>;
  const editing = state.characters.find((c) => c.id === editingId);

  return (
    <main className="app">
      <p className="app__notice">Démonstration avec des données fictives, non reliée au jeu.</p>
      <h1>Vos personnages</h1>
      {error && <p role="alert">{error}</p>}
      <CharacterSelection
        characters={state.characters}
        activeId={state.activeId}
        onSelect={(id) => run(service.select(id))}
        onDelete={(id) => run(service.remove(id))}
        onEdit={setEditingId}
      />
      {editing ? (
        <CharacterForm
          key={editing.id}
          initial={editing}
          onSubmit={(data) => { run(service.update(editing.id, data)); setEditingId(null); }}
          onCancel={() => setEditingId(null)}
        />
      ) : state.characters.length < MAX_CHARACTERS ? (
        <CharacterForm key="new" onSubmit={(data) => run(service.create(data))} />
      ) : (
        <p>Limite de {MAX_CHARACTERS} personnages atteinte. Supprimez-en un pour en créer un autre.</p>
      )}
    </main>
  );
}
