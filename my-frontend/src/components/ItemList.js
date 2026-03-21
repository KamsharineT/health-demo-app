// src/components/ItemList.js
import { useState, useEffect } from "react";
import { getItems, deleteItem } from "../api";

export default function ItemList({ refreshKey }) {
  const [items, setItems] = useState([]);

  const fetchItems = () => {
    getItems().then((res) => setItems(res.data));
  };

  useEffect(() => {
    fetchItems();
  }, [refreshKey]);

  const handleDelete = async (id) => {
    try {
      await deleteItem(id);
      fetchItems();
    } catch (err) {
      console.error("Failed to delete item:", err.response?.data || err.message);
      if (err.response?.status === 401) {
        alert("Unauthorized. Please log in again.");
      } else {
        alert("Failed to delete item. Make sure backend supports DELETE.");
      }
    }
  };

  if (items.length === 0) return <p style={{ margin: "10px" }}>No items yet.</p>;

  return (
    <div style={{ margin: "10px" }}>
      <h3>Patient Records</h3>
      <table style={{ width: "100%", borderCollapse: "collapse" }}>
        <thead>
          <tr style={{ backgroundColor: "#f0f0f0" }}>
            <th style={{ border: "1px solid #ddd", padding: "8px" }}>ID</th>
            <th style={{ border: "1px solid #ddd", padding: "8px" }}>Patient Name</th>
            <th style={{ border: "1px solid #ddd", padding: "8px" }}>Age</th>
            <th style={{ border: "1px solid #ddd", padding: "8px" }}>Discharge Date</th>
            <th style={{ border: "1px solid #ddd", padding: "8px" }}>Actions</th>
          </tr>
        </thead>
        <tbody>
          {items.map((item) => (
            <tr key={item.id}>
              <td style={{ border: "1px solid #ddd", padding: "8px" }}>{item.id}</td>
              <td style={{ border: "1px solid #ddd", padding: "8px" }}>{item.patient_name}</td>
              <td style={{ border: "1px solid #ddd", padding: "8px" }}>{item.patient_age}</td>
              <td style={{ border: "1px solid #ddd", padding: "8px" }}>{item.discharge_date}</td>
              <td style={{ border: "1px solid #ddd", padding: "8px" }}>
                <button
                  onClick={() => handleDelete(item.id)}
                  style={{ padding: "4px 8px", background: "#ff4d4f", color: "#fff", border: "none", borderRadius: "4px", cursor: "pointer" }}
                >
                  Delete
                </button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}