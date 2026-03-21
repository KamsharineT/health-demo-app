import { useState, useEffect } from "react";
import { getHealth } from "../api";

export default function HealthCheck() {
  const [status, setStatus] = useState("Checking...");

  useEffect(() => {
    getHealth()
      .then((res) => setStatus(res.data.status))
      .catch((err) => {
        if (err.response?.status === 401) {
          setStatus("Unauthorized - please login");
        } else {
          setStatus("Backend unavailable");
        }
      });
  }, []);

  return (
    <div style={{ margin: "10px", padding: "10px", border: "1px solid #ccc", borderRadius: "8px" }}>
      <h3>Welcome to the Health App of Synapxe</h3>
      <p>Status: {status}</p> 
    </div>
  );
}