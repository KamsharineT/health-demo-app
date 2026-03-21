// src/components/AddItemForm.js
import { useState } from "react";
import { addItem } from "../api";

export default function AddItemForm({ refreshItems }) {
  const [patientName, setPatientName] = useState("");
  const [patientAge, setPatientAge] = useState("");
  const [dischargeDate, setDischargeDate] = useState("");
  const [errorMessage, setErrorMessage] = useState("");

  const validateInputs = () => {
    if (!patientName.trim()) return "Patient name is required.";
    if (patientName.trim().length < 2) return "Patient name should be at least 2 characters long.";

    const ageNum = Number(patientAge);
    if (!Number.isInteger(ageNum) || ageNum <= 0) return "Patient age must be a positive integer.";
    if (ageNum > 120) return "Patient age must be 120 or less.";

    if (!dischargeDate) return "Discharge date is required.";
    const selected = new Date(dischargeDate);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    if (selected < today) return "Discharge date cannot be in the past.";

    return "";
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validationError = validateInputs();
    if (validationError) {
      setErrorMessage(validationError);
      return;
    }

    setErrorMessage("");

    try {
      await addItem({
        patient_name: patientName.trim(),
        patient_age: parseInt(patientAge, 10), // ensure number
        discharge_date: dischargeDate, // in YYYY-MM-DD format
      });
      setPatientName("");
      setPatientAge("");
      setDischargeDate("");
      refreshItems();
    } catch (err) {
      console.error("Failed to add item", err.response?.data || err.message);
      if (err.response?.status === 401) {
        setErrorMessage("Unauthorized. Please log in again.");
      } else if (err.response?.data) {
        setErrorMessage(JSON.stringify(err.response.data));
      } else {
        setErrorMessage("Failed to add item.");
      }
    }
  };

  return (
    <form onSubmit={handleSubmit} style={{ margin: "10px", display: "flex", flexDirection: "column", gap: "8px" }}>
      <input
        type="text"
        placeholder="Patient Name"
        value={patientName}
        onChange={(e) => setPatientName(e.target.value)}
        style={{ padding: "5px" }}
      />
      <input
        type="number"
        placeholder="Patient Age"
        value={patientAge}
        onChange={(e) => setPatientAge(e.target.value)}
        style={{ padding: "5px" }}
      />
      <input
        type="date"
        placeholder="Discharge Date"
        value={dischargeDate}
        onChange={(e) => setDischargeDate(e.target.value)}
        style={{ padding: "5px" }}
      />
      <button type="submit" style={{ padding: "6px 12px", background: "#1890ff", color: "#fff", border: "none", borderRadius: "4px", cursor: "pointer" }}>
        Add Patient
      </button>
      {errorMessage && (
        <p style={{ color: "#ff4d4f", marginTop: "8px" }}>{errorMessage}</p>
      )}
    </form>
  );
}