import { useState, type FormEvent } from "react";
import type { CharacterFields } from "../types/character";

// Mirrors the Lua rules for quick feedback only; the server stays authoritative.
const NAME = /^[A-Za-zÀ-ÖØ-öø-ÿŒœŸ]+(?:[ '’-][A-Za-zÀ-ÖØ-öø-ÿŒœŸ]+)*$/;
const isValid = (name: string) => name.length >= 2 && name.length <= 24 && NAME.test(name);

const EMPTY: CharacterFields = { firstName: "", lastName: "", birthDate: "", description: "" };

interface Props {
  initial?: CharacterFields;
  onSubmit: (data: CharacterFields) => void;
  onCancel?: () => void;
}

export function CharacterForm({ initial, onSubmit, onCancel }: Props) {
  const [values, setValues] = useState<CharacterFields>(initial ?? EMPTY);
  const [error, setError] = useState("");

  function submit(event: FormEvent) {
    event.preventDefault();
    const request: CharacterFields = {
      birthDate: values.birthDate,
      description: values.description.trim(),
      firstName: values.firstName.normalize("NFC").trim(),
      lastName: values.lastName.normalize("NFC").trim(),
    };
    if (!isValid(request.firstName) || !isValid(request.lastName)) {
      setError("Prénom et nom : 2 à 24 lettres. Espaces, apostrophes et traits d’union entre les lettres.");
      return;
    }
    onSubmit(request);
    setValues(EMPTY);
    setError("");
  }

  const field = (key: keyof CharacterFields, label: string, type = "text") => (
    <label className="form__field">
      {label}
      <input type={type} maxLength={key === "description" ? 300 : undefined} value={values[key]} autoComplete="off" onChange={(e) => setValues({ ...values, [key]: e.target.value })} />
    </label>
  );

  return (
    <form className="form" onSubmit={submit} noValidate>
      <h2>{initial ? "Modifier le personnage" : "Nouveau personnage"}</h2>
      {field("firstName", "Prénom")}
      {field("lastName", "Nom")}
      {field("birthDate", "Date de naissance (facultative)", "date")}
      {field("description", "Description (facultative)")}
      <button className="button button--primary">{initial ? "Enregistrer" : "Créer le personnage"}</button>
      {onCancel && <button type="button" className="button" onClick={onCancel}>Annuler</button>}
      {error && <p className="form__error" role="alert">{error}</p>}
    </form>
  );
}
